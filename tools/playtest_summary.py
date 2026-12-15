#!/usr/bin/env python3
"""Summarise exported playtest logs (kuro_playtest_*.jsonl) per level.

    python tools/playtest_summary.py tester_a.jsonl tester_b.jsonl ...

Each input file is one tester. Prints one row per level in play order and a short list of
moments worth watching on the recordings (long stalls, dead ends, full hints, give-ups).
Numbers describe what happened, not why: pair them with your observation notes.
"""
import json
import pathlib
import re
import statistics
import sys
from collections import defaultdict


def _play_order():
    """V7.12: read the play order from level_catalog.gd so the two can never disagree."""
    catalog = pathlib.Path(__file__).resolve().parents[1] / "level_catalog.gd"
    found = re.search(r"(?m)^const ORDER = \[([0-9,\s]+)\]", catalog.read_text(encoding="utf-8"))
    if not found:
        raise SystemExit("Could not read ORDER from level_catalog.gd")
    order = [int(x) for x in found.group(1).split(",") if x.strip()]
    # Lab: the lab maps (12-15) follow the night's 11, as positions 12-15.
    lab = re.search(r"(?m)^const LAB_ORDER = \[([0-9,\s]+)\]", catalog.read_text(encoding="utf-8"))
    if lab:
        order += [int(x) for x in lab.group(1).split(",") if x.strip()]
    extra = re.search(r"(?m)^const LAB_EXTRA = \[([0-9,\s]+)\]", catalog.read_text(encoding="utf-8"))
    if extra:
        order += [int(x) for x in extra.group(1).split(",") if x.strip()]
    return order


ORDER = _play_order()
CHAPTERS = ("两盏灯", "春日笺")


def is_browse(row):
    # HUD steps can include switches or drop back to zero after undo.
    return (row.get("chapter") in CHAPTERS and row.get("moves_made") == 0
            and not row.get("solved") and 0 <= float(row.get("seconds", 5)) < 5)


def level_key(row):
    chapter = row.get("chapter")
    if chapter in CHAPTERS:
        return chapter, int(row.get("level_number", row["level"]))
    # Legacy rows (including lab orders) use the catalog id, not display order.
    return "", int(row["level"])


def level_label(key):
    chapter, lid = key
    if chapter:
        return f"{chapter} {lid:02d}"
    return f"{ORDER.index(lid) + 1 if lid in ORDER else lid:02d}"


def load(paths):
    rows = []
    for tester, path in enumerate(paths, 1):
        with open(path, encoding="utf-8") as f:
            for n, line in enumerate(f, 1):
                line = line.strip()
                if not line:
                    continue
                try:
                    row = json.loads(line)
                except json.JSONDecodeError:
                    print(f"skip {path}:{n} (not JSON)", file=sys.stderr)
                    continue
                row["tester"] = tester
                rows.append(row)
    return rows


def med(values):
    return f"{statistics.median(values):.0f}" if values else "-"


def main(paths):
    rows = [r for r in load(paths) if int(r.get("level", 0)) > 0]
    if not rows:
        print("no built-in level attempts found")
        return 1
    testers = len(paths)
    by_level = defaultdict(list)
    for r in rows:
        by_level[level_key(r)].append(r)
    keys = [("", lid) for lid in ORDER]
    for chapter in CHAPTERS:
        keys.extend(sorted((k for k in by_level if k[0] == chapter),
                           key=lambda k: by_level[k][0].get("position", k[1])))
    print(f"{testers} tester(s), {len(rows)} attempt(s)\n")
    has_chapters = any(key[0] for key in by_level)
    hint_label = "用过提示" if has_chapters else "看到第3级提示"
    head = ["关", "尝试", "通过人数", "首通用时中位(秒)", "撤销中位", "重开合计", hint_label, "进入死局合计", "B回退合计", "未解离开"]
    if has_chapters:
        head.extend(["浏览", "撞木槽"])
        print("「用过提示」按人数统计，主线只计看到第 3 级提示的人。\n")
    print(" | ".join(head))
    print(" | ".join(["---"] * len(head)))
    for key in keys:
        label = level_label(key)
        visits = by_level.get(key, [])
        attempts = [r for r in visits if not is_browse(r)]
        if key[0]:
            # Even a brief visit can include a hint or a collision before the first move.
            hints = len({r["tester"] for r in visits if r.get("hint_at") or r.get("max_hint", 0) >= 1})
            bumps = sum(e.get("type") == "bump_chute" for r in visits for e in r.get("events", []))
            dead = rewinds = "-"
            extra = [len(visits) - len(attempts), bumps]
        else:
            hints = len({r["tester"] for r in attempts if r.get("max_hint", 0) >= 3}) if attempts else "-"
            dead = sum(r.get("dead_entries", 0) for r in attempts)
            rewinds = sum(r.get("rewinds", 0) for r in attempts)
            extra = ["-", "-"] if has_chapters else []
        if not attempts:
            empty = [label, len(visits), "-", "-", "-", "-", hints, "-", "-", 0 if visits else "-"]
            print(" | ".join(map(str, empty + extra)))
            continue
        # Keep all visits in 尝试, but exclude browse-only testers from failures.
        browse_only = {r["tester"] for r in visits} - {r["tester"] for r in attempts}
        solvers = {r["tester"] for r in attempts if r.get("solved")}
        first_solve = []
        for t in solvers:
            mine = [r for r in attempts if r["tester"] == t]
            spent = 0.0
            for r in mine:  # time on this level until the first solve, across visits
                if r.get("solved"):
                    first_solve.append(spent + float(r.get("solve_at", r.get("seconds", 0))))
                    break
                spent += float(r.get("seconds", 0))
        print(" | ".join(str(x) for x in [
            label, len(visits), f"{len(solvers)}/{testers - len(browse_only)}", med(first_solve),
            med([r.get("undos", 0) for r in attempts]), sum(r.get("restarts", 0) for r in attempts),
            hints, dead, rewinds,
            sum(1 for r in attempts if r.get("end") in ("left_unsolved", "closed_unsolved")),
        ] + extra))
    print("\nMoments to review on the recordings:")
    flagged = 0
    rank = {key: index for index, key in enumerate(keys)}
    for r in sorted(rows, key=lambda r: (r["tester"], rank.get(level_key(r), len(keys)))):
        if is_browse(r):
            continue
        label = level_label(level_key(r))
        notes = []
        if r.get("end") in ("left_unsolved", "closed_unsolved") and float(r.get("seconds", 0)) >= 60:
            notes.append(f"gave up after {float(r['seconds']):.0f}s")
        if r.get("dead_entries", 0) >= 3:
            notes.append(f"hit a dead end {r['dead_entries']}x (first at {float(r.get('first_dead_at', 0)):.0f}s)")
        if r.get("max_hint", 0) >= 3:
            notes.append("needed the final hint")
        if r.get("tool_wasted"):
            notes.append("opened the tool crate at full pulls (rope wasted)")
        if r.get("solved") and float(r.get("solve_at", 0)) >= 300:
            notes.append(f"solved but took {float(r['solve_at']):.0f}s")
        if notes:
            flagged += 1
            print(f"  tester {r['tester']} · level {label} · " + "; ".join(notes))
    if not flagged:
        print("  none")
    return 0


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1:]))

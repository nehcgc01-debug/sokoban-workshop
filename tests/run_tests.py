"""Linux: python tests/run_tests.py /path/to/godot
Imports clean ZIP resources first. Every engine error, ObjectDB leak, failed exit, timeout or
missing suite completion marker fails the run. Saves use disposable directories.
"""
import json, os, pathlib, re, shutil, subprocess, sys, tempfile
if os.name == 'nt':
    raise SystemExit('Automated runner is validated on Linux only. Use manual acceptance on Windows; never run individual write tests against your real saves.')
source_project = pathlib.Path(__file__).resolve().parents[1]
project_workspace = tempfile.TemporaryDirectory(prefix='kuro_project_')
project = pathlib.Path(project_workspace.name) / 'project'
shutil.copytree(source_project, project, ignore=shutil.ignore_patterns('.godot','__pycache__','test_evidence'))
godot = sys.argv[1] if len(sys.argv) > 1 else shutil.which('godot') or shutil.which('godot4')
if not godot:
    raise SystemExit('Pass the path to your Godot 4.6 executable.')

def isolated_env(folder):
    root = pathlib.Path(folder)
    env = os.environ.copy()
    env['HOME'] = env['USERPROFILE'] = folder
    for key, sub in [('XDG_CONFIG_HOME','config'),('XDG_CACHE_HOME','cache'),('XDG_DATA_HOME','data'),('APPDATA','appdata'),('LOCALAPPDATA','localappdata')]:
        env[key] = str(root/sub)
        (root/sub).mkdir(exist_ok=True)
    env['KURO_EXPECTED_USER_DIR'] = str(root/'data'/'godot'/'app_userdata'/'Kuro_sukobann_menuwarm')
    return env

def checked_run(command, env=None, marker=None):
    result = subprocess.run(command, env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
    print(result.stdout, end='', flush=True)
    plain = re.sub(r'\x1b\[[0-9;]*m', '', result.stdout)
    if 'ObjectDB instances leaked at exit' in plain:
        raise SystemExit(f'FAILED: ObjectDB instances leaked at exit ({command[-1]})')
    if result.returncode != 0 or re.search(r'(?m)^\s*(?:SCRIPT ERROR:|ERROR:|Parse Error:)', plain):
        raise SystemExit('FAILED: nonzero exit or engine error; not a passing test run.')
    if marker and marker not in plain:
        raise SystemExit('FAILED: missing completion marker: ' + marker)
    return plain

def check_browsing():
    visit = dict(level=1, solved=False, seconds=4.99, moves_made=0, end='left_unsolved')
    lamps = dict(visit, chapter='两盏灯', level_number=1)
    spring = dict(visit, chapter='春日笺', level_number=1)
    night3 = dict(lamps, level=3, level_number=3, seconds=15)
    bump = dict(type='bump_chute', actor='小禾', time=1, steps=0)
    with tempfile.TemporaryDirectory(prefix='kuro_browse_') as folder:
        paths = []
        for name, records in [
            ('a', [visit, dict(lamps, steps=1), spring, dict(spring, level_number=2, events=[bump]),
                   dict(night3, hint_at=[2], events=[bump, bump]), night3,
                   dict(visit, level=3, max_hint=2, hint_at=[1, 2], dead_entries=2)]),
            ('b', [dict(lamps, seconds=5), dict(lamps, moves_made=1, steps=0),
                   dict(spring, seconds=61, end='closed_unsolved', max_hint=1),
                   dict(spring, solved=True, seconds=3, end='win_then_left', hint_at=[1]),
                   dict(night3, max_hint=1, events=[bump, dict(type='hint')]),
                   dict(visit, level=3, max_hint=3, rewinds=1)]),
        ]:
            path = pathlib.Path(folder) / (name + '.jsonl')
            path.write_text(''.join(json.dumps(r) + '\n' for r in records), encoding='utf-8')
            paths.append(path)
        original = [path.read_bytes() for path in paths]
        summary = checked_run([sys.executable, str(project/'tools/playtest_summary.py'), *paths],
                              marker='春日笺 01 · gave up after 61s')
        if original != [path.read_bytes() for path in paths]:
            raise SystemExit('FAILED: summary changed the raw logs')
    table = [line.split(' | ') for line in summary.splitlines() if ' | ' in line]
    columns = ['尝试', '通过人数', '未解离开', '浏览']
    counts = {row[0]: [row[table[0].index(col)] for col in columns] for row in table[2:]}
    for label, expected in [('01', ['1', '0/2', '1', '-']),
                            ('两盏灯 01', ['3', '0/1', '2', '1']),
                            ('春日笺 01', ['3', '1/1', '1', '1']),
                            ('春日笺 02', ['1', '-', '0', '1'])]:
        if counts.get(label) != expected:
            raise SystemExit(f'FAILED: {label} expected {expected}, got {counts.get(label)}')
    print('PLAYTEST BROWSING TEST PASSED')
    metrics = ['用过提示', '进入死局合计', 'B回退合计', '撞木槽']
    for label, expected in [('两盏灯 03', ['2', '-', '-', '3']),
                            ('春日笺 01', ['1', '-', '-', '0']),
                            ('春日笺 02', ['0', '-', '-', '1']),
                            ('03', ['1', '2', '1', '-'])]:
        row, = (row for row in table[2:] if row[0] == label)
        actual = [row[table[0].index(col)] for col in metrics]
        if actual != expected:
            raise SystemExit(f'FAILED: {label} expected {expected}, got {actual}')
    print('PLAYTEST HINT AND CHUTE TEST PASSED')

check_browsing()

# Godot loads a global GUI theme before first import. Bootstrap the isolated
# copy without that setting, restore it, then require a clean normal import.
config = project / 'project.godot'
original_config = config.read_bytes()
config.write_text(re.sub(r'(?m)^theme/custom=.*\n?', '', original_config.decode('utf-8')))
try:
    with tempfile.TemporaryDirectory(prefix='kuro_bootstrap_') as folder:
        checked_run([godot,'--headless','--path',str(project),'--editor','--import'],isolated_env(folder))
finally:
    config.write_bytes(original_config)
with tempfile.TemporaryDirectory(prefix='kuro_import_') as folder:
    checked_run([godot,'--headless','--path',str(project),'--editor','--import'],isolated_env(folder))

suites = {
 'spring':'SPRING TESTS PASSED',
 'spring_motion':'SPRING MOTION TESTS PASSED',
 'chapter_playtest':'CHAPTER PLAYTEST TESTS PASSED',
 'duet':'DUET TESTS PASSED',
 'seasons':'SEASONS TESTS PASSED',
 'mail':'MAIL TESTS PASSED',
 'storage':'STORAGE TESTS: 24/24', 'gameplay':'GAMEPLAY TESTS: 14/14',
 'editor':'EDITOR TESTS PASSED: 16', 'editor_more':'MORE EDITOR TESTS PASSED: 4',
 'navigation':'NAVIGATION TESTS: 14/14', 'demo':'DEMO TESTS: 3/3',
 'product':'PRODUCT TESTS: 9', 'menu_focus':'MENU FOCUS TESTS: 10/10',
 'editor_pull':'EDITOR PULL TESTS PASSED: 6', 'pull':'PULL TESTS: 34/34',
 'animation':'ANIMATION TESTS: 17/17', 'audio':'AUDIO TESTS: 16/16', 'modal_cancel':'MODAL CANCEL TESTS: 8/8', 'tutorial_state':'TUTORIAL STATE TESTS: 10/10', 'keyboard_progress':'KEYBOARD PROGRESS TESTS: 21/21', 'copy_review':'COPY REVIEW TESTS: 12/12', 'append_levels':'APPEND LEVELS TESTS: 40/40', 'guidance':'GUIDANCE TESTS: 21/21', 'feedback':'FEEDBACK TESTS: 8/8', 'workshop_ending':'WORKSHOP ENDING TESTS: 10/10', 'dead_state':'DEAD STATE SUITE PASSED', 'product_v79':'V79 PRODUCT SUITE PASSED', 'creator':'CREATOR SUITE PASSED', 'v710':'V710 SUITE PASSED', 'progress_order':'PROGRESS ORDER TESTS: 12/12', 'v711':'V711 SUITE PASSED', 'playtest':'PLAYTEST SUITE PASSED', 'close_draft':'CLOSE DRAFT TESTS: 21/21', 'draft_keep':'DRAFT KEEP SUITE PASSED', 'window':'WINDOW SUITE PASSED', 'v713':'V713 SUITE PASSED', 'v7131':'V7131 SUITE PASSED', 'lab_tool':'LAB TOOL SUITE PASSED', 'lab2':'LAB2 SUITE PASSED', 'lab3':'LAB3 SUITE PASSED', 'lab4':'LAB4 SUITE PASSED', 'lab5':'LAB5 SUITE PASSED', 'lab6':'LAB6 SUITE PASSED', 'music_preview':'MUSIC PREVIEW TESTS: 12/12', 'menuwarm':'MENUWARM SUITE PASSED', 'exit_guard_draft':'EXIT GUARD DRAFT TESTS: 10/10', 'exit_guard_menu':'EXIT GUARD MENU TESTS: 9/9', 'menuwarm_v31':'MENUWARM V3.1 TESTS: 31/31',
 'menuwarm_v32':'MENUWARM V3.2 TESTS: 59/59',
 'interaction_a':'INTERACTION A TESTS: 31/31',
 'interaction_b':'INTERACTION B TESTS: 69/69',
 'blind_prep':'BLIND PREP TESTS: 36/36',
 'post_submission_ending':'POST SUBMISSION ENDING TESTS: 33/33'
}
for suite, marker in suites.items():
    with tempfile.TemporaryDirectory(prefix='kuro_test_') as folder:
        checked_run([godot,'--headless','--path',str(project),'--script',f'res://tests/{suite}_tests.gd'],isolated_env(folder),marker)
        if suite == 'chapter_playtest':
            export, = pathlib.Path(folder).rglob('kuro_playtest_*.jsonl')
            summary = checked_run([sys.executable, str(project/'tools/playtest_summary.py'), str(export)])
            for expected in ['01 | 1 | 0/1', '两盏灯 01 | 1 | 1/1', '春日笺 01 | 2 | 1/1']:
                if not any(line.startswith(expected + ' |') for line in summary.splitlines()):
                    raise SystemExit('FAILED: missing separate summary row: ' + expected)
checked_run([sys.executable,str(project/'tests/solve_levels.py')], marker='All 11 curated demo levels are solvable.')
print(f'All {len(suites)} Godot suites and the curated-level solver passed with isolated save directories and clean resource import.')

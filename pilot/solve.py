"""Independent shortest paths for autumn/winter. A key press that moves counts as one step."""
from collections import deque
from pathlib import Path
import re

def solve(board, suits, charges):
    start = board.index('@')
    walls, goals, boxes = [frozenset(i for i, c in enumerate(board) if c == symbol)
                           for symbol in '#.$']
    pending = deque([(start, boxes, charges, '')])
    visited = set()
    while pending:
        p, crates, n, route = pending.popleft()
        if crates == goals:
            return route
        state = p, crates, n
        if state in visited:
            continue
        visited.add(state)
        for d, key in zip((-9,9,-1,1),'UDLR'):
            q = p + d
            if q in walls:
                continue
            if q not in crates:
                pending.append((q, crates, n, route + key))
                continue
            front = q + d
            if front in walls:
                continue
            if front in crates:
                if n and 'A' in suits and front+d not in crates|walls:
                    pending.append((q, crates-{q}|{front+d}, n-1, route+'A'+key))
                continue
            pending.append((q, crates-{q}|{front}, n, route+key))
            if n and 'W' in suits:
                target = front
                while target not in goals and target+d not in crates|walls:
                    target += d
                pending.append((q, crates-{q}|{target}, n-1, route+'W'+key))
    return None

def count(route):
    return None if route is None else sum(k in 'UDLR' for k in route)

if __name__ == '__main__':
    folder = Path(__file__).parent
    base = re.findall(r'"(#[^"]{61}#)"', (folder.parent/'seasons.gd').read_text(encoding='utf8'))
    cells = re.findall(r'"(#[^"]{7}#)"', (folder/'visit.gd').read_text(encoding='utf8'))
    assert len(cells) == 14
    autumn, winter = ''.join(cells[:7]), ''.join(cells[7:])
    for name, board, suits, n, expected in [
        ('original A3', base[8], 'A', 1, None), ('original A3', base[8], 'A', 2, 27),
        ('original W1', base[9], '', 0, 6), ('original W1',base[9], 'W', 1, 5),
        ('trial A3',autumn,'A',2,13), ('trial A3',autumn,'AW',2,9),
        ('trial W1',winter,'',0,7), ('trial W1',winter,'W',1,3)]:
        path = solve(board, suits, n)
        print(name, suits, n, count(path), path)
        assert count(path) == expected

"""Run python3 tools/m6/test/geometry.py [world.svg] against the saved map.

Only the geometry subset emitted by draw_map.py is needed. Ignore the dark
keyline around each route, but test the entire gold stroke, not just its axis.
"""
from collections import Counter
import json
from pathlib import Path
import re
import sys
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1]
SVG = '{http://www.w3.org/2000/svg}'
SIGNS = {
    'gun': '枪', 'west_ladder': '西梯', 'east_ladder': '东梯', 'loft': '登岸',
    'encounter_P07_clear': '篱战', 'town_arrival': '米拉', 'heart_inspected': '调查',
    'encounter_P21_clear': '主战', 'encounter_P21_clear+intro_active_skill': '胜＋领技',
    'town_east_wicket_open': '东闩', 'forest_slope_return_open': '林闩',
    'W': '攀', 'H': '钩', 'D': '跳', '': ''
}


def transform(group):
    match = re.fullmatch(r'translate\((\S+) (\S+)\) rotate\(0\) scale\((\S+)\)',
                         group.get('transform', ''))
    if not match:
        raise ValueError(f"Unsupported transform on {group.get('id')}")
    return tuple(map(float, match.groups()))


def points(path):
    """Flatten quadratic arcs with 32 chords per arc."""
    result = []
    for cmd, chunk in re.findall(r'([a-zA-Z])([^a-zA-Z]*)', path):
        args = list(map(float, chunk.split()))
        if cmd == 'M' and not result or cmd == 'L':
            x, y = args
        elif cmd == 'l':
            x, y = x + args[0], y + args[1]
        elif cmd == 'H':
            x, = args
        elif cmd == 'V':
            y, = args
        elif cmd == 'Q':
            a, b, u, v = args
            for n in range(1, 32):
                t = n / 32
                s = 1 - t
                result.append((x*s*s + 2*s*t*a + t*t*u, y*s*s + 2*s*t*b + t*t*v))
            x, y = u, v
        elif cmd == 'Z':
            x, y = result[0]
        else:
            raise ValueError(f'Unsupported path command {cmd} in {path}')
        result.append((x, y))
    return result


def inside(point, polygon):
    x, y = point
    crossings = 0
    for (a, b), (c, d) in zip(polygon, polygon[1:]):
        if (b > y) != (d > y) and x < a + (y-b)*(c-a)/(d-b):
            crossings += 1
    return crossings % 2 == 1


def distance2(p, a, b):
    """Squared distance from p to segment ab."""
    dx, dy = b[0]-a[0], b[1]-a[1]
    u, v = p[0]-a[0], p[1]-a[1]
    t = max(0, min(1, (u*dx + v*dy) / (dx*dx + dy*dy or 1)))
    return (u-t*dx)**2 + (v-t*dy)**2


def turn(a, b, c):
    return (b[0]-a[0])*(c[1]-a[1]) - (b[1]-a[1])*(c[0]-a[0])


def touches(a, b, c, d, radius):
    for k in (0, 1):
        if max(a[k], b[k]) + radius < min(c[k], d[k]) or max(c[k], d[k]) + radius < min(a[k], b[k]):
            return False
    if turn(a, b, c)*turn(a, b, d) < 0 and turn(c, d, a)*turn(c, d, b) < 0:
        return True
    return min(distance2(a, c, d), distance2(b, c, d),
               distance2(c, a, b), distance2(d, a, b)) <= radius**2


def verify(svg):
    doc = ElementTree.parse(svg).getroot()
    edges = json.loads((ROOT / 'data/plan.json').read_text(encoding='utf-8'))['edges']
    expected = {f"room-{edge[k]}" for edge in edges for k in ('a', 'b')}
    expected.update(f'edge-{i}' for i in range(len(edges)))
    groups = doc.findall(SVG+'g')
    ids = Counter(g.get('id') for g in groups if g.get('id', '').startswith(('room-', 'edge-')))
    if ids != Counter(expected):
        return [f'Room and edge IDs differ: extra {ids-Counter(expected)}, missing {Counter(expected)-ids}']

    rooms, signs, errors = {}, [], []
    for g in groups:
        if g.get('id', '').startswith('room-'):
            name = g.get('id')[5:]
            x, y, z = transform(g)
            outline = g.find(f"{SVG}path[@class='cavity']")
            rooms[name] = [(x+z*u, y+z*v) for u, v in points(outline.get('d'))]
        elif [node.tag for node in g] == [SVG+'path', SVG+'text']:
            signs.append((transform(g)[:2], g[1].text))

    for i, edge in enumerate(edges):
        name = f"edge-{i} {edge['a']} → {edge['b']}"
        group = doc.find(f"{SVG}g[@id='edge-{i}']")
        paths = group.findall(SVG+'path')
        if len(paths) != 3 or paths[-1].get('class') != 'traverse' or len({p.get('d') for p in paths}) != 1:
            errors.append(f'{name}: route layers disagree')
            continue
        radius = float(paths[1].get('stroke-width')) / 2
        line = points(paths[1].get('d'))
        segments = list(zip(line, line[1:]))
        for k, p in [('a', line[0]), ('b', line[-1])]:
            if not inside(p, rooms[edge[k]]):
                errors.append(f'{name}: endpoint {p} outside {edge[k]}')
        for room, poly in rooms.items():
            if room in (edge['a'], edge['b']):
                continue
            if inside(line[0], poly) or any(touches(a, b, c, d, radius) for a, b in segments
                                          for c, d in zip(poly, poly[1:])):
                errors.append(f'{name}: gold stroke touches {room}')

        gate = edge['gate']
        wanted = SIGNS[gate] if gate in SIGNS else '＋'.join(SIGNS[k] for k in gate.split('+'))
        here = [(p, text) for p, text in signs if any(distance2(p, a, b) < 1 for a, b in segments)]
        if [text for _, text in here] != ([wanted] if wanted else []):
            errors.append(f'{name}: expected sign {wanted!r}, got {here}')
        for sign in here:
            signs.remove(sign)
    if signs:
        errors.append(f'Signs away from all lines: {signs}')
    if not errors:
        print(f'OK: {len(rooms)} rooms and exits, {len(edges)} connections, endpoints, clearance and gate signs')
    return errors


if __name__ == '__main__':
    issues = verify(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'world.svg')
    if issues:
        sys.exit('\n'.join(issues))

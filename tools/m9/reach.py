"""Static upper bound, no movement simulation. Ignore events not explicitly blocked."""
from collections import defaultdict, deque
from tools.m69.source import locked_data

PROGRESSION = ('encounter_P07_clear', 'town_arrival', 'heart_inspected',
               'encounter_P21_clear', 'intro_active_skill')


def reachable(blocked, start='P01', opened=()):
    """Return (room, zone) tuples. A first-open door is directional until unlocked.

    Opening it from its allowed side adds no new nodes by permitting reverse
    travel to a location already visited. Use opened for a pre-existing save.
    """
    _, data, _ = locked_data()
    zones = {r['id']: r['default_zone'] for r in data['rooms']}
    graph = defaultdict(list)
    for edge in data['doors']:
        if not blocked.isdisjoint(edge['requires']):
            continue
        a, b = edge['a'], edge['b']
        ends = edge.get('zone_by_room', {})
        for src, dst in ((a, b), (b, a)):
            if edge.get('one_way_from') not in (None, src) and edge.get('unlock_flag') not in opened:
                continue
            graph[src, ends.get(src, zones[src])].append((dst, ends.get(dst, zones[dst])))
    for room in data['rooms']:
        for link in room['zone_links']:
            a, b = (room['id'], link['from']), (room['id'], link['to'])
            if blocked.isdisjoint(link['requires']):
                graph[a].append(b)
            if blocked.isdisjoint(link['reverse_requires']):
                graph[b].append(a)
    todo = deque([(start, zones[start])])
    seen = set(todo)
    while todo:
        for target in graph[todo.popleft()]:
            if target not in seen:
                seen.add(target)
                todo.append(target)
    return seen


def early(index):
    return reachable(set(PROGRESSION[index:]) | set('WHDQ'))


if __name__ == '__main__':
    for n in range(len(PROGRESSION) + 1):
        places = early(n)
        print(PROGRESSION[n - 1] if n else 'start',
              sorted(z or r for r, z in places if r.startswith('P')),
              'G08 reachable:', any(r == 'G08' for r, _ in places))

"""Regression checks for this specific P07 cut, independent of creative acceptance."""
import json
from pathlib import Path

from encode import BASE, checked

HERE = Path(__file__).resolve().parent


def load(name, route):
    out = BASE / (name + '-sim')
    for filename, src in [('sequence.json', route), ('room.json', 'room.json')]:
        if (out / filename).read_bytes() != (HERE / src).read_bytes():
            raise ValueError((name, filename))
    return checked(out)


def expect(valid, label):
    if not valid:
        raise ValueError(label)


def combat(rows):
    sealed = [r for r in rows if r['room'] == 'P07' and r['active']]
    start, end = sealed[0]['t'], sealed[-1]['t']
    expect(len(sealed) == end - start + 1, 'gap between waves')
    expect({r['wave'] for r in sealed} == {0, 1, 2}, 'wave order')
    expect([r['wave'] for r in sealed] == sorted(r['wave'] for r in sealed), 'went backwards')
    for r in sealed:
        t = r['t']
        gates = r['gates']
        expect(all(not gates[g]['open'] and gates[g]['layer'] == 1
                   for g in ('entry_gate', 'exit_gate')), ('seal', t))
        expect((r['cx'], r['cy']) == (1150, 515) and abs(r['zoom'] - 1.6) < 1e-5, ('camera', t))
        expect(r['player_visible'] and all(e['dead'] or e['same_screen']
                                           for e in r['enemies'].values()), ('actor', t))
        expect(all(p['visible'] for p in r['warning_points']), ('warning', t))
    release = rows[end + 1]
    expect(release['released'] and all(release['gates'][g] == {'open': True, 'layer': 0}
                                      for g in ('entry_gate', 'exit_gate')), 'release')
    expect(all(e['dead'] for e in release['enemies'].values()), 'living enemy at release')
    return start, end + 1, release['hp']


def panels():
    for name, count in [('round1', 300), ('round2', 690), ('finish', 1240)]:
        remaining = count
        route = []
        for step in json.loads((HERE / 'show.json').read_text()):
            step['n'] = min(remaining, step['n'])
            route.append(step)
            remaining -= step['n']
            if not remaining:
                break
        expect(not remaining, name)
        (BASE / (name + '.json')).write_text(json.dumps(route))


if __name__ == '__main__':
    show = load('show', 'show.json')
    wall = load('wall', 'wall.json')
    other = load('independent', 'study/live-inputs.json')
    expect(combat(show) == (185, 939, 5), 'show')
    expect(combat(wall) == (185, 952, 3), 'wall')
    expect(combat(other) == (192, 1242, 4), 'independent')
    for t, party in [(265, {'fly1', 'press1'}), (673, {'fly2', 'press2', 'near2'})]:
        expect({k for k, v in show[t]['enemies'].items() if not v['dead']} == party, ('cast', t))
    expect(show[327]['carrier']['middle']['top'] == 566 and
           show[346]['carrier']['middle']['top'] > 596, 'plate has not opened the line')
    expect(show[860]['carrier']['middle']['rider'] and show[860]['flock']['fly2']['phase'] == 'rush'
           and show[860]['y'] > show[860]['enemies']['fly2']['y'], 'underpass')
    for rows, at, leave in [(show, 1160, 1375), (other, 1872, 2050)]:
        expect(all(not r['clear'] and r['gold'] == 0 for r in rows[:at]), 'early payment')
        expect(all(r['clear'] and r['gold'] == 35 for r in rows[at:]), 'confirmation')
        expect(next(r['t'] for r in rows if r['room'] == 'P08') == leave, 'east transfer')
    panels()
    print('P07 OK: three input paths, two waves, camera, lift, reward and exit. Atlas inputs ready.')

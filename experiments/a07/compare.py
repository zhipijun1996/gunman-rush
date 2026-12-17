"""A0 playback checks. A shot is tied to its real scene tick, never a replay sprite."""
import argparse
import json
import hashlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'build/a07'
sys.path.insert(0, str(ROOT / 'experiments/arena7'))
import encode


def digest(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def require(value, reason):
    if not value:
        raise ValueError(reason)


def parity(a, b):
    require(len(a) == len(b), 'different playback lengths')
    for i, (one, two) in enumerate(zip(a, b)):
        if one != two:
            raise ValueError((i, [k for k in one.keys() | two.keys() if one.get(k) != two.get(k)]))


def inspect(path, rows):
    room = json.loads((path / 'room.json').read_text())
    zone, = [z for z in room['camera']['zones'] if z.get('encounter') == 'enc_P07']
    x, y, w, h = zone['display']
    require((w, h) == (800, 450), 'ordinary viewport')
    left, right = [room['entities'][key]['properties']['bounds'] for key in ('west_gate', 'east_gate')]
    require((x, x + w) == (left[0], right[0] + right[2]), 'shutter edges')
    active = [r for r in rows if r['room'] == 'P07' and r['active']]
    require(active and active[-1]['t'] - active[0]['t'] + 1 == len(active), 'seal gap')
    for r in rows:
        if r['room'] == 'P07':
            require(abs(r['zoom'] - 1.6) < 1e-5, ('zoom changed', r['t']))
    for r in active:
        t = r['t']
        require((r['cx'], r['cy']) == (x + w/2, y + h/2), ('camera drift', t))
        require(r['player_visible'] and all(p['visible'] for p in r['warning_points']), ('visibility', t))
        require(all(e['dead'] or e['same_screen'] for e in r['enemies'].values()), ('offscreen', t))
        require(all(r['gates'][g] == {'open': False, 'layer': 1}
                    for g in ('entry_gate', 'exit_gate')), ('opened early', t))
    return dict(center=[x + w/2, y + h/2], view=zone['display'], shutter_edges=[x, x + w],
                sealed=[active[0]['t'], active[-1]['t']], ticks=len(active),
                x=[round(fn(r['x'] for r in active), 3) for fn in (min, max)],
                hp_loss=[r['t'] for r in active if r['hp'] < rows[r['t']-1]['hp']])


def compare():
    source = OUT / 'A-show-sim'
    standard = encode.checked(source)
    view = inspect(source, standard)
    require(standard[-1]['room'] == 'P08' and standard[-1]['gold'] == 35, 'did not finish')
    require(standard[860]['carrier']['middle']['rider'] and
            standard[860]['flock']['fly2']['phase'] == 'rush', 'underpass')
    require(all(r['hp'] == 5 for r in standard), 'main line hit')
    result = dict(steps=len(standard), main=view, source=digest(source / 'source.sha'),
                  inputs=digest(source / 'sequence.json'), room=digest(source / 'room.json'),
                  hits=[r['t'] for r in standard if r['damage']],
                  confirm=next(r['t'] for r in standard if r['gold'] == 35),
                  exit=next(r['t'] for r in standard if r['room'] == 'P08'), files={})
    for variant in 'ABC':
        path = OUT / (variant + '-show-film')
        for f in ['source.sha', 'sequence.json', 'room.json']:
            require(digest(path/f) == digest(source/f), variant+' differs at '+f)
        parity(standard, encode.checked(path))
        result['files'][variant] = digest(path / 'run.mp4')
    require(len(set(result['files'].values())) == 3, 'duplicate movies')
    for side, limit, index in [('west',794,0), ('east',1506,1)]:
        p = OUT / ('A-' + side + '-sim')
        require(digest(p/'room.json') == result['room'], 'edge room')
        require(digest(p/'source.sha') == result['source'], 'edge source')
        edge = inspect(p, encode.checked(p))
        require(abs(edge['x'][index] - limit) < .1 and edge['hp_loss'], 'wall not reached or unchallenged')
        result[side] = edge
    return result


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--encode', choices=list('ABCD'))
    args = cli.parse_args()
    if args.encode:
        encode.BASE = OUT
        name = args.encode + '-show'
        parity(encode.checked(OUT/('D-show-sim' if args.encode == 'D' else 'A-show-sim')), encode.checked(OUT/(name+'-film')))
        encode.export(name, compare=False)
    else:
        print(json.dumps(compare(), ensure_ascii=False, indent=2))

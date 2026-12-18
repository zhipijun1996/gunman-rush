"""Regional director's private notes, read on demand and never sent to a room."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tools.m8 import region


def report(data, geo, rows, room=None):
    cards = region.index(data['rooms'])
    notes = region.index(rows)
    region.require(notes.keys() <= cards.keys() and (room is None or room in cards), '区域外记录')
    scope = {room} if room else cards.keys()
    pairs = [(e['a'], e['b']) for e in geo['doors']
             if scope.intersection((e['a'], e['b'])) and e['a'] in cards and e['b'] in cards]
    adjacent = set().union(*pairs)
    result = {}
    for k in sorted(scope | adjacent):
        note = notes.get(k)
        entry = result[k] = dict(proposed=cards[k]['type'])
        if note is None:
            continue
        region.require(set(note) == {'id', 'stage', 'observed', 'pending', 'source', 'sha256'}, '仅记实况和待核差异')
        region.fields(note, 'stage observed source sha256')
        region.trace(note['source'])
        current = hashlib.sha256((region.ROOT / note['source']).read_bytes()).hexdigest()
        if current != note['sha256']:
            entry.update(recheck=note['source'])
        else:
            entry.update({f: note[f] for f in ('stage', 'observed', 'pending', 'source')})
    routes = [r['title'] for r in data['direction']['routes'] if scope.intersection(r['path'])]
    compare = [sorted((a, b)) for a, b in pairs
               if cards[a]['type'] == cards[b]['type'] != '开放']
    return dict(rooms=result, routes=routes, compare=compare)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--room')
    args = parser.parse_args()
    data, geo = region.dataset(), region.world()
    try:
        notes = region.read(region.DATA / 'ledger.json')
        print(json.dumps(report(data, geo, notes, args.room), ensure_ascii=False, indent=2))
    except (KeyError, TypeError, ValueError, OSError) as exc:
        parser.error(str(exc))

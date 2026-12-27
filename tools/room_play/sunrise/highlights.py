"""Derive a short-film --plan from the full sunrise itinerary. Run at the repository root."""
import argparse
from pathlib import Path

from journey import PLAN, PLAINS, maps, ranges, read, require, select, write


# Half-open 60 Hz intervals in the original route. Each interval produces one 30 fps file.
WINDOWS = {
    'through': '110:456 712:1946 3330:3768',
    'q04': '560:882',
    'under04': '502:786',
    'q11': '0:338',
    'counter': '0:290',
    'q10': '0:250 1190:1381',
    'climb10': '1040:1498',
    'q22': '2656:2956 3614:4050',
    'q21': '1860:2480',
    'q18': '264:869',
    'q09': '1280:1844',
    'back09': '1496:1724',
    'q14': '72:612 1204:1530',
    'q13': '372:704',
    'q15': '0:364',
    'q06': '1216:1770',
    'q07': '656:978',
    'q08': '728:1196',
    'q12': '222:577',
    'high12': '352:612',
    'q16': '772:1288',
    'q17': '802:1084',
    'well': '388:860 1040:1230 2032:2290',
    'reverse': '518:726 1266:1546',
    'ridge07': '420:624 1722:2096',
    'back21': '0:246',
}


def highlights(plan):
    require({j['key'] for j in plan} == WINDOWS.keys(), 'Recheck highlight routes')
    result = [dict(job, clips=WINDOWS[job['key']].split()) for job in plan]
    select(result, [], argparse.Namespace(clip=None, stills=False, maps_only=False))
    edges, filmed, primary = set(), set(), set()
    frames = files = transfers = 0
    for job, item in zip(plan, result):
        key, ticks = job['key'], job['ticks']
        spans = ranges(item['clips'], ticks)
        original = ranges(job.get('clips', ['0:']), ticks)
        for a, b in spans:
            require(any(lo <= a < b <= hi for lo, hi in original), (key, 'outside original film', a, b))
            frames += len(range(a, b, 2))
            files += 1

        route = job['route'].split(',')
        crossings = job['crossings']
        require(len(crossings) == len(route) - 1, (key, 'recheck crossings'))
        for i, (p, q) in enumerate(crossings):
            require(p <= job['starts'][i + 1] < q, (key, 'misaligned crossing', p, q))
            edge = tuple(sorted(route[i:i + 2]))
            edges.add(edge)
            for a, b in spans:
                if a < q and p < b:
                    require(a + 16 <= p and q + 16 <= b, (key, 'truncated crossing', p, q))
                    filmed.add(edge)
                    transfers += 1

        # Reserve at least three uninterrupted seconds in each room's primary take.
        targets = {room for room, _ in maps(job)}
        begins = [0] + [q for p, q in crossings]
        ends = [p for p, q in crossings] + [ticks]
        for room, lo, hi in zip(route, begins, ends):
            if room in targets and any(min(hi, b) - max(lo, a) >= 180 for a, b in spans):
                primary.add(room)

    require(PLAINS == primary, ('missing primary shots', sorted(PLAINS - primary)))
    require(filmed == edges, ('missing transfers', sorted(edges - filmed)))
    internal = sum(a in PLAINS and b in PLAINS for a, b in filmed)
    require(internal == 23, ('recheck internal connections', internal))
    print(f'HIGHLIGHTS {files} films, {frames} frames, {frames / 30:.3f} s, '
          f'{transfers} transfers, {internal} internal connections')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, help='new JSON file for journey.py --plan')
    args = parser.parse_args()
    write(args.output, highlights(read(PLAN)))


if __name__ == '__main__':
    main()

"""Verify a held finger turning left after one or two rejected exits."""
import json
from compare import OUT, encode, inspect, require, parity, digest


def check():
    single = OUT / 'G-recover-sim'
    movie = OUT / 'G-recover-film'
    twice = OUT / 'G-twice-keys'
    for other in (twice, movie):
        for filename in ('room.json', 'source.sha'):
            require(digest(other / filename) == digest(single / filename), 'different ' + filename)
    recorded = encode.checked(movie)
    parity(recorded, encode.checked(single))
    old = encode.checked(OUT / 'F-detour-film')
    parity(old[:1151], recorded[:1151])
    require(old[1151]['input']['x'] == -1 and old[1151]['axis'] == 0, 'expected old lost drag')
    result = {}
    for folder, failures, turn in [(movie, [1143], 1151), (twice, [1143, 1180], 1209)]:
        rows = encode.checked(folder)
        inspect(folder, rows)
        require(rows[-1]['room'] == 'P08', 'no exit')
        changes = [i for i in range(1, len(rows)) if rows[i]['gold'] != rows[i-1]['gold']]
        require(len(changes) == 1 and rows[-1]['gold'] == 35, 'duplicate or missing payment')
        confirm, = changes
        require(rows[confirm]['input']['use'] and rows[confirm-1]['prompt'], 'automatic interaction')
        attempts = [i for i in range(1, confirm) if rows[i]['crossing'] and not rows[i-1]['crossing']]
        require(attempts == failures and all(row['room'] == 'P07' for row in rows[:confirm]), 'lock bypass')
        require(all(r['input']['x'] == 1 for r in rows[attempts[-1]:turn]), 'unexpected release')
        require(rows[turn]['input']['x'] == -1 and rows[turn]['axis'] < 0
                and rows[turn]['x'] < rows[turn-1]['x'], 'lost reversal')
        require(all(r['x'] <= 2218.1 for r in rows[attempts[-1]+1:turn]), 'right stick replayed')
        result[folder.name] = dict(rejected=failures, reverse=turn, confirm=confirm,
                                   exit=next(r['t'] for r in rows if r['room'] == 'P08'))
    result['movie'] = digest(movie / 'run.mp4')
    return result


if __name__ == '__main__':
    print(json.dumps(check(), indent=2))

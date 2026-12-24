"""A2 regression. Compare against A1's successful and missed interactions."""
import json
from compare import OUT, digest, encode, inspect, parity, require


def check():
    baseline = OUT / 'F-show-sim'
    results = {}
    for name in ('show', 'detour'):
        film = OUT / ('F-' + name + '-film')
        sim = OUT / ('F-' + name + '-sim')
        for path in (film, sim):
            for filename in ('source.sha', 'room.json'):
                require(digest(path / filename) == digest(baseline / filename), str(path / filename))
        require(digest(film / 'sequence.json') == digest(sim / 'sequence.json'), 'input mismatch')
        rows = encode.checked(film)
        parity(rows, encode.checked(sim))
        view = inspect(film, rows)
        old = OUT / ('D-show-film' if name == 'show' else 'D-pilot-sim')
        require(digest(old / 'room.json') == digest(film / 'room.json'), 'geometry changed')
        original = encode.checked(old)
        parity(original, rows if name == 'show' else rows[:len(original)])
        require(rows[-1]['room'] == 'P08', 'no crossing')
        rewards = [i for i in range(1, len(rows)) if rows[i]['gold'] != rows[i-1]['gold']]
        require(len(rewards) == 1 and rows[-1]['gold'] == 35, 'single 35 reward')
        confirm, = rewards
        require(rows[confirm - 1]['prompt'] and rows[confirm]['input']['use'], 'unexpected reward')
        exit_at = next(row['t'] for row in rows if row['room'] == 'P08')
        require(confirm < exit_at and all(row['room'] == 'P08' for row in rows[exit_at:]), 'exit sequence')
        denied = [i for i in range(1, confirm) if rows[i]['crossing'] and not rows[i-1]['crossing']]
        require(denied == ([] if name == 'show' else [1143, 1330]), 'rejection mismatch')
        if name == 'detour':
            require(rows[1395]['gold'] == 0 and not rows[1395]['prompt'] and rows[1395]['released'],
                    'wrong state on east bank')
            require(rows[confirm]['x'] < rows[1395]['x'] and rows[confirm]['ground'], 'did not return')
        results[name] = dict(ticks=len(rows), view=view, denied=denied, confirm=confirm, exit=exit_at,
                             gold=rows[-1]['gold'], hp=rows[confirm]['hp'], movie=digest(film/'run.mp4'))
    return results


if __name__ == '__main__':
    print(json.dumps(check(), indent=2))

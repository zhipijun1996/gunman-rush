"""Run the carrier's timing, interrupted ride and same-room retry via controller inputs."""
import json
from pathlib import Path
from check_coin import check_coin
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent


def replay(directory, case, prefix, tail, ticks):
    entry = json.loads((HERE / f'{prefix}.json').read_text())
    approach = [row for row in entry['inputs'] if row[0] < 400]
    route, log = directory / f'{case}.json', directory / f'{case}.jsonl'
    route.write_text(json.dumps({'port': entry['port'], 'inputs': approach + tail, 'ticks': ticks}))
    run = subprocess.run(['bash', HERE / 'run.sh', f'route={route}', f'log={log}'],
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=120)
    if run.returncode or 'ERROR:' in run.stdout:
        raise RuntimeError(run.stdout[-1400:])
    rows = [json.loads(line) for line in log.read_text().splitlines()]

    check_coin(rows)

    def require(ok, message):
        if not ok:
            raise ValueError(f'{case}: {message}')

    def at(kind):
        return [e['tick'] for row in rows for e in row['events']
                if e['kind'] == kind and e['data'].get('i', 1) == 1]

    require(len(rows) == ticks and all(row['tick'] == i and row['run'] == 1 and row['hp'] > 0
                                      for i, row in enumerate(rows)), 'incomplete replay')
    extra = [row['extra'] for row in rows]
    require(at('mount')[0] == 394 and extra[394]['ride_steps'] == 0, 'stationary mount counted')
    if case in ('29', '30'):
        require(extra[-1]['ride_steps'] == int(case), 'incorrect number of supported ticks')
        require(all(row['floor'] and abs(row['feet'] - 360) < 1 and abs(row['x'] - 1433) < 3
                    for row in rows[-60:]), 'did not wait at coin')
        if case == '29':
            require(not at('unload') and not at('arrive') and not at('coin')
                    and not any(row['coin_claimed'] for row in rows), 'early release or claim')
        else:
            require(at('unload') == [424] and at('arrive') == [484] and at('coin') == [491],
                    'missed release, arrival or pickup')
    elif case == 'pause':
        require(at('board')[:2] == [393, 449] and extra[406]['ride_steps'] == 12
                and all(not rows[i]['floor'] and extra[i]['ride_steps'] == 12 for i in range(407, 449))
                and extra[449]['ride_steps'] == 13, 'airborne progress did not pause and resume')
        require(at('unload') == [466] and at('arrive') == [526] and not at('coin')
                and all(row['cargo'] == 'rack' for row in extra[526:])
                and extra[-1]['herd'][1][2] == 'gone', 'unclaimed cargo left the rack')
    else:
        require(at('sink') == [658] and extra[720]['herd'][1][2] == 'gone'
                and at('restock') == [761] and extra[760]['ride_steps'] == 12
                and extra[761]['ride_steps'] == 0 and extra[761]['cargo'] == 'barn',
                'reset before leaving the edge or retained failed progress')
        require(at('mount') == [394, 861] and at('unload') == [891] and at('arrive') == [951]
                and at('coin') == [992] and rows[-1]['coin_claimed'], 'retry failed')
    print(case, 'release', at('unload'), 'arrival', at('arrive'), 'claim', at('coin'))


def main():
    base = Path('/dev/shm/herd/haul')
    base.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=base) as tmp:
        directory = Path(tmp)
        for jump in (424, 425):
            replay(directory, str(jump - 395), 'ride', [
                [jump, -1, True], [jump + 32, -1, True, 2, 1], [497, 0],
            ], 560)
        replay(directory, 'pause', 'match', [[407, -1, True], [431, -1]], 710)
        # Land back on the bank. Wait until after the wings fold, then leave and ring again.
        replay(directory, 'retry', 'match', [
            [407, 1, True], [435, 0], [720, 1], [775, 0, False, 1, 0], [800, 0],
            [827, -1, True], [852, 0], [955, -1, True], [980, -1],
        ], 1020)


if __name__ == '__main__':
    main()

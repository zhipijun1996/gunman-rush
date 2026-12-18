"""Replay four former shortcuts to the coin. Reaching the rack is legal."""
import json
from pathlib import Path
from check_coin import check_coin
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent

# Old build awarded the pickup at ticks 542, 462, 435 and 462 respectively.
# Keep the real entrance inputs, then jump, fire and wait at the old pickup.
# The left approach includes a ride on the valley animal, never the hay carrier.
CASES = {
    'left-board': ('back', 434, [
        [451, -1], [488, -1, True], [509, -1, True, 1, 5], [548, 0],
    ]),
    'right-board': ('low', 342, [
        [410, -1, True], [431, -1, True, 1, 5], [468, 0],
    ]),
    # Absorb the horn, burst off the bank, coyote jump, then fire again.
    'bank': ('low', 200, [
        [353, -1, False, 1, 0], [359, -1, True], [388, -1, True, 116, 101], [441, 0],
    ]),
    # Land at the leading wing for a single tick. Wait past normal unloading.
    'wing': ('ride', 311, [
        [349, 0], [360, -1, True], [390, -1], [394, -1, True],
        [426, -1, True, 2, 1], [468, 0],
    ]),
}


def replay(name, directory):
    source, cutoff, tail = CASES[name]
    entry = json.loads((HERE / f'{source}.json').read_text())
    prefix = [row for row in entry['inputs'] if row[0] <= cutoff]
    tape = {'port': entry['port'], 'ticks': tail[-1][0] + 100, 'inputs': prefix + tail}
    route = directory / f'{name}.json'
    log = directory / f'{name}.jsonl'
    route.write_text(json.dumps(tape))
    result = subprocess.run(['bash', HERE / 'run.sh', f'route={route}', f'log={log}', 'claimed=0'],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=120)
    if result.returncode or 'ERROR:' in result.stdout:
        raise RuntimeError(result.stdout[-1400:])
    rows = [json.loads(line) for line in log.read_text().splitlines()]
    events = [event for row in rows for event in row['events']]

    check_coin(rows)

    def require(ok, reason):
        if not ok:
            raise ValueError(f'{name}: {reason}')

    def ticks(kind, index=None):
        return [e['tick'] for e in events if e['kind'] == kind
                and (index is None or e['data'].get('i') == index)]

    require(len(rows) == tape['ticks'] and all(row['run'] == 1 and row['tick'] == i
            and row['hp'] > 0 for i, row in enumerate(rows)), 'incomplete replay')
    jump, shot = tail[-3][0], tail[-2][0]
    require(jump in ticks('jump') and shot in ticks('shot'), 'missing jump or air shot')
    if name == 'wing':
        require(ticks('board', 1) == [jump - 1] and not rows[jump]['floor']
                and rows[jump - 1]['x'] < 1862, 'missed one-tick wing contact')
    else:
        require(not ticks('board', 1) and not ticks('mount', 1), 'rode the carrier')
    if name == 'bank':
        require(353 in ticks('shot') and not rows[jump - 1]['floor']
                and any(e['kind'] == 'hurt' and e['data']['kind'] == 'horn' for e in events),
                'missed horn or grounded burst into coyote jump')
    if name == 'left-board':
        require(ticks('board', 2), 'missed valley animal')
    require(all(row['floor'] and abs(row['feet'] - 360) < 1 and abs(row['x'] - 1433) < 8
                for row in rows[-90:]), 'did not wait at pickup')
    require(not ticks('coin') and not any(row['coin_claimed'] for row in rows),
            f'collected without riding at {ticks("coin")}')
    print(name, 'rack reached, no coin')


def main():
    base = Path('/dev/shm/herd')
    base.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=base) as directory:
        for name in CASES:
            replay(name, Path(directory))


if __name__ == '__main__':
    main()

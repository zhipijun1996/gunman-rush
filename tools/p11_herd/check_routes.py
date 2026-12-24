"""Validate the actual isolated room. Tape inputs never set actor positions or outcomes."""
import json
from pathlib import Path
from check_coin import check_coin
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROUTES = ('ride', 'low', 'back', 'fast', 'match')


def check(route, trace):
    def require(ok, reason):
        if not ok:
            raise ValueError(f'{route}: {reason}')

    tape = json.loads((HERE / f'{route}.json').read_text())
    require(len(trace) == tape['ticks'] and all(row['tick'] == i for i, row in enumerate(trace)), 'missing ticks')
    check_coin(trace, paid=route == "back")
    events = [e for row in trace for e in row['events']]
    def at(kind, index=None):
        return [e['tick'] for e in events if e['kind'] == kind and
                (index is None or e['data'].get('i') == index)]

    require(trace[-1]['exit'] == 3 - tape['port'] and len(at('exit')) == 1, 'incorrect boundary')
    require(not at('death') and all(row['hp'] == 5 and row['run'] == 1 for row in trace), 'unexpected damage or reset')
    require(all(-225 <= row['y']-18-row['cy'] and row['feet']-row['cy'] <= 225
                and abs(row['x']-row['cx']) <= 400 for row in trace if not row['exit']), 'actor leaves view')
    for axis in ('cx', 'cy'):
        speeds = [b[axis]-a[axis] for a,b in zip(trace, trace[1:])]
        require(not any(a*b < 0 and b*c < 0 and min(abs(a),abs(b),abs(c)) > .35
                        for a,b,c in zip(speeds,speeds[1:],speeds[2:])), 'rapid camera reversals')
    if route in ('ride', 'match', 'fast'):
        require(len(at('unload',1)) == len(at('coin')) == 1, 'unload or coin count')
        require(at('mount',1) and at('board',1) and
                at('mount',1)[0] < at('unload',1)[0] < at('arrive',1)[0] <= at('coin')[0] < at('board',1)[-1],
                'carrier and player did not meet again')
    elif route == 'back':
        require(all(row['coin_claimed'] for row in trace) and not at('coin'), 'claimed coin respawned')
        require(at('bell',2) and at('board',2) and at('bell',2)[0] < at('board',2)[0], 'return carrier missed')
    else:
        require(not at('coin') and at('charge',2) and max(row['feet'] for row in trace) > 838, 'valley encounter missed')
    print(route, 'exit', at('exit')[0], 'boarding', at('board'), 'coin', at('coin'))


def main():
    base = Path('/dev/shm/herd')
    base.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=base) as tmp:
        for route in ROUTES:
            log = Path(tmp)/f'{route}.jsonl'
            run = subprocess.run(['bash', HERE/'run.sh', f'route={HERE / (route+".json")}',
                                  f'log={log}', f'claimed={int(route == "back")}'],
                                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=120)
            if run.returncode or 'ERROR:' in run.stdout:
                raise RuntimeError(run.stdout[-1400:])
            check(route, [json.loads(line) for line in log.read_text().splitlines()])


if __name__ == '__main__':
    main()

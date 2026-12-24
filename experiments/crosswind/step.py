"""Send player actions to an existing CW_LIVE session. Reports only player-facing frames."""
from pathlib import Path
import json
import sys
import time

folder = Path(__file__).resolve().parents[2] / 'build/crosswind' / (sys.argv[1] + '-live-session')
ready = folder / 'ready'


def wait_ready():
    for _ in range(1200):
        if ready.is_file():
            return
        time.sleep(.1)
    raise SystemExit('No active session')


wait_ready()
if len(sys.argv)>2:
    seq = json.loads(sys.argv[2])
    ready.unlink()
    tmp = folder / 'request'
    tmp.write_text(json.dumps(seq))
    tmp.replace(folder / 'next')
    if not seq:
        sys.exit()
    wait_ready()
files = sorted(folder.glob('*.jpg'))
print('available through tick',files[-1].stem,'latest image',files[-1])

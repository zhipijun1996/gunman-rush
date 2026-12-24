"""Advance a paused live build by a batch of ordinary touch inputs."""
from pathlib import Path
import os, sys, json, time
folder = Path(__file__).resolve().parents[2] / "build/a07" / os.environ.get("A07_SESSION", "D-review-live")
msg = sys.argv[1] if len(sys.argv)>1 else ""
ready = folder / 'ready'
def wait():
    for _ in range(2400):
        if ready.exists():
            return
        time.sleep(.05)
    sys.exit('No live session')
wait()
if msg:
    request = json.loads(msg)
    assert isinstance(request,list)
    pending = folder / 'request'
    pending.write_text(json.dumps(request))
    ready.unlink()
    pending.replace(folder / 'next')
    if not request:
        sys.exit()
    wait()
print(folder / ready.read_text().strip())

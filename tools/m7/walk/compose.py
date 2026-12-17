"""Only compile a room's own callbacks for probes. Never guess a missing revision."""
import hashlib
import json
import os
from pathlib import Path
import runpy
import sys

HERE = Path(__file__).resolve().parent
ROOMS = HERE.parent / 'rooms'
SOURCE = HERE.parents[2] / 'production'
FULL = ('P08', 'P12', 'P11', 'P10')
ROUTE = os.environ['M7_ROUTE']
BASE = os.environ.get('M7_BASE', '0') == '1'
LAB = Path(sys.argv[1])
OUT = Path(os.environ['M7_OUT'])


def select():
    if ROUTE in ('main', 'back', 'reverse'):
        return FULL
    if ROUTE in ('climb', 'no_wall', 'P06', 'P07'):
        return ()
    if ROUTE == 'locked':
        return ('P12',)
    if ROUTE[:3] in FULL:
        return (ROUTE[:3],)
    raise SystemExit(f'Unknown route {ROUTE}')


def verify():
    if BASE:
        if (LAB / '.m7-staged').exists():
            raise SystemExit('Use M7_BASE=1 with an unmodified production project only')
        for room in FULL:
            rel = f'rooms/world/{room}.json'
            if (LAB / rel).read_bytes() != (SOURCE / rel).read_bytes():
                raise SystemExit(f'Mixed base and lab: {room}')
    elif ROUTE in ('main', 'back', 'reverse'):
        if not (LAB / '.m7-staged').exists():
            raise SystemExit('Full runs require a staged four-room lab. Use M7_BASE=1 for a production baseline.')
        for room in FULL:
            rel = f'rooms/world/{room}.json'
            target = LAB / rel
            if target.is_symlink():
                raise SystemExit(f'{room} was not staged')
            doc = json.loads((SOURCE / rel).read_text())
            runpy.run_path(str(ROOMS / f'{room}.py'))['apply'](doc)
            for key in ('wall', 'pieces', 'backdrop', 'midground', 'illustrated_rest_station'):
                doc.get('scenery', {}).pop(key, None)
            if doc != json.loads(target.read_text()):
                raise SystemExit(f'{room} differs from the authored room. Restage the lab.')
            src = ROOMS / f'{room}_scene.gd'
            dest = LAB / 'm7' / src.name
            if src.exists() != dest.exists() or (src.exists() and src.read_bytes() != dest.read_bytes()):
                raise SystemExit(f'{room} runtime differs. Restage the lab.')


verify()
if (LAB / '.m7-staged').exists(): (OUT / 'version.txt').write_text((LAB / '.m7-staged').read_text())
selected = select()
scripts = [HERE / 'control.gd', HERE / 'boundaries.gd']
scripts += [(HERE if BASE else ROOMS) / f'{room}.gd' for room in selected]
if ROUTE in ("P10_east","reverse"): scripts.append(HERE / "east.gd")
paths = [*scripts, LAB / 'rooms/world/world_game_host.gd', LAB / 'tests/fixtures/pr175/P08.json']
paths.extend(LAB / 'rooms/world' / f'{room}.json' for room in FULL)
paths.extend(sorted((LAB / 'm7').glob('*.gd')))
with (OUT / 'driver.gd').open('w') as driver:
    for path in scripts:
        if not path.exists():
            raise SystemExit(f'Missing route file {path}')
        driver.write(f'# {path.parent.name}/{path.name}\n{path.read_text()}\n')
paths.append(OUT / 'driver.gd')
with (OUT / 'walk.sha256').open('w') as manifest:
    for path in paths:
        manifest.write(f'{hashlib.sha256(path.read_bytes()).hexdigest()}  {path}\n')
print('M7', 'baseline' if BASE else 'lab', ROUTE, LAB, *selected)

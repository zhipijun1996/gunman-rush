"""Tie P11 queue evidence to one Godot stage, both recordings and their input tapes."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / 'build/m7-r1'


def check(ok, message):
    if not ok:
        raise ValueError(message)


def collect(batch, lab):
    version = (lab / '.m7r1-staged').read_text().strip()
    inputs = ['assemble.py', 'control.gd', 'run.sh', 'rooms/P11.py',
              'rooms/P11_scene.gd', 'rooms/P11.gd']
    sources = {name: (Path(__file__).parent / name).read_bytes() for name in inputs}
    for name in ['.m7r1-staged', 'rooms/world/P11.json', 'm7/P11_scene.gd']:
        sources['lab/' + name] = (lab / name).read_bytes()
    check(sources['lab/m7/P11_scene.gd'] == sources['rooms/P11_scene.gd'], 'Reassemble dynamics')
    media = {}
    earned = False
    for kind, end in [('atlas', None), ('P11', 'P10'), ('P11_back', 'P12')]:
        folder = batch / kind
        timing = json.loads((folder / 'timing.json').read_bytes())
        check((folder / 'status').read_text().strip() == '0' and
              timing['stage'] == version and timing['route'] == kind, kind + ' stage mismatch')
        name = 'media/run.mp4' if end else 'P11.png'
        data = (folder / name).read_bytes()
        check(hashlib.sha256(data).hexdigest() == timing['delivery']['sha256'], kind + ' media changed')
        media[kind] = data
        for path in ['timing.json', 'source.sha256', 'delivery.sha256', 'before.sha256']:
            sources[kind + '/' + path] = (folder / path).read_bytes()
        if not end:
            continue
        check((folder / 'driver.gd').read_bytes() ==
              sources['control.gd'] + b'\n' + sources['rooms/P11.gd'] + b'\n',
              kind + ' input source changed')
        for path in ['tape.csv', 'trace.csv']:
            raw = (folder / path).read_bytes()
            check(hashlib.sha256(raw).hexdigest() + '  ' + path in
                  (folder / 'source.sha256').read_text().splitlines(), path + ' changed')
            sources[kind + '/' + path] = raw
        with (folder / 'trace.csv').open() as f:
            rows = list(csv.DictReader(f))
        check(rows[0]['room'] == 'P11' and rows[-1]['room'] == end and
              all(int(r['dt']) == i for i, r in enumerate(rows, 1)), kind + ' bad crossing or trace gap')
        delta = float(rows[-1]['gold']) - float(rows[0]['gold'])
        earned |= rows[-1]['chest'] == 'true' and delta == 5
        print(kind, len(rows), 'ticks to', end, 'gold change', delta)
    check(earned, 'Expected chest receipt and five collected coins on one run')
    return sources, media


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('batch', type=Path)
    parser.add_argument('--revision', type=int, default=0)
    args = parser.parse_args()
    sources, media = collect(args.batch, BASE / 'lab')
    dest = BASE / 'proof'
    dest.mkdir(exist_ok=True)
    suffix = str(args.revision or '')
    files = [dest / f'{name}{suffix}.{ext}' for name, ext in
             [('source', 'zip'), ('P11', 'png'), ('run', 'mp4')]]
    check(not any(p.exists() or p.is_symlink() for p in files), 'Choose a new revision')
    with zipfile.ZipFile(files[0], 'x') as out:
        for name, data in sorted(sources.items()):
            out.writestr(zipfile.ZipInfo(name), data, compress_type=zipfile.ZIP_DEFLATED)
    for path, kind in zip(files[1:], ('atlas', 'P11')):
        with path.open('xb') as out:
            out.write(media[kind])


if __name__ == '__main__':
    main()

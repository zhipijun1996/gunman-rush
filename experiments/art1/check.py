"""Verify the isolated A1 comparison against the accepted P06 simulation."""
import hashlib
import json
from pathlib import Path
import struct
import sys


ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'experiments/art1'
SERIES = [80, 225, 547, 680, 940, 1208, 1440, 1620, 1748, 1840, 1930]
TRACE = '052a6a0bc3b869202382e159c78906b96c4774c9b2afc48554f1e07d5893871e'


def digest(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def require(value, where):
    if not value:
        raise SystemExit(f'Comparison mismatch: {where}')


def verify(path):
    record = ROOT / 'experiments/space2/study/homecoming.json'
    inputs = json.loads(record.read_text())['inputs']
    for name, frozen in inputs.items():
        require(digest(ROOT / name) == frozen, name)
    shots = {'atlas': (4720, 2720), **{f'{t:04}': (1280, 720) for t in SERIES}}
    captures = {}
    for name in 'abcd':
        target = path / name / 'review'
        src = [ART / 'render.gd', ART / 'render.sh', *sorted((ART / name).glob('*.gd'))]
        sources = {str(file.relative_to(ROOT)): digest(file) for file in src}
        require((target / 'source.sha').read_text().splitlines() ==
                [f'{sha}  {file}' for file, sha in sources.items()], name + ' source')
        require(digest(target / 'rescue.csv') == TRACE, name + ' replay')
        for log in ('frames', 'world'):
            content = (target / (log + '.log')).read_text()
            require('ERROR:' not in content, name + ' ' + log)
            ticks = [int(line.split()[1]) for line in content.splitlines() if line.startswith('SHOT ')]
            require(ticks == SERIES if log == 'frames' else ticks[:1] == [3], name + ' timeline')
        images = {}
        for shot, size in shots.items():
            file = target / (shot + '.png')
            with file.open('rb') as stream:
                signature, length, chunk, w, h = struct.unpack('>8sI4sII', stream.read(24))
            require((signature, length, chunk) == (b'\x89PNG\r\n\x1a\n', 13, b'IHDR')
                    and (w, h) == size, file)
            images[shot] = digest(file)
        captures[name] = dict(sources=sources, png=images)
    hashes = [h for case in captures.values() for h in case['png'].values()]
    require(len(hashes) == len(set(hashes)), 'duplicate capture')
    return dict(baseline='0af9bb364', record=digest(record), rescue=TRACE,
                ticks=2176, samples=SERIES, captures=captures)


if __name__ == '__main__':
    base = ROOT / 'build/art1'
    result = verify(base)
    out = base / 'report.json'
    out.write_text(json.dumps(result, indent=2) + '\n')
    print('4 matched replays, 4 overviews and 44 camera views', out)

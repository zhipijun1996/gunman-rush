"""Audit the outputs produced with run.sh. No game assets are modified."""
import hashlib
import json
import re
import struct
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'experiments/art15'
OUT = ROOT / 'build/art15'
TRACE = '052a6a0bc3b869202382e159c78906b96c4774c9b2afc48554f1e07d5893871e'
KEYS = [80, 225, 547, 680, 940, 1208, 1440, 1620, 1748, 1840, 1930]


def check(condition, hint):
    if not condition:
        raise SystemExit(f'Invalid comparison: {hint}')


def sha(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def dimensions(file):
    with file.open('rb') as f:
        magic, length, tag, w, h = struct.unpack('>8sI4sII', f.read(24))
    check((magic, length, tag) == (b'\x89PNG\r\n\x1a\n', 13, b'IHDR'), file)
    return w, h


def sequence(log, expected):
    data = log.read_text()
    check('ERROR:' not in data, log)
    shots = re.findall(r'^SHOT (\d+) (.*)$', data, re.MULTILINE)
    check([int(s[0]) for s in shots] == expected, log)
    return [s[1] for s in shots]


def video(path):
    cmd = ['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-count_frames',
           '-show_entries', 'stream=width,height,nb_read_frames,r_frame_rate,codec_name,duration',
           '-of', 'json', str(path)]
    stream, = json.loads(subprocess.check_output(cmd))['streams']
    expected = {'codec_name':'h264', 'width':1280, 'height':720,
                'r_frame_rate':'30/1', 'nb_read_frames':'1088'}
    check(all(stream.get(k) == v for k, v in expected.items()), stream)
    check(abs(float(stream['duration']) - 2176 / 60) < .001, stream)
    return stream


def audit():
    manifest = json.loads((ROOT / 'experiments/space2/study/homecoming.json').read_text())
    for source, expected in manifest['inputs'].items():
        check(sha(ROOT / source) == expected, source)
    result = {'baseline':'4ee81d930', 'trace':TRACE, 'physics_ticks':2176, 'views':KEYS,
              'concept':{}, 'runtime':{}}
    for key in ['atlas', '0547', '1930']:
        pic = ART / 'goal' / (key + '.png')
        result['concept'][key] = {'resolution':dimensions(pic), 'sha256':sha(pic)}
    traces = {}
    for name in ['v1','v2','v4']:
        review = OUT / name / 'review'
        film = OUT / name / 'film'
        check(sha(review / 'source.sha') == sha(film / 'source.sha'), name + ' source drift')
        check(sha(review / 'ground.png') == sha(film / 'ground.png'), name + ' static layer')
        sources = {}
        for line in (film / 'source.sha').read_text().splitlines():
            fingerprint, source = line.split('  ', 1)
            # The shell launcher also contains post-capture checks and encoding.
            # Preserve its capture-time fingerprint separately from the renderer.
            launcher = source == 'experiments/art15/run.sh'
            original = '4128ee6bb4d42b165ba92a1653e6d14321da59a405d43be92e3b36e7cea7e2ae'
            check(sha(ROOT / source) == fingerprint or (launcher and fingerprint == original), source)
            sources[source] = fingerprint
        check(sha(review / 'rescue.csv') == sha(film / 'rescue.csv') == TRACE, name + ' physics')
        for stage in ['atlas', 'bake']:
            sequence(review / (stage+'.log'), [4])
        for stage, folder, ticks in [('review',review,KEYS), ('film',film,list(range(0,2176,2)))]:
            path = sequence(folder / (stage+'.log'), ticks)
            check(traces.setdefault(stage,path) == path, name + ' camera/actor mismatch')
        check(sorted(p.name for p in (film / 'clip').glob('*.jpg')) ==
              [f'{i:04}.jpg' for i in range(0,2176,2)], name + ' frame sequence')
        photos = {}
        for key in ['atlas', *[f'{k:04}' for k in KEYS]]:
            path = review / (key + '.png')
            check(dimensions(path) == ((4720,2720) if key == 'atlas' else (1280,720)), path)
            photos[key] = sha(path)
            if key != 'atlas' and int(key) % 2 == 0:
                check(sha(film / path.name) == photos[key], f'{name} gallery/movie mismatch at {key}')
        check(len(set(photos.values())) == len(photos), name + ' duplicated views')
        movie = film / 'rescue.mp4'
        result['runtime'][name] = dict(sources=sources, photos=photos, video=video(movie),
                                       sha256=sha(movie))
    return result


if __name__ == '__main__':
    report = audit()
    (OUT / 'results.json').write_text(json.dumps(report, indent=2) + '\n')
    print('PASS: 3 matching trajectories, 36 rendered images, 3 concept images and 3264 decoded frames.')

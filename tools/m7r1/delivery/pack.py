#!/usr/bin/env python3
"""Package one verified film batch. Output must be a new directory."""
import argparse
import hashlib
import json
import re
import shlex
import subprocess
import sys
from pathlib import Path
from string import Template
from tempfile import TemporaryDirectory

SOURCE = Path(__file__).resolve().parent
LIMIT = 23 * 1024 ** 2


def check(condition, error):
    if not condition:
        raise ValueError(error)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def verify_video(path, timing):
    probe = subprocess.check_output([
        'ffprobe', '-v', 'error', '-show_streams', '-of', 'json', path])
    stream, = json.loads(probe)['streams']
    check((stream['codec_name'], stream['pix_fmt'], stream['avg_frame_rate']) ==
          ('h264', 'yuv420p', '30/1'), f'Unexpected video format in {path}')
    check(timing['fps'] == 30 and timing['audio'] is False, 'Expected silent 30 fps')
    frames = int(stream['nb_frames'])
    check(frames > 0 and frames == timing['frames'] and
          abs(frames / 30 - timing['duration']) < 0.02 and
          abs(frames / 30 - float(stream['duration'])) < 0.02, 'Duration mismatch')
    data = path.read_bytes()
    check(0 < data.find(b'moov') < data.find(b'mdat'), 'Expected MP4 faststart')
    return stream['width'], stream['height'], frames


def clock(seconds):
    minutes, seconds = divmod(seconds, 60)
    return f'{minutes:02}:{seconds:02}'


def package(batch, out):
    site = out / 'dist' / 'r1'
    site.mkdir(parents=True)
    audit = {}
    fields = {}
    for name, key in [('atlas', 'map'), ('P11', 'forward'), ('P11_back', 'back')]:
        folder = (batch / name).resolve(strict=True)
        check((folder / 'status').read_text().strip() == '0', f'Unfinished capture {name}')
        log = folder / 'timing.json'
        timing = json.loads(log.read_text())
        stage = timing['stage']
        check(re.fullmatch('[0-9a-f]{64}', stage) and
              fields.setdefault('stage', stage) == stage, f'Check stage for {name}')
        check(timing['route'] == name and (folder / 'version').read_text().strip() == stage,
              f'Check route and version for {name}')
        item = timing['delivery']
        checksums = (folder / 'delivery.sha256').read_text().splitlines()
        for path, expected in [('timing.json', digest(log)), (item['path'], item['sha256'])]:
            check(f'{expected}  {path}' in checksums, f'Bad capture checksum for {name} {path}')
        original = (folder / item['path']).resolve(strict=True)
        check(original.is_relative_to(folder) and original.stat().st_size ==
              item['bytes'] < LIMIT, f'Invalid input or file too large for {name}')
        extension = '.png' if key == 'map' else '.mp4'
        sha = item['sha256']
        check(original.suffix == extension and digest(original) == sha,
              f'Check media and digest for {name}')
        target = site / f'P11-{key}-{sha[:12]}{extension}'
        target.write_bytes(original.read_bytes())
        check(digest(target) == sha, f'Copy mismatch for {name}')
        audit[name] = dict(timing=str(log), timing_sha256=digest(log), source=str(original),
                           delivered=target.name, sha256=sha)
        fields[key] = target.name
        fields[key + '_sha'] = sha[:12]
        if key == 'map':
            from PIL import Image
            with Image.open(target) as atlas:
                check(atlas.format == 'PNG', 'Expected PNG')
                fields['width'], fields['height'] = atlas.size
                atlas.verify()
            continue
        width, height, frames = verify_video(target, timing)
        fields[key + '_size'] = f'width="{width}" height="{height}"'
        fields[key + '_length'] = clock((frames + 15) // 30)
        fields[key + '_last'] = f'{clock((frames - 1) // 30)}:{(frames - 1) % 30:02}'
        poster = site / f'{key}.jpg'
        subprocess.run(['ffmpeg', '-v', 'error', '-threads', '1', '-i', target, '-frames:v',
                        '1', '-vf', 'scale=min(960\\,iw):-2', '-q:v', '3', '-threads', '1',
                        poster], check=True)
        fields[key + '_poster'] = f'{key}-{digest(poster)[:12]}.jpg'
        poster.rename(site / fields[key + '_poster'])
    fields['short'] = fields['stage'][:12]
    template = SOURCE / 'index.html.in'
    for name in ['screen.css', 'viewer.js']:
        asset = SOURCE / name
        dest = site / f'{asset.stem}-{digest(asset)[:12]}{asset.suffix}'
        dest.write_bytes(asset.read_bytes())
        fields[asset.stem] = dest.name
    (site / 'index.html').write_text(Template(template.read_text()).substitute(fields))
    files = {file.name: dict(bytes=file.stat().st_size, sha256=digest(file))
             for file in sorted(site.iterdir())}
    check(all(0 < f['bytes'] < LIMIT for f in files.values()), 'Check deployed file sizes')
    manifest = dict(stage=fields['stage'], capture=audit, files=files, url='/r1/',
                    command=shlex.join(sys.orig_argv), cwd=str(Path.cwd()),
                    builder={name: digest(SOURCE / name)
                             for name in ['index.html.in', 'screen.css', 'viewer.js', 'pack.py', 'verify.cjs']})
    (out / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('batch', type=Path)
    parser.add_argument('out', type=Path)
    args = parser.parse_args()
    check(not args.out.exists(), 'Choose a fresh output directory')
    args.out.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=args.out.parent) as temp:
        result = Path(temp) / 'package'
        package(args.batch, result)
        result.rename(args.out)
    print(args.out / 'manifest.json')

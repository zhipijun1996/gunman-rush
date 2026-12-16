"""Verify and export 60 Hz Godot captures without motion interpolation."""
from pathlib import Path
import argparse
import hashlib
import json
import subprocess

BASE = Path(__file__).resolve().parents[2] / 'build/arena7'


def checked(folder):
    if 'ERROR:' in (folder / 'run.log').read_text():
        raise ValueError('Engine error')
    rows = [json.loads(s) for s in (folder / 'trace.ndjson').read_text().splitlines()]
    if not rows or len(rows) != int((folder / 'finished').read_text()) or any(
            r['t'] != i for i, r in enumerate(rows)):
        raise ValueError('Incomplete trace')
    # Godot allocates different instance IDs per process. Keep projectile identity
    # across hits within each stream, the target, amount and frame of every hit.
    instances = {}
    for row in rows:
        for event in row['damage']:
            prefix, sep, suffix = event[0].partition(':')
            if prefix == 'player_projectile' and sep and suffix.isdecimal():
                event[0] = prefix + ':' + str(instances.setdefault(suffix, len(instances)))
    return rows


def export(name, *, compare):
    folder = BASE / (name + '-film')
    rows = checked(folder)
    images = sorted((folder / 'clip').glob('*.jpg'), key=lambda x: int(x.stem))
    if [int(p.stem) for p in images] != list(range(0, len(rows), 2)):
        raise ValueError('Missing, duplicated or out-of-order frame')
    if compare:
        sim = BASE / (name + '-sim')
        if (sim / 'room.json').read_bytes() != (folder / 'room.json').read_bytes():
            raise ValueError('Room definition changed')
        reference = checked(sim)
        if reference != rows:
            for i, (a, b) in enumerate(zip(reference, rows)):
                if a != b:
                    raise ValueError((i, [key for key in a if a[key] != b.get(key)]))
            raise ValueError('Duration mismatch')
    target = folder / 'run.mp4'
    ff = ['ffmpeg', '-v', 'error', '-y', '-threads', '2', '-f', 'image2pipe',
          '-framerate', '30', '-vcodec', 'mjpeg', '-i', '-',
          '-vf', 'scale=in_range=full:out_range=tv:out_color_matrix=bt709',
          '-an', '-c:v', 'libx264', '-threads', '3', '-preset', 'veryfast',
          '-crf', '17', '-g', '30', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709',
          '-movflags', '+faststart', str(target)]
    with subprocess.Popen(ff, stdin=subprocess.PIPE) as proc:
        for p in images:
            proc.stdin.write(p.read_bytes())
        proc.stdin.close()
        if proc.wait():
            raise RuntimeError('Encoding failed')
    stream, = json.loads(subprocess.check_output([
        'ffprobe', '-v', 'error', '-count_frames', '-show_streams',
        '-of', 'json', str(target)]))['streams']
    if (stream['codec_name'], stream['width'], stream['height'], stream['r_frame_rate'],
            int(stream['nb_read_frames'])) != ('h264', 1280, 720, '30/1', len(images)):
        raise ValueError('Unexpected stream')
    print(name, len(rows), 'physics steps', len(images), 'frames', len(images) / 30, 'seconds',
          hashlib.sha256(target.read_bytes()).hexdigest())


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('name')
    cli.add_argument('--compare', action='store_true', help='Check against the sim of the same name')
    args = cli.parse_args()
    if not args.name.replace('_', '').replace('-', '').isalnum():
        cli.error('Invalid run name')
    export(args.name, compare=args.compare)

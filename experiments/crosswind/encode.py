"""Encode fresh Godot captures in physics order and decode each movie to verify."""
import csv
import json
from pathlib import Path
import subprocess
import sys

OUT = Path(__file__).resolve().parents[2] / 'build/crosswind'


def encode(key):
    folder = OUT / (key + '-film')
    samples = [json.loads(line) for line in (folder/'frames.ndjson').read_text().splitlines()]
    with (folder/'trace.csv').open() as handle:
        route = list(csv.DictReader(handle))
    if [row['tick'] for row in samples] != list(range(0, len(route), 2)):
        raise ValueError('Incomplete frame log')
    if not all(row['actor']['formal'] and not row['actor']['marker_visible'] for row in samples):
        raise ValueError('Unexpected avatar')
    target = folder / 'take.mp4'
    command = ['ffmpeg', '-v', 'error', '-y', '-threads', '1', '-f', 'image2pipe',
               '-framerate', '30', '-vcodec', 'mjpeg', '-i', '-',
               '-vf', 'scale=in_range=full:out_range=tv:out_color_matrix=bt709',
               '-an', '-c:v', 'libx264', '-threads', '3', '-preset', 'veryfast',
               '-g', '45', '-crf', '18', '-maxrate', '5500k', '-bufsize', '7500k',
               '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-movflags', '+faststart', str(target)]
    with subprocess.Popen(command, stdin=subprocess.PIPE) as process:
        for row in samples:
            jpg = folder / 'clip' / ("%04d.jpg" % row["tick"])
            process.stdin.write(jpg.read_bytes())
        process.stdin.close()
        if process.wait():
            raise RuntimeError('Encoding failed')
    stream, = json.loads(subprocess.check_output([
        'ffprobe','-v','error','-count_frames','-show_streams','-of','json',str(target)
    ]))['streams']
    assert (stream['width'], stream['height'], stream['r_frame_rate'],
            stream['pix_fmt'], int(stream['nb_read_frames'])) == (1280,720,'30/1','yuv420p',len(samples))
    print(key, len(samples), 'frames', stream['duration'], 'seconds, exit', route[-1]['exit'])


if __name__ == '__main__':
    for name in sys.argv[1:]:
        encode(name)

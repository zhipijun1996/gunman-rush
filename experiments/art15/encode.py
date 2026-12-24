"""Encode the engine frames in tick order, optionally as capture proceeds."""
import argparse
from pathlib import Path
import subprocess
import time

OUT = Path(__file__).resolve().parents[2] / 'build/art15'
IDS = ['v1', 'v2', 'v4']


def encode(name, follow=False):
    folder = OUT / name / 'film'
    path = folder / 'clip'
    target = folder / 'rescue.mp4'
    tmp = folder / 'encoding.mp4'
    command = ['ffmpeg', '-loglevel', 'error', '-y', '-threads', '1',
               '-f', 'image2pipe', '-framerate', '30', '-vcodec', 'mjpeg', '-i', '-',
               '-vf', 'scale=in_range=full:out_range=tv:out_color_matrix=bt709',
               '-an', '-c:v', 'libx264', '-threads', '2', '-preset', 'veryfast',
               '-g', '60', '-crf', '19', '-maxrate', '4400k', '-bufsize', '6400k',
               '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-movflags', '+faststart', str(tmp)]
    with subprocess.Popen(command, stdin=subprocess.PIPE) as process:
        for tick in range(0, 2176, 2):
            frame = path / f'{tick:04}.jpg'
            deadline = time.monotonic() + 240
            while True:
                data = frame.read_bytes() if frame.is_file() else b''
                if data.startswith(b'\xff\xd8') and data.endswith(b'\xff\xd9'):
                    break
                if not follow or time.monotonic() >= deadline:
                    raise ValueError(f'Incomplete frame: {frame}')
                time.sleep(.25)
            process.stdin.write(data)
        process.stdin.close()
        if process.wait() != 0:
            raise RuntimeError('Encoding failed')
    tmp.replace(target)
    print('Encoded', target, target.stat().st_size, flush=True)


def sync():
    command = ['ffmpeg', '-loglevel', 'error', '-y', '-filter_complex_threads', '2']
    graph = []
    for i, name in enumerate(IDS):
        command.extend(['-threads', '1', '-i', str(OUT / name / 'film/rescue.mp4')])
        graph.append(f'[{i}:v]scale=640:360:flags=area,drawtext=font=DejaVu Sans:'
                     f'text={name.upper()}:fontsize=17:x=13:y=12:fontcolor=white:'
                     f'box=1:boxcolor=black@0.60:boxborderw=6[v{i}]')
    graph.append('[v0][v1][v2]vstack=inputs=3[v]')
    subprocess.run(command + ['-filter_complex', ';'.join(graph), '-map', '[v]',
                   '-an', '-c:v', 'libx264', '-threads', '3', '-preset', 'veryfast',
                   '-g', '60', '-crf', '19', '-maxrate', '4600k', '-bufsize', '6800k',
                   '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(OUT / 'sync.mp4')], check=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('name', choices=IDS + ['sync'])
    parser.add_argument('--follow', action='store_true', help='Only for a fresh output directory')
    args = parser.parse_args()
    if args.name == 'sync':
        sync()
    else:
        encode(args.name, args.follow)

"""Record a fresh unified-host replay or panorama from the repository root."""
import argparse
import hashlib
import io
import json
import math
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess as sp
import sys
import time
import traceback

HERE = Path(__file__).resolve().parent


def sha(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def log(label, value):
    with logfile.open('a') as f:
        print(label, json.dumps(value, ensure_ascii=False), file=f)


def command(argv):
    log('command', shlex.join(map(str, argv)))
    return argv


def run(argv):
    result = sp.run(command(argv), capture_output=True, timeout=420)
    if result.stderr:
        log('stderr', result.stderr.decode(errors='replace'))
    log('exit', result.returncode)
    result.check_returncode()
    return result.stdout.decode()


def verify():
    for path, expected in sources.items():
        if sha(path) != expected:
            raise ValueError(f'Changed source {path}')
    if args.source:
        for line in args.source.read_text().splitlines():
            expected, path = line.split('  ', 1)
            if sha(Path(path)) != expected:
                raise ValueError(f'Changed frozen file {path}')
    log('verified', {str(p): h for p, h in sources.items()})


def stream(engine, packet, movie, n, picks):
    # P08 MJPEG -> H.264 settings, one packet on disk, sparse samples in RAM.
    encode = ['ffmpeg', '-v', 'error', '-xerror', '-n', '-f', 'image2pipe',
              '-framerate', '30', '-vcodec', 'mjpeg', '-threads', '2', '-i', 'pipe:0',
              '-an', '-filter_threads', '1', '-vf', 'scale=in_range=full:out_range=tv,format=yuv420p',
              '-color_range', 'tv', '-c:v', 'libx264', '-threads', '2', '-preset', 'veryfast',
              '-crf', '17', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', movie]
    digest = hashlib.sha256()
    originals = {}
    with logfile.open('ab', buffering=0) as err:
        ff = sp.Popen(command(encode), stdin=sp.PIPE, stderr=err)
        game = sp.Popen(command(engine), stdout=err, stderr=err)
        try:
            for i in range(n):
                deadline = time.monotonic()+420
                while not packet.exists():
                    if game.poll() is not None and not packet.exists():
                        raise ValueError(f'Missing frame {i}')
                    if time.monotonic() > deadline:
                        raise TimeoutError(i)
                    time.sleep(.005)
                buf = packet.read_bytes()
                packet.unlink()
                tick = int.from_bytes(buf[:4], 'little')
                jpg = buf[4:]
                assert tick == i*2 and jpg.startswith(b'\xff\xd8') and jpg.endswith(b'\xff\xd9'), i
                digest.update(jpg)
                ff.stdin.write(jpg)
                if i in picks:
                    originals[i] = jpg
            ff.stdin.close()
            game.wait(timeout=60)
            ff.wait(timeout=90)
            assert not game.returncode and not ff.returncode and not packet.exists()
            log('original JPEG count and concatenated SHA256', [n, digest.hexdigest()])
        finally:
            for proc, label in [(game, 'godot'), (ff, 'ffmpeg')]:
                if proc.poll() is None:
                    proc.kill()
                    proc.wait()
                log(label+' exit', proc.returncode)
    return originals


def inspect(movie, n, originals):
    from PIL import Image, ImageChops, ImageStat
    probe = json.loads(run(['ffprobe', '-v', 'error', '-show_entries',
        'stream=codec_type,codec_name,width,height,pix_fmt,avg_frame_rate,duration,nb_frames,start_time:frame=best_effort_timestamp_time',
        '-of', 'json', movie]))
    s, = probe['streams']
    log('stream', s)
    assert (s['codec_type'], s['codec_name'], s['width'], s['height'], s['pix_fmt'], s['avg_frame_rate']) == (
        'video', 'h264', 1280, 720, 'yuv420p', '30/1')
    assert len(probe['frames']) == int(s['nb_frames']) == n and float(s['start_time']) == 0
    assert abs(float(s['duration']) - n/30) < 1e-5
    for i, frame in enumerate(probe['frames']):
        assert abs(float(frame['best_effort_timestamp_time']) - i/30) < 1e-5, i
    log('confirmed all PTS from 0 at 30 fps', n)
    select = '+'.join(f'eq(n\\,{i})' for i in originals)
    argv = ['ffmpeg', '-v', 'error', '-xerror', '-threads', '2', '-i', movie, '-filter_threads', '1',
            '-vf', 'select='+select, '-fps_mode', 'passthrough', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-']
    sheet = Image.new('RGB', (448*4, 252*((len(originals)+3)//4)))
    with logfile.open('ab', buffering=0) as err, sp.Popen(command(argv), stdout=sp.PIPE, stderr=err) as ff:
        for j, (i, jpg) in enumerate(originals.items()):
            frame = Image.frombytes('RGB', (1280, 720), ff.stdout.read(1280*720*3))
            with Image.open(io.BytesIO(jpg)) as image:
                assert image.size == (1280, 720)
                mae = ImageStat.Stat(ImageChops.difference(image.convert('RGB'), frame)).mean
                log('tick, frame, seconds, max RGB channel MAE, original SHA256',
                    [i*2, i, round(i/30, 6), round(max(mae), 4), hashlib.sha256(jpg).hexdigest()])
                assert max(mae) < 10, (i, mae)
                sheet.paste(image.resize((448, 252)), (448*(j%4), 252*(j//4)))
        assert not ff.stdout.read(1)
        log('decode exit', ff.wait())
        assert ff.returncode == 0
    sheet.save(out/'samples.jpg', quality=93)


def capture():
    driver = ['--headless'] if args.headless else ['--display-driver', 'x11', '--rendering-driver', 'opengl3']
    engine = ['godot', *driver, '--audio-driver', 'Dummy', '--disable-vsync', '--fixed-fps', '60',
              '--path', 'production', '--script', HERE/'play.gd', '--', args.room, args.edge]
    if panorama:
        from PIL import Image
        path = out/'pan.png'
        log('engine', run(engine+[path]))
        x, y, w, h = json.loads(room_file.read_bytes())['bounds']
        with Image.open(path) as image:
            assert image.size == (math.ceil(x+w)-math.floor(x), math.ceil(y+h)-math.floor(y))
            image.load()
        return [path]

    commands = json.loads(keys.read_bytes())
    for row in commands:
        if (len(row) not in (2, 4) or type(row[0]) is not int or row[0] < 1
                or not re.fullmatch('[RLJDEFSU]*', row[1]) or not all(math.isfinite(v) for v in row[2:])):
            raise ValueError(row)
    count = sum(row[0] for row in commands)
    trace, packet, movie = out/'trace.json', out/'packet', out/'run.part.mp4'
    engine += [keys, trace, '' if args.headless else packet]
    if args.headless:
        log('engine', run(engine))
    else:
        n = (count+1)//2
        picks = {j*(n-1)//11 for j in range(12)}
        for t in args.samples:
            assert 0 <= t < count
            picks.add(t//2)
        originals = stream(engine, packet, movie, n, picks)

    rows = json.loads(trace.read_bytes())
    assert len(rows) == count and rows[0]['room'] == args.room
    assert not args.edge or rows[0]['entry'] == args.edge
    expected = json.loads(args.compare.read_bytes()) if args.compare else None
    if expected is not None:
        assert len(expected) == count
    fields = 'room entry hp coins gear receipts flags crossing floor events W D segment error notice paused'.split()
    for i, row in enumerate(rows):
        assert row['t'] == i and row['view'] == 'formal'
        if expected is not None and expected[i] != row:
            raise ValueError(('trace mismatch', i, expected[i], row))
        changes = {k: row.get(k) for k in fields if not i or row.get(k) != rows[i-1].get(k)}
        if changes or i == count-1:
            log('tick, seconds, x, y, changes', [i, round(i/60, 6), row['x'], row['y'], changes])
        if i == count-1 or rows[i+1]['segment'] != row['segment']:
            print(i, row['room'], round(row['x'], 1), round(row['y'], 1), row['coins'], row['receipts'])
    if args.headless:
        return [trace]
    verify()
    inspect(movie, n, originals)
    return [trace, movie.rename(out/'run.mp4'), out/'samples.jpg']


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('out', type=Path)
    parser.add_argument('route', help='keys file path or panorama')
    parser.add_argument('--room', required=True)
    parser.add_argument('--edge', default='', help='door ID, defaults to the host entry')
    parser.add_argument('--headless', action='store_true')
    parser.add_argument('--source', type=Path, help='sha256sum manifest relative to repository root')
    parser.add_argument('--compare', type=Path, help='compare every tick to an existing trace')
    parser.add_argument('--samples', type=int, nargs='+', default=[], help='extra sample ticks')
    args = parser.parse_args()
    panorama = args.route == 'panorama'
    if not __debug__ or not re.fullmatch(r'P\d\d', args.room):
        parser.error('use Python without -O and room Pxx')
    if panorama and (args.headless or args.compare or args.samples):
        parser.error('panorama requires X11 and no trace or samples')
    out = args.out.resolve()
    out.mkdir(parents=True)
    logfile = out/'capture.log'
    os.environ.update(HOME=str(out/'home'), XDG_DATA_HOME=str(out/'home/data'), XDG_CONFIG_HOME=str(out/'home/config'))
    stage = Path('production/game/room_play')
    room_file = Path('production/rooms/play')/(args.room+'.json')
    if not room_file.exists():
        room_file = Path('production/rooms/world')/(args.room+'.json')
    keys = None if panorama else Path(args.route).resolve()
    sources = {p: sha(p) for p in [Path(__file__), HERE/'play.gd', stage/'stage/host.gd', stage/'stage/record.gd',
                                   stage/'replay.gd', room_file, args.source, args.compare, keys] if p}
    log('driver', shlex.join([sys.executable, *sys.argv]))
    log('environment', {k: os.getenv(k) for k in ('HOME', 'DISPLAY', 'LIBGL_ALWAYS_SOFTWARE', 'LP_NUM_THREADS')})
    log('mode', 'Fresh profile, no audio, seed 86. '+('Full room, HUD hidden.' if panorama else
        'Scripted input, live follow camera, 60 Hz. '+('Trace only.' if args.headless else
        'Every second tick, untrimmed. Streamed JPEG originals, sample sheet retained.')))
    try:
        verify()
        log('git', run(['git', 'rev-parse', 'HEAD']).strip())
        version = run(['godot', '--version']).strip()
        log('godot', version)
        assert version.startswith('4.7.2.')
        if not args.headless and not panorama:
            log('ffmpeg', run(['ffmpeg', '-version']).splitlines()[0])
        outputs = capture()
        if 'SCRIPT ERROR:' in logfile.read_text(errors='replace'):
            raise RuntimeError('Godot script error')
        verify()
        for path in (out/'home/data/godot/app_userdata').glob('*/shader_cache'):
            shutil.rmtree(path)
        log('COMPLETE', [p.name for p in outputs])
        with (out/'capture.sha256').open('x') as sums:
            for p in [*outputs, logfile]:
                print(sha(p), ' '+p.name, file=sums)
    except BaseException:
        log('FAILED', traceback.format_exc())
        raise

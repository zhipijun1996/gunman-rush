"""From repository root, record a real play stage, or replay without rendering."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess as sp
import sys
import time
import traceback
from PIL import Image, ImageChops, ImageStat

here = Path(__file__).resolve().parent


def sha(p):
    with p.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def record(k, v):
    with log.open("a") as f:
        print(k, json.dumps(v, ensure_ascii=False), file=f)


def command(args):
    record("command", shlex.join(map(str, args)))
    return args


def run(args):
    proc = sp.run(command(args), capture_output=True, timeout=420)
    if proc.stderr:
        record("stderr", proc.stderr.decode(errors="replace"))
    record("exit", proc.returncode)
    proc.check_returncode()
    return proc.stdout


def verify():
    for p, h in sources.items():
        if sha(p) != h:
            raise ValueError(f"Changed source {p}")
    if args.source:
        for line in args.source.read_text().splitlines():
            h, p = line.split("  ", 1)
            if sha(Path(p)) != h:
                raise ValueError(f"Changed frozen file {p}")
    record("verified", {str(p): h for p, h in sources.items()})


# Streaming and decoded-pixel checks adapted from the P12 review capture.
def encode(movie):
    return ['ffmpeg','-v','error','-xerror','-n','-f','image2pipe','-framerate','30','-vcodec','mjpeg','-threads','2','-i','pipe:0',
            '-an','-filter_threads','1','-vf','scale=in_range=full:out_range=tv,format=yuv420p','-color_range','tv',
            '-c:v','libx264','-threads','2','-preset','veryfast','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart',movie]
def stream(engine,movie,folder,n,samples):
    with log.open('ab',buffering=0) as err:
        ff=sp.Popen(command(encode(movie)),stdin=sp.PIPE,stderr=err)
        game=sp.Popen(command(engine),stdout=err,stderr=err)
        try:
            h=hashlib.sha256()
            for i in range(n):
                # Next numbered file is created only after the current JPG is closed.
                nxt=folder/f'{i+1:05}.jpg'
                deadline=time.monotonic()+420
                while game.poll() is None and not nxt.exists():
                    if time.monotonic()>deadline: raise TimeoutError(i)
                    time.sleep(.012)
                file=folder/f'{i:05}.jpg'
                data=file.read_bytes()
                assert data.startswith(b'\xff\xd8') and data.endswith(b'\xff\xd9'),i
                h.update(data)
                ff.stdin.write(data)
                if i*2 in samples:
                    with (stills/f'{i*2:04}.jpg').open('xb') as f: f.write(data)
                file.unlink()
            ff.stdin.close()
            game.wait(timeout=60)
            ff.wait(timeout=90)
            if game.returncode or ff.returncode:
                raise RuntimeError((game.returncode, ff.returncode))
            folder.rmdir()
            record('original consecutive JPG count and concatenated SHA256',[n,h.hexdigest()])
        finally:
            for p,label in [(game,'godot'),(ff,'ffmpeg')]:
                if p.poll() is None:
                    p.kill()
                    p.wait()
                record(label+' exit',p.returncode)

def inspect(movie,n,samples):
    probe=json.loads(run(['ffprobe','-v','error','-show_entries',
        'stream=codec_type,codec_name,width,height,pix_fmt,avg_frame_rate,duration,nb_frames,start_time:frame=best_effort_timestamp_time',
        '-of','json',movie]))
    s,=probe['streams']
    record('stream',s)
    assert (s['codec_type'],s['codec_name'],s['width'],s['height'],s['pix_fmt'],s['avg_frame_rate'])==('video','h264',1280,720,'yuv420p','30/1')
    assert len(probe['frames'])==int(s['nb_frames'])==n and float(s['start_time'])==0
    assert abs(float(s['duration'])-n/30)<1e-5
    for i,f in enumerate(probe['frames']):
        assert abs(float(f['best_effort_timestamp_time'])-i/30)<1e-5,i
    record('confirmed all PTS from 0 at 30 fps',n)
    sheet=Image.new('RGB',(448*4,252*((len(samples)+3)//4)))
    select='+'.join(f'eq(n\\,{t//2})' for t in samples)
    args=['ffmpeg','-v','error','-xerror','-threads','2','-i',movie,'-filter_threads','1','-vf','select='+select,
          '-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','-']
    with log.open('ab',buffering=0) as err, sp.Popen(command(args),stdout=sp.PIPE,stderr=err) as ff:
        for j,t in enumerate(samples):
            frame=Image.frombytes('RGB',(1280,720),ff.stdout.read(1280*720*3))
            original=stills/f'{t:04}.jpg'
            with Image.open(original) as img:
                assert img.size==(1280,720)
                mae=ImageStat.Stat(ImageChops.difference(img.convert('RGB'),frame)).mean
                record('JPG tick, frame index, seconds, max RGB channel MAE',[t,t//2,round(t/60,6),round(max(mae),4)])
                assert max(mae)<10,(t,mae)
                sheet.paste(img.resize((448,252)),(448*(j%4),252*(j//4)))
        assert not ff.stdout.read(1)
        record('decode exit',ff.wait())
        assert ff.returncode==0
    sheet.save(out/(name+'-sheet.jpg'),quality=93)

def capture():
    godot = ["godot", "--headless"] if args.headless else [
        "godot", "--display-driver", "x11", "--rendering-driver", "opengl3"]
    godot += ["--audio-driver", "Dummy", "--disable-vsync", "--fixed-fps", "60",
              "--path", "production", "--script"]
    if args.route == "panorama":
        path = out / "panorama.png"
        record("panorama", run(godot + [here / "pan.gd", "--", path]).decode())
        with Image.open(path) as image:
            assert image.size == (2850, 1750)
            image.load()
        return [path]

    keys = Path(args.route).resolve()
    commands = json.loads(keys.read_bytes())
    for row in commands:
        if not re.fullmatch(r"[RLJDEFSU]*|@.+", row[1]) or (row[1].startswith("@") and row[0] < 2):
            raise ValueError(row)
    count = sum(row[0] for row in commands)
    trace = out / "trace.json"
    folder = out / "frames"
    engine = godot + [here / "capture.gd", "--", keys, trace, "" if args.headless else folder,
                      args.room, args.edge, args.save or "", args.slot]
    if args.headless:
        record("engine", run(engine).decode())
    elif args.stills:
        stills.mkdir()
        engine[engine.index(folder)] = stills
        picks = sorted(set(map(int, args.samples.split(","))))
        if not 0 <= picks[0] <= picks[-1] < count:
            raise ValueError("still outside replay")
        record("engine", run(engine + [args.samples]).decode())
        for t in picks:
            with Image.open(stills / f"{t:04}.jpg") as image:
                image.load()
                assert image.size == (1280, 720)
            record("still tick, seconds", [t, round(t/60,6)])
    else:
        folder.mkdir()
        stills.mkdir()
        n = (count + 1) // 2
        samples = sorted(set([2 * ((n - 1) * j // 8) for j in range(9)] +
                             [2 * (int(t) // 2) for t in args.samples.split(",") if t]))
        movie = out / "run.part.mp4"
        stream(engine, movie, folder, n, samples)

    rows = json.loads(trace.read_bytes())
    assert len(rows) == count
    assert rows[0]["room"] == args.room and rows[0]["entry"] == args.edge
    expected = json.loads(args.compare.read_bytes()) if args.compare else None
    if expected is not None:
        assert len(expected) == count
    fields = "segment room entry interior flags receipts menu paused error notice hp coins crossing floor events W D rest_phase town_return shutter".split()
    for i, row in enumerate(rows):
        assert row["t"] == i
        if expected is not None and expected[i] != row:
            raise ValueError(("trace mismatch", i, expected[i], row))
        diff = {k: row.get(k) for k in fields if not i or row.get(k) != rows[i-1].get(k)}
        if diff or i == count - 1:
            record("tick, seconds, x, y, changes", [i, round(i / 60, 6), row["x"], row["y"], diff])
        if i == count - 1 or row["segment"] != rows[i+1]["segment"]:
            print(i, round(row["x"], 1), round(row["y"], 1), row["room"], row["interior"], row.get("menu", ""))
    if args.headless:
        return [trace]
    if args.stills:
        return [trace, *sorted(stills.glob("*.jpg"))]
    verify()
    inspect(movie, n, samples)
    video = movie.rename(out / "run.mp4")
    return [trace, video, out / "run-sheet.jpg", *sorted(stills.glob("*.jpg"))]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("route", help="KEYS.json or panorama")
    parser.add_argument("--room", default="P08")
    parser.add_argument("--edge", default="d007")
    parser.add_argument("--headless", action="store_true")
    parser.add_argument("--stills", action="store_true", help="only render the exact ticks in --samples")
    parser.add_argument("--save", type=lambda p: Path(p).resolve())
    parser.add_argument("--slot", default="review")
    parser.add_argument("--source", type=Path, help="sha256sum manifest relative to repository root")
    parser.add_argument("--compare", type=Path, help="compare every tick to an existing trace")
    parser.add_argument("--samples", default="", help="extra stills by comma-separated ticks")
    args = parser.parse_args()
    if args.stills and (args.headless or not args.samples or args.route == "panorama"):
        parser.error("--stills requires a route and --samples under X11")
    if not __debug__:
        parser.error("verification requires Python without -O")
    if args.route == "panorama" and (args.headless or args.save or args.compare or (args.room, args.edge) != ("P08", "d007")):
        parser.error("panorama requires fresh P08 d007 and X11")
    if not re.fullmatch(r"[a-zA-Z_][a-zA-Z0-9_]{0,47}", args.slot):
        parser.error("invalid slot")
    out = args.out.resolve()
    out.mkdir(parents=True)
    name = "run"
    stills = out / "stills"
    log = out / "capture.log"
    os.environ.update(HOME=str(out / "home"), XDG_DATA_HOME=str(out / "home/data"),
                      XDG_CONFIG_HOME=str(out / "home/config"))
    paths = [Path(__file__), here / "capture.gd", here / "pan.gd",
             Path("production/game/room_play/stage/host.gd"), args.source, args.save, args.compare]
    if args.route != "panorama":
        paths.append(Path(args.route))
    sources = {p: sha(p) for p in paths if p}
    record("driver", shlex.join([sys.executable, *sys.argv]))
    record("environment", {k: os.getenv(k) for k in ("HOME", "DISPLAY", "LIBGL_ALWAYS_SOFTWARE", "LP_NUM_THREADS")})
    record("mode", "No audio. Seed 86. " + ("Full room, HUD hidden." if args.route == "panorama" else
           "Scripted play, live follow camera, 60 Hz. " + ("Trace only." if args.headless else "Selected stills only." if args.stills else
           "Every second tick, untrimmed, no retries. Streamed JPEG originals, selected ticks retained.")))
    try:
        verify()
        version = run(["godot", "--version"]).decode().strip()
        record("godot", version)
        assert version.startswith("4.7.2.")
        if not args.headless:
            record("ffmpeg", run(["ffmpeg", "-version"]).decode().splitlines()[0])
        outputs = capture()
        if "SCRIPT ERROR:" in log.read_text(errors="replace"):
            raise RuntimeError("Godot reported a script error")
        verify()
        for path in (out / "home/data/godot/app_userdata").glob("*/shader_cache"):
            shutil.rmtree(path)
        record("COMPLETE", [str(p.relative_to(out)) for p in outputs])
        with (out / "capture.sha256").open("x") as sums:
            for p in [*outputs, log]:
                print(sha(p), " " + str(p.relative_to(out)), file=sums)
    except BaseException:
        record("FAILED", traceback.format_exc())
        raise

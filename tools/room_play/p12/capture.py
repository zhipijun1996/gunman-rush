"""Capture one frozen P12 route, from the repository root with X11 available.

python3 tools/room_play/p12/capture.py build/p12-job/v1 first
Run independently for first, descend, fault, west, return and panorama.
Use --encode to repeat postprocessing after a failure with intact JPEGs.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile

from PIL import Image, ImageChops, ImageStat

from check import check

ROUTES = {
    "first": ("bottom", []), "descend": ("right", ["W", "D"]),
    "fault": ("right", ["W", "D"]), "west": ("bottom", []), "return": ("left", [])
}
SAMPLES = {
    "first": [0, 244, 364],
    "descend": [0, 150, 192, 234, 286, 306, 344, 380, 406, 436, 554, 580, 706, 826, 1010],
    "fault": [0, 100, 150, 192, 234, 260, 268, 272, 274, 278, 286],
}
HERE = Path(__file__).resolve().parent
GODOT = "godot --display-driver x11 --rendering-driver opengl3 --audio-driver Dummy --disable-vsync --fixed-fps 60 --path production --script".split()


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def record(label, data):
    with log.open("a") as f:
        print(label, json.dumps(data, ensure_ascii=False), file=f)


def verify():
    assert digest(frozen) == version
    for line in frozen.read_text().splitlines():
        value, path = line.split("  ", 1)
        assert digest(Path(path)) == value, path
    record("source.sha256 verified", version)


def run(args, binary=False):
    record("command", shlex.join(map(str, args)))
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if not binary:
        record("stdout", result.stdout.decode())
    if result.stderr:
        record("stderr", result.stderr.decode())
    record("exit", result.returncode)
    result.check_returncode()
    return result.stdout


def timecodes(rows):
    # Tick t uses the same clock throughout the replay, including room changes.
    fields = ("room", "entry", "crossing", "hp", "reward", "exit", "wall", "floor")
    for i, row in enumerate(rows):
        changes = {k: row.get(k) for k in fields if not i or rows[i-1].get(k) != row.get(k)}
        if changes or i == len(rows)-1:
            record("tick, seconds, changes", [i, round(i / 60, 5), changes])


def inspect_movie(movie, n):
    probe = json.loads(run(["ffprobe", "-v", "error", "-show_entries",
        "stream=codec_name,width,height,pix_fmt,avg_frame_rate,duration,nb_frames:"
        "frame=best_effort_timestamp_time", "-of", "json", movie], binary=True))
    stream, = probe["streams"]
    record("stream", stream)
    assert (stream["codec_name"], stream["width"], stream["height"], stream["pix_fmt"],
            stream["avg_frame_rate"]) == ("h264", 1280, 720, "yuv420p", "30/1")
    assert len(probe["frames"]) == int(stream["nb_frames"]) == n
    assert abs(float(stream["duration"]) - n/30) < .00001
    for i, frame in enumerate(probe["frames"]):
        assert abs(float(frame["best_effort_timestamp_time"]) - i/30) < .00001
    record("decoded contiguous frames from 0", n)
    times = SAMPLES.get(name, [2 * (i * (n-1) // 11) for i in range(11)])
    picks = sorted(set([t//2 for t in times] + [0, n-1]))
    select = "+".join(f"eq(n\\,{i})" for i in picks)
    pixels = run(["ffmpeg", "-v", "error", "-threads", "2", "-i", movie,
                  "-vf", "select="+select, "-fps_mode", "passthrough", "-f", "rawvideo",
                  "-pix_fmt", "rgb24", "-"], binary=True)
    size = 1280*720*3
    assert len(pixels) == size * len(picks)
    sheet = Image.new("RGB", (4*448, ((len(picks)+3)//4)*252))
    for j, i in enumerate(picks):
        image = Image.frombytes("RGB", (1280, 720), pixels[j*size:(j+1)*size])
        with Image.open(frames/f"{i:05}.jpg") as original:
            mae = ImageStat.Stat(ImageChops.difference(original.convert("RGB"), image)).mean
            record("frame, seconds, RGB mean absolute error", [i, round(i/30, 5), mae])
            assert max(mae) < 10, (i, mae)
        sheet.paste(image.resize((448,252)), (448*(j%4),252*(j//4)))
    sheet.save(work/f"film12-{movie.name.split('.')[0]}.jpg", quality=93)
    if name == "first":
        anon = work/"anon"
        anon.mkdir(exist_ok=True)
        for j, t in enumerate(times):
            data = (frames/f"{t//2:05}.jpg").read_bytes()
            (anon/f"{j}.jpg").write_bytes(data)
            record("blind copy, source frame, seconds, sha256",
                   [j, t//2, round(t/60, 5), hashlib.sha256(data).hexdigest()])


def capture():
    edge, flags = ROUTES[name]
    keys = HERE/(name+".keys")
    trace = out/(name+".json")
    movie = out/("main.mp4" if name == "descend" else name+".mp4")
    if not options.encode:
        frames.mkdir()
        assert not trace.exists() and not movie.exists()
        run(GODOT+["res://game/room_play/run.gd", "--", "P12", edge, keys, trace,
                   *flags, "capture", f"frames={frames}", "step=2"])
        verify()
    rows = json.loads(trace.read_bytes())
    assert len(rows) == sum(x[0] for x in json.loads(keys.read_bytes()))
    assert rows[0]["room"] == "P12" and rows[0]["view"] == "formal"
    assert rows[0]["W"] == ("W" in flags) and rows[0]["D"] == ("D" in flags)
    check(name, rows)
    timecodes(rows)
    n = (len(rows)+1)//2
    jpgs = sorted(frames.glob("*.jpg"))
    record("expected, recorded", [n,len(jpgs)])
    assert [f.name for f in jpgs] == [f"{i:05}.jpg" for i in range(n)]
    tmp = out/(movie.stem+".part.mp4")
    run(["ffmpeg", "-v", "error", "-y", "-framerate", "30", "-start_number", "0",
         "-i", frames/"%05d.jpg", "-an", "-vf", "scale=in_range=full:out_range=tv,format=yuv420p", "-color_range", "tv", "-c:v", "libx264", "-threads", "3",
         "-preset", "fast", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", tmp])
    inspect_movie(tmp, n)
    verify()
    assert not movie.exists()
    tmp.rename(movie)
    for p in jpgs:
        p.unlink()
    frames.rmdir()
    return [trace, movie]


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("version", type=Path)
parser.add_argument("name", choices=[*ROUTES, "panorama"])
parser.add_argument("--encode", action="store_true")
options = parser.parse_args()
name = options.name
out = options.version.resolve()
work = Path(os.getenv("B", tempfile.gettempdir()))
frames = work/"film"
frozen = out/"source.sha256"
version = digest(frozen)
log = out/(name+".capture.log")
if options.encode:
    assert version in log.read_text() and "COMPLETE" not in log.read_text()
else:
    log.touch(exist_ok=False)
record("capture", "P12 scripted, fresh slot, seed 86, live follow camera, 60 Hz, every second frame, no trim, no retry, no audio. Panorama uses fixed room camera, HUD hidden.")
record("driver", shlex.join(sys.argv))
record("environment", {k:os.getenv(k) for k in ("HOME","DISPLAY","B","LIBGL_ALWAYS_SOFTWARE","LP_NUM_THREADS")})
record("script SHA256", digest(Path(__file__)))
verify()
run(["godot", "--version"])
if name == "panorama":
    png = out/"panorama.png"
    assert not png.exists()
    run(GODOT+[HERE/"pan.gd", "--", png])
    with Image.open(png) as image:
        assert image.size == (2075, 2300)
        image.load()
    verify()
    outputs = [png]
else:
    outputs = capture()
record("COMPLETE", [f.name for f in outputs])
with (out/(name+".capture.sha256")).open("x") as f:
    for path in [*outputs,log]:
        print(digest(path), " "+path.name, file=f)

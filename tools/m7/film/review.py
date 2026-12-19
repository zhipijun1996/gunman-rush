"""Check the complete 30 fps timeline; publish a phone copy and anonymous sampling sheets."""
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys

from PIL import Image, ImageChops, ImageStat

FPS = 30
CAP = 23 * 1024**2
SOURCE = Path("original.mp4")
PHONE = Path("media/run.mp4")


def call(*args):
    with Path("review.log").open("a") as log:
        print(shlex.join(map(str, args)), file=log, flush=True)
        return subprocess.run(args, check=True, stdout=subprocess.PIPE, stderr=log).stdout


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def check(path, count):
    probe = json.loads(call("ffprobe", "-v", "error", "-show_streams", "-show_frames",
                            "-show_entries", "frame=best_effort_timestamp_time", "-of", "json", path))
    stream, = probe["streams"]
    if not (stream["codec_name"] == "h264" and stream["pix_fmt"] == "yuv420p"
            and stream["avg_frame_rate"] == "30/1" and int(stream["nb_frames"]) == count
            and (stream["width"], stream["height"]) == (960, 540)
            and abs(float(stream["duration"]) - count / FPS) <= .00001
            and len(probe["frames"]) == count):
        raise ValueError(f"Unexpected stream in {path}")
    for i, frame in enumerate(probe["frames"]):
        if abs(float(frame["best_effort_timestamp_time"]) - i / FPS) > .00001:
            raise ValueError(f"Bad timestamp in {path} at frame {i}")
    data = path.read_bytes()
    if not 0 < data.find(b"moov") < data.find(b"mdat"):
        raise ValueError("Fast start missing")
    return dict(bytes=len(data), sha256=sha(path), stream=stream)


def transcode(count):
    PHONE.parent.mkdir()
    if SOURCE.stat().st_size <= CAP:
        shutil.copyfile(SOURCE, PHONE)
        return
    bitrate = int(CAP * .94 * 8 * FPS / count)
    args = ["ffmpeg", "-v", "error", "-xerror", "-n", "-i", SOURCE, "-an", "-map_metadata", "-1",
            "-c:v", "libx264", "-threads", "3", "-preset", "fast", "-pix_fmt", "yuv420p",
            "-profile:v", "high", "-level:v", "3.1", "-b:v", str(bitrate), "-passlogfile", "encode"]
    call(*args, "-pass", "1", "-f", "null", "-")
    call(*args, "-pass", "2", "-movflags", "+faststart", PHONE)
    if PHONE.stat().st_size > CAP:
        raise ValueError("Phone video exceeds 23 MiB")


def tiles(path, frames):
    select = "+".join(f"eq(n,{idx})" for idx in frames)
    pixels = call("ffmpeg", "-v", "error", "-xerror", "-i", path,
                  "-vf", f"select='{select}',scale=480:270:flags=lanczos",
                  "-fps_mode", "passthrough", "-pix_fmt", "rgb24", "-f", "rawvideo", "-")
    stride = 480 * 270 * 3
    if len(pixels) != len(frames) * stride:
        raise ValueError(f"Missing frames in {path}")
    return [Image.frombytes("RGB", (480, 270), pixels[i:i+stride]) for i in range(0, len(pixels), stride)]


def main():
    os.chdir(sys.argv[1])
    call("sha256sum", "-c", "source.sha256")
    log = Path("log").read_text()
    first = int(re.search(r"^FILM BEGIN frame=(\d+)", log, re.M)[1])
    count, last = map(int, re.search(r"^FILM END frames=(\d+) last=(\d+)", log, re.M).groups())
    if count < 27 or last + 1 != first + count:
        raise ValueError("Incomplete draw sequence")
    raw = check(SOURCE, count)
    transcode(count)
    result = check(PHONE, count)
    indices = [round(i * (count-1) / 26) for i in range(27)]
    samples = tiles(PHONE, indices)
    compare = tiles(SOURCE, indices) if raw["sha256"] != result["sha256"] else samples
    differences = [max(ImageStat.Stat(ImageChops.difference(x, y)).mean) for x, y in zip(samples, compare)]
    if max(differences) > 15:
        raise ValueError("Excessive change in decoded sample")
    Path("anon").mkdir()
    sheets = {}
    for part in range(3):
        sheet = Image.new("RGB", (1440, 810))
        for i, tile in enumerate(samples[9*part:9*part+9]):
            sheet.paste(tile, (i%3*480, i//3*270))
        dest = Path(f"anon/{part+1:02d}.jpg")
        sheet.save(dest, quality=95, subsampling=0)
        sheets[str(dest)] = dict(frames=indices[9*part:9*part+9], sha256=sha(dest))
    events = []
    for frame, tick, room, detail in re.findall(r"^M7 (\d+) (\d+) (\w+) (.+)$", log, re.M):
        # Input cues run before drawing. The next frame_post_draw may be one frame later.
        index = max(0, min(int(frame)-first, count-1))
        events.append(dict(seconds=round(index/FPS, 4), frame=index, engine_frame=int(frame),
                           tick=int(tick), room=room, detail=detail))
    timing = dict(stage=Path("version").read_text().strip(), replay=Path("replay").read_text().strip(),
                  route=Path.cwd().name, source=raw, delivery=result, audio=False, fps=FPS, physics_hz=60,
                  frames=count, first_engine_frame=first, last_engine_frame=last, duration=count/FPS,
                  input="scripted touch", camera="ordinary follow", slot="tests/fixtures/pr175/P08.json",
                  cuts=[], events=events, sheets=sheets, max_sample_channel_mae=max(differences))
    Path("timing.json").write_text(json.dumps(timing, indent=2, ensure_ascii=False)+"\n")
    with Path("delivery.sha256").open("x") as out:
        for f in [PHONE, *sorted(Path("anon").glob("*.jpg")), Path("timing.json")]:
            print(sha(f), " "+str(f), file=out)


if __name__ == "__main__":
    main()

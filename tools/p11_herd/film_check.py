"""Transcode, decode-check and index complete P11 Movie Maker sessions. No edits to the masters."""
import csv
import json
import os
from pathlib import Path
from check_coin import check_coin
import shlex
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

os.chdir(sys.argv[1])
root = Path.cwd()
media = Path("media")
media.mkdir()
pan = Path("pan/panorama.png")
assert Image.open(pan).size == (3400, 1175)
(media / pan.name).write_bytes(pan.read_bytes())
smoke = Path("smoke").exists()
sources = {"smoke": "film"} if smoke else {"ride": "together", "low": "hollow", "back": "return"}


def run(*args):
    cmd = list(map(str, args))
    print(shlex.join(cmd), flush=True)
    return subprocess.check_output(cmd)


def ff(*args):
    return run("ffmpeg", "-nostdin", "-v", "error", "-xerror", "-n", "-filter_threads", 2, *args)


def check(file, count):
    stream = json.loads(run("ffprobe", "-v", "error", "-show_streams", "-of", "json", file))["streams"]
    video, audio = stream
    assert video["avg_frame_rate"] == "60/1" and int(video["nb_frames"]) == count
    assert (video["width"], video["height"]) == (800, 450)
    assert int(audio["sample_rate"]) == 48000 and int(audio["channels"]) == 2
    assert float(video["start_time"]) == float(audio["start_time"]) == 0
    if file.suffix == ".mp4":
        assert (video["codec_name"], video["pix_fmt"], audio["codec_name"]) == ("h264", "yuv420p", "aac")
        assert abs(float(audio["duration"]) - count / 60) < 1 / 60
        data = file.read_bytes()
        assert 0 < data.index(b"moov") < data.index(b"mdat") and len(data) < 24_000_000
    else:
        assert audio["codec_name"] == "pcm_s16le" and int(audio["nb_frames"]) == 800 * count
    stamps = run("ffprobe", "-v", "error", "-select_streams", "v", "-show_entries",
                 "frame=pts_time", "-of", "json", file)
    times = [float(f["pts_time"]) for f in json.loads(stamps)["frames"]]
    assert len(times) == count and max(abs(i/60 - t) for i, t in enumerate(times)) < .00001
    signal = np.frombuffer(ff("-i", file, "-vn", "-ac", 1, "-f", "s16le", "-"), "<i2").astype(float)
    assert 0 <= len(signal) - count*800 < 1024
    signal = signal[:count*800]
    peak = np.max(np.abs(signal))
    assert peak > 1000
    print(file, "frames", count, "audio peak", peak, "rms", np.mean(signal**2)**.5)
    return signal


def frames(file, indices):
    select = "+".join(f"eq(n\\,{i})" for i in indices)
    pixels = ff("-i", file, "-vf", f"select='{select}'", "-fps_mode", "vfr",
                "-pix_fmt", "rgb24", "-f", "rawvideo", "-")
    return np.frombuffer(pixels, np.uint8).reshape((len(indices), 450, 800, 3))


def compare(file, target, indices, offset=0):
    raw = frames(file, indices)
    encoded = frames(target, [i+offset for i in indices])
    diff = np.mean(np.abs(raw.astype(np.int16) - encoded), axis=(1,2,3))
    print(target, file, "mean absolute channel error", diff.round(2).tolist())
    assert diff.max() < 15
    return encoded


video_args = ["-c:v", "libx264", "-color_range", "tv", "-pix_fmt", "yuv420p", "-preset", "veryfast", "-threads", 3]
audio_args = ["-c:a", "aac", "-b:a", "144k", "-movflags", "+faststart"]
chapters, originals, signals = [], [], []
total = 0
for route, stem in sources.items():
    src = Path(route)
    original = src / "original.avi"
    target = media / f"{stem}.mp4"
    originals.append(original)
    tape = json.loads(Path("source", route + ".json").read_text())
    log = [json.loads(line) for line in (src / "ticks.jsonl").read_text().splitlines()]
    assert len(log) == tape["ticks"] and all(t["tick"] == i for i,t in enumerate(log))
    if check_coin(log, paid=route == "back") != (route in ("ride", "back")):
        raise ValueError(f"{route}: unexpected final balance")
    if not smoke:
        assert log[-1]["exit"] == 3-tape["port"] and log[-1]["hp"] > 0
    draws = list(csv.reader((src / "draw.csv").read_text().splitlines()))[1:]
    n = len(draws)
    assert all(int(a) == i and int(c) == i + int(draws[0][2]) for i,(a,b,c) in enumerate(draws))
    first = next(i for i,row in enumerate(draws) if int(row[1]) == 0)
    assert [int(row[1]) for row in draws[first:first+len(log)]] == list(range(len(log)))
    events = [e for tick in log for e in tick["events"]]
    cues = {e["kind"]: e["tick"] + first for e in events}
    signal = check(original, n)
    signals.append(signal)
    for e in events:
        i = e["tick"] + first
        e.update(frame=i, seconds=i/60, master_peak_100ms=np.max(np.abs(signal[800*i:800*(i+6)])))
    timeline = dict(input=tape, method="Godot Movie Maker 60Hz scripted input", camera="follow",
                    first_tick_frame=first, full_range=[0,n], seconds=n/60, events=events)
    (src / "timeline.json").write_text(json.dumps(timeline, indent=2))
    print(route, cues)
    ff("-i", original, "-vf", "scale=in_range=full:out_range=tv", *video_args, "-crf", 14, "-maxrate", "10M", "-bufsize", "12M", *audio_args, target)
    decoded = check(target, n)
    correlation = np.corrcoef(signal, decoded)[0,1]
    print(route, "PCM/AAC zero lag correlation", correlation)
    assert correlation > .9
    indices = sorted({0, n-1, n//2, *cues.values()})
    pixels = compare(original, target, indices)
    sheet = Image.new("RGB", (960, 198*((len(indices)+2)//3)))
    label = ImageDraw.Draw(sheet)
    for j, k in enumerate(indices):
        x, y = 320*(j%3), 198*(j//3)
        sheet.paste(Image.fromarray(pixels[j]).resize((320,180)), (x,y))
        label.text((x,y+180), f"{k}/60  " + " ".join(a for a,b in cues.items() if b==k))
    sheet.save(src / "keyframes.jpg", quality=92)
    poster = cues.get("mount", cues.get("bird", cues.get("bell", n//2)))
    Image.fromarray(pixels[indices.index(poster)]).save(target.with_suffix(".jpg"), quality=94)
    chapters.append(dict(file=target.name, frames=n, fps=60, start=total/60, duration=n/60))
    total += n

if not smoke:
    # Join the three raw A/V streams without any trimming, overlays or audio substitution.
    film = media / "film.mp4"
    inputs = [arg for file in originals for arg in ("-i", file)]
    join = "".join(f"[{i}:v][{i}:a]" for i in range(3)) + "concat=n=3:v=1:a=1[all][a];[all]scale=in_range=full:out_range=tv[v]"
    bitrate = int(18_000_000 * 8 * 60 / total / 1000) - 144
    args = [*inputs, "-filter_complex_threads", 2, "-filter_complex", join, "-map", "[v]", "-map", "[a]",
            *video_args, "-b:v", f"{bitrate}k", *audio_args, "-passlogfile", root/"tmp/pass"]
    ff(*args, "-pass", 1, "-f", "null", "-")
    ff(*args, "-pass", 2, film)
    joined = check(film, total)
    correlation = np.corrcoef(np.concatenate(signals), joined)[0,1]
    print("joined zero lag correlation", correlation)
    assert correlation > .9  # check() enforces the 24 MB limit on every MP4.
    for f, c in zip(originals, chapters):
        compare(f, film, [0, c["frames"]//2, c["frames"]-1], round(c["start"]*60))
    film.with_suffix(".jpg").write_bytes((media/"together.jpg").read_bytes())

(media/"chapters.json").write_text(json.dumps(chapters, indent=2))
os.chdir(media)
Path("SHA256SUMS").write_bytes(run("sha256sum", *sorted(os.listdir())))

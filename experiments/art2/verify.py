"""Recheck one complete isolated A2 build. Does not certify taste or mobile FPS."""
from collections import Counter
import csv
from hashlib import sha256
import importlib.util
import json
import math
from pathlib import Path
from statistics import median
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "build/art2"
BASE = ROOT / "build/art15/v4/film"
KEYS = [80, 170, 225, 380, 547, 556, 564, 680, 940, 1202, 1208,
        1440, 1620, 1748, 1840, 1930, 2160]
SWITCH = [225, 547, 564, 1620, 1840, 1930]
TRACE = "052a6a0bc3b869202382e159c78906b96c4774c9b2afc48554f1e07d5893871e"


def rows(folder):
    return [json.loads(line) for line in (folder / "frames.ndjson").read_text().splitlines()]


def check_png(file, size=(1280, 720)):
    data = file.read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n" and struct.unpack(">II", data[16:24]) == size, file
    return sha256(data).digest()


def metrics(samples, key, scale=1):
    data = sorted(s[key] / scale for s in samples)
    return [round(v, 2) for v in [median(data), data[math.ceil(len(data) * .95) - 1], max(data)]]


def videos():
    spec = importlib.util.spec_from_file_location("motion15", ROOT / "experiments/art15/motion.py")
    motion = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(motion)
    movies = [BASE / "rescue.mp4", OUT / "film/rescue.mp4", OUT / "sync.mp4"]
    for path, (w, h) in zip(movies, [(1280, 720), (1280, 720), (800, 900)]):
        info = json.loads(subprocess.check_output([
            "ffprobe", "-v", "error", "-of", "json", "-show_streams", str(path)]))
        s, = info["streams"]
        assert (s["width"], s["height"], s["codec_name"], s["pix_fmt"], s["r_frame_rate"],
                s["nb_frames"]) == (w, h, "h264", "yuv420p", "30/1", "1088"), path
    stacked = motion.read_luma(movies[2], 2)
    for i, name in enumerate(["A1.5", "A2"]):
        movie = motion.read_luma(movies[i], 1)[0]
        print(name, motion.describe(movie), "offset_error", motion.compare(movie, stacked[i]))


def verify():
    if not __debug__:
        raise RuntimeError("Enable Python assertions")
    digest = (OUT / "film/source.sha").read_bytes()
    subprocess.run(["sha256sum", "--quiet", "-c", str(OUT / "film/source.sha")], check=True, cwd=ROOT)
    assert sha256((BASE / "rescue.csv").read_bytes()).hexdigest() == TRACE
    clips = sorted(set(range(0, 2176, 2)).union(KEYS))
    plans = {"film": clips, "review": KEYS, "atlas": [4], "bench": list(range(485, 605))}
    plans.update({"switch-" + name: SWITCH for name in ["light", "wind", "depth"]})
    film = {row["tick"]: row for row in rows(OUT / "film")}
    for mode, ticks in plans.items():
        d = OUT / mode
        assert (d / "source.sha").read_bytes() == digest, mode
        assert "ERROR:" not in (d / "run.log").read_text()
        if mode not in ["bench", "atlas"]:
            assert sha256((d / "rescue.csv").read_bytes()).hexdigest() == TRACE, mode
        samples = rows(d)
        assert [s["tick"] for s in samples] == ticks, mode
        for row in samples:
            actor = row["actor"]
            assert actor["formal"] and actor["visible"] and not actor["marker_visible"]
            x, y = row["hero"]
            assert actor["motor"] == [x, y] and math.dist(actor["foot_world"], (x, y+18)) < .001
            t = row["tick"]
            if mode.startswith("switch") or mode == "review":
                assert all(row[k] == film[t][k] for k in ["center", "hero", "phase"]), (mode, t)
                name = f"{t:04}.png"
                same = check_png(d / name) == check_png(OUT / "film" / name)
                assert same == (mode == "review"), (mode, t)
    check_png(OUT / "atlas/atlas.png", (4720, 2720))
    with (OUT / "film/rescue.csv").open() as fp:
        trace = list(csv.DictReader(fp))
    assert len(trace) == 2176 and trace[-1]["exit"] == trace[-1]["saved"] == "1"
    print("trace", TRACE, "source", sha256(digest).hexdigest(), "camera keys", len(KEYS))
    actors = [film[t]["actor"] for t in range(0, 2176, 2)]
    print("states", Counter(a["state"] for a in actors), "recoil", sum(a["recoil"] for a in actors),
          "tints", len({a["tint"] for a in actors}))
    bench = rows(OUT / "bench")[10:]
    print("median, p95, max after warmup")
    for key, scale in [("render_us", 1000), ("draws", 1), ("texture_bytes", 2**20), ("static_bytes", 2**20)]:
        print(key, "ms" if scale == 1000 else "MiB" if scale > 1000 else "", metrics(bench, key, scale))
    videos()


if __name__ == "__main__":
    verify()

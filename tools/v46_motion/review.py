"""Run the production-room touch route. With --film, export the two uninterrupted takes."""
import argparse
import csv
from itertools import groupby
import os
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TAKES = {"road": ["P05", "P06", "P07", "P06"], "roof": ["P10", "P06"]}


def validate(trace):
    with trace.open() as stream:
        rows = list(csv.DictReader(stream))
    if [name for name, _ in groupby(rows, lambda r: r["take"])] != list(TAKES):
        raise ValueError("missing or intercut takes")
    for frame, row in enumerate(rows):
        if int(row["frame"]) != frame or row["cover"] != "false":
            raise ValueError(f"missing or covered frame {frame}")
        # In the 800 x 450 world-unit gate, body origin to sole is 18.
        foot = 243 + float(row["y"]) - float(row["camera_y"])
        if not 54 <= foot <= 402:
            raise ValueError(f"unsafe head or foot margin at {frame}")
    sections = {}
    for name, rooms in TAKES.items():
        take = [r for r in rows if r["take"] == name]
        if [key for key, _ in groupby(take, lambda r: r["room"])] != rooms:
            raise ValueError(f"unexpected room order in {name}")
        sections[name] = (1 + int(take[0]["frame"]), len(take))
        for before, after in zip(take, take[1:]):
            if {before["room"], after["room"]} <= {"P06", "P07"} and (
                before["crossing"] == "true" or after["crossing"] == "true"
            ):
                if abs(float(after["x"]) - float(before["x"])) > 260 / 60 + .01:
                    raise ValueError(f"double step at {after['frame']}")
    return sections


def render(output, film):
    output.mkdir(parents=True, exist_ok=True)
    trace = output / "trace.csv"
    with tempfile.TemporaryDirectory(prefix="v46-motion-") as tmp:
        home = Path(tmp)
        command = ["bash", "tools/godot.sh", "--path", "production", "--fixed-fps", "60"]
        command += ["--audio-driver", "Dummy"] if film else ["--headless"]
        command += ["--script", str(HERE / "route.gd"), "--", str(trace)]
        if film:
            command += [tmp, str(HERE)]
        env = {**os.environ, "GUNMAN_DATA_HOME": tmp}
        subprocess.run(command, cwd=ROOT, env=env, check=True, timeout=900)
        sections = validate(trace)
        if film:
            for name, (first, count) in sections.items():
                if not all((home / f"{i:05d}.jpg").is_file() for i in range(first, first + count)):
                    raise ValueError(f"incomplete take {name}")
                subprocess.run([
                    "ffmpeg", "-v", "error", "-y", "-framerate", "60", "-start_number", str(first),
                    "-i", str(home / "%05d.jpg"), "-frames:v", str(count), "-c:v", "libx264",
                    "-threads", "4", "-preset", "veryfast", "-crf", "18", "-maxrate", "8000k",
                    "-bufsize", "12000k", "-g", "60", "-vf", "scale=in_range=full:out_range=tv,format=yuv420p",
                    "-movflags", "+faststart", "-an", str(output / f"{name}.mp4")
                ], check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--film", action="store_true", help="requires a display and ffmpeg")
    options = parser.parse_args()
    render(options.output.resolve(), options.film)

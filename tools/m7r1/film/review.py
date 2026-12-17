"""Map a complete, uncut R1 capture to draw calls and sample the player view."""
import csv
import json
import os
from pathlib import Path
import re
import runpy
import sys

from PIL import Image, ImageChops, ImageStat

common = runpy.run_path(str(Path(__file__).resolve().parents[2] / "m7/film/review.py"))
sha, check, tiles = (common[k] for k in ("sha", "check", "tiles"))
FPS = 30


def mark(i):
    return dict(frame=i, seconds=round(i/FPS, 6),
                timecode=f"{i//108000:02d}:{i//1800%60:02d}:{i//30%60:02d}:{i%30:02d}")


def rows(name):
    with Path(name).open(newline="") as src:
        return list(csv.DictReader(src))


def timeline(log, kind):
    first = int(re.search(r"^FILM BEGIN frame=(\d+) size=\(960, 540\)", log, re.M)[1])
    count, last = map(int, re.search(r"^FILM END frames=(\d+) last=(\d+)", log, re.M).groups())
    draws = rows("draw.csv")
    origin = int(draws[0]["tick"])
    if count < 27 or len(draws) != count or last != first+count-1:
        raise ValueError("Incomplete draw sequence")
    for i, row in enumerate(draws):
        if tuple(map(int, row.values())) != (i, first+i, origin+2*i):
            raise ValueError(f"Draw or tick mismatch at frame {i}")
    trace = rows("trace.csv")
    if len(trace) != 2*(count-1):
        raise ValueError("Incomplete physics trace")
    visible = []
    for dt, row in enumerate(trace, 1):
        i = (dt+1)//2
        if int(row["tick"]) != dt+origin or int(row["dt"]) != dt or int(row["frame"]) != first+i:
            raise ValueError(f"Bad trace at tick {dt+origin}")
        if dt%2 == 0 and row["room"] == "P11" and row["crossing"] == "false":
            visible.append(i)
    door, target, exit_door = ("d013", "P10", "d012") if kind == "P11" else ("d012", "P12", "d013")
    if (f"isolated door setup P11 {door}" not in log or f"crossing {target}/{exit_door}" not in log
            or trace[0]["room"] != "P11" or trace[-1]["room"] != target or len(visible) < 27):
        raise ValueError("Wrong route or too little room footage")
    events = []
    for frame, tick, room, detail in re.findall(r"^M7 (\d+) (\d+) (\w+) (.+)$", log, re.M):
        i = int(frame)-first
        if not 0 <= i < count or int(tick) not in (origin+2*i-1, origin+2*i):
            raise ValueError(f"Unmatched cue at tick {tick}")
        events.append(dict(**mark(i), engine_frame=int(frame), tick=int(tick), room=room, detail=detail))
    inputs = rows("tape.csv")
    if inputs[-1]["op"] != "end":
        raise ValueError("Missing input completion marker")
    for row in inputs:
        dt = int(row["dt"])
        if not 0 <= dt <= len(trace):
            raise ValueError(f"Input outside take at dt={dt}")
        row.update(mark((dt+1)//2), tick=origin+dt)
    indices = [visible[round(i*(len(visible)-1)/26)] for i in range(27)]
    return dict(frames=count, first=mark(0), last=mark(count-1), duration=count/FPS, fps=FPS,
                first_engine_frame=first, last_engine_frame=last, origin_tick=origin,
                entry=door, exit=exit_door, events=events, inputs=inputs, audio=False,
                camera="ordinary follow", input="scripted touch", cuts=[]), indices


def video(log, kind):
    meta, indices = timeline(log, kind)
    count = meta["frames"]
    source, phone = common["SOURCE"], common["PHONE"]
    raw = check(source, count)
    common["transcode"](count)
    copy = check(phone, count)
    if copy["bytes"] >= 23*1024**2:
        raise ValueError("Oversize delivery")
    compare = sorted(set([0, count-1] + indices + [e["frame"] for e in meta["events"]]))
    samples = dict(zip(compare, tiles(phone, compare)))
    originals = tiles(source, compare) if copy["sha256"] != raw["sha256"] else samples.values()
    diffs = [max(ImageStat.Stat(ImageChops.difference(x, y)).mean) for x, y in zip(samples.values(), originals)]
    if max(diffs) > 15:
        raise ValueError("Excessive sample differences")
    Path("anon").mkdir()
    sheets = {}
    for part in range(3):
        sheet = Image.new("RGB", (1440, 810))
        group = indices[9*part:9*part+9]
        for i, index in enumerate(group):
            sheet.paste(samples[index], (i%3*480, i//3*270))
        dest = Path(f"anon/{part+1:02d}.jpg")
        sheet.save(dest, quality=95, subsampling=0)
        sheets[str(dest)] = dict(frames=group, marks=list(map(mark, group)), sha256=sha(dest))
    return dict(**meta, source=dict(path=str(source), **raw), delivery=dict(path=str(phone), **copy),
                sheets=sheets, compared_frames=compare, max_sample_channel_mae=max(diffs))


def atlas(log):
    path = Path("P11.png")
    with Image.open(path) as img:
        if img.size != (3400, 1175) or img.format != "PNG" or img.convert("L").getextrema()[0] == img.convert("L").getextrema()[1]:
            raise ValueError("Invalid atlas")
    record = dict(path=str(path), bytes=path.stat().st_size, sha256=sha(path), width=3400, height=1175)
    return dict(entry="d013", camera="paused whole room, HUD hidden", source=record, delivery=record,
                engine_frame=int(re.search(r"^ATLAS P11 d013 .+ frame=(\d+)", log, re.M)[1]))


def main():
    os.chdir(sys.argv[1])
    common["call"]("sha256sum", "-c", "source.sha256")
    log = Path("log").read_text()
    kind = Path.cwd().name
    info = atlas(log) if kind == "atlas" else video(log, kind)
    timing = dict(stage=Path("version").read_text().strip(), replay=Path("replay").read_text().strip(),
                  route=kind, physics_hz=60, slot="tests/fixtures/pr175/P08.json",
                  engine=json.loads(Path("identity.json").read_text()), **info)
    Path("timing.json").write_text(json.dumps(timing, indent=2, ensure_ascii=False)+"\n")
    with Path("delivery.sha256").open("x") as out:
        for f in [Path(info["delivery"]["path"]), *sorted(Path("anon").glob("*.jpg")), Path("timing.json")]:
            print(sha(f), " "+str(f), file=out)


if __name__ == "__main__":
    main()

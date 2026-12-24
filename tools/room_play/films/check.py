"""Verify independent raw takes, encode them, compare every decoded frame."""
import argparse
from fractions import Fraction
import json
from pathlib import Path
import re
import subprocess

from PIL import Image

from record import HERE, VIEWS, digest, read, sources, write


def check(ok, detail):
    if not ok:
        raise ValueError(detail)


def movie(path, raw, start, n):
    commands = []

    def run(cmd):
        commands.append(list(map(str, cmd)))
        return subprocess.check_output(cmd)

    source = ["ffmpeg", "-v", "error", "-xerror", "-n", "-filter_complex_threads", "2",
              "-filter_threads", "2", "-threads", "1", "-framerate", "30",
              "-start_number", str(start//2), "-i", raw/"%05d.jpg"]
    color = "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p"
    run(source + ["-vf", color, "-an", "-c:v", "libx264", "-threads", "2", "-preset", "veryfast",
                  "-crf", "16", "-colorspace", "bt709", "-color_primaries", "bt709",
                  "-color_trc", "bt709", "-movflags", "+faststart", path])
    data = path.read_bytes()
    check(0 < data.index(b"moov") < data.index(b"mdat"), path)
    probe = json.loads(run(["ffprobe", "-v", "error", "-threads", "2", "-show_entries",
                            "frame=pts,duration:stream", "-of", "json", path]))
    stream, = probe["streams"]
    check(stream["codec_name"] == "h264" and stream["pix_fmt"] == "yuv420p", path)
    check((stream["width"], stream["height"]) == (960, 540) and not stream.get("side_data_list"), path)
    t = Fraction(stream["time_base"])
    check(len(probe["frames"]) == n and stream["avg_frame_rate"] == "30/1", path)
    check(t * stream["duration_ts"] == Fraction(n, 30), path)
    for i, row in enumerate(probe["frames"]):
        check(t * row["pts"] == Fraction(i, 30) and t * row["duration"] == Fraction(1, 30), (path, i))
    stats = run(source + ["-threads", "1", "-i", path, "-filter_complex",
                          f"[0:v]{color}[ref];[1:v][ref]psnr=stats_file=-", "-f", "null", "-"])
    quality = [float(x) for x in re.findall(rb"psnr_avg:([0-9.]+|inf)", stats)]
    check(len(quality) == n and min(quality) > 30, (path, len(quality)))
    print(path, len(data), n, min(quality), flush=True)
    return dict(sha256=digest(path), bytes=len(data), stream=stream, min_psnr_db=min(quality),
                lowest_frame=quality.index(min(quality)), pts_exact=True, faststart=True, commands=commands)


def expected(view, tick, switches):
    if view != "toggle":
        return view
    return "geometry" if sum(tick >= t for t in switches) % 2 else "formal"


def state(folder, case, room, view):
    check(read(folder/"exit.json") == 0, folder)
    check(read(folder/"keys.json") == case["keys"], folder)
    manifest = read(folder/"hashes.json")
    for name, sha in manifest.items():
        check(sha == digest(folder/name), folder/name)
    rows = read(folder/"trace.json")
    check(len(rows) == sum(k[0] for k in case["keys"]), folder)
    for i, row in enumerate(rows):
        check(row.pop("view") == expected(view, i, case["toggle"]), (folder, i))
        check(row["t"] == i and row["room"] == room.upper() and not row["crossing"] and row["hp"] > 0, (folder, i))
    return rows


def image_sample(path):
    with Image.open(path) as im:
        check(im.size == (960, 540), path)
        im.draft("RGB", (120, 67))
        return im.resize((24, 14), Image.Resampling.BOX).tobytes()


def visible(takes, first, end, switches):
    # Check what was drawn, independently of the view column and codec.
    distance = []
    for tick in range(first, end, 2):
        frames = {k: image_sample(p/"raw"/f"{tick//2:05}.jpg") for k, p in takes.items()}
        def deviation(view):
            return sum(abs(a-b) for a, b in zip(frames["toggle"], frames[view])) / len(frames[view])
        correct = expected("toggle", tick, switches)
        wrong = "formal" if correct == "geometry" else "geometry"
        yes, no = deviation(correct), deviation(wrong)
        check(yes < no, (tick, yes, no))
        distance.append((yes, no))
    return dict(max_selected_error=max(x for x, _ in distance), min_other_error=min(y for _, y in distance),
                min_separation=min(y-x for x, y in distance))


def timeline(rows, first):
    fields = ("coins", "hp", "ferry", "bells", "bridge", "sealed", "wave", "warning", "cleared")
    result = []
    for i in range(first, len(rows)):
        row = rows[i]
        changed = {k: row[k] for k in fields if k in row and (i == first or row[k] != rows[i-1][k])}
        if changed or row["events"]:
            result.append(dict(tick=i, seconds=round((i-first)/60, 4), events=row["events"], **changed))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("room", choices=("p06", "p07"))
    parser.add_argument("media", type=Path)
    args = parser.parse_args()
    base, room, media = args.out.resolve(), args.room, args.media.resolve()
    media.mkdir(exist_ok=True)
    case = read(HERE/f"{room}.json")
    check(read(base/"complete.json") and sources(room) == read(base/"source.json"), "Source drift")
    version = read(base/"version.json")
    check(version["script"] == digest(HERE/"record.py"), "Recorder drift")
    takes = {v: base/f"{room}-{v}" for v in VIEWS}
    traces = {v: state(folder, case, room, v) for v, folder in takes.items()}
    rows = traces["toggle"]
    for v in ("formal", "geometry"):
        for i, (a, b) in enumerate(zip(rows, traces[v], strict=True)):
            check(a == b, (v, i, a, b))
    first, end, switches = case["first"], len(rows), case["toggle"]
    if room == "p06":
        check({r["ferry"] for r in rows[first:]} >= {"rising","high","joining","home"}, room)
        check(rows[-1]["coins"] == 5, "reunion")
    else:
        check(all(rows[t]["sealed"] and not rows[t]["cleared"] for t in switches), room)
        check(rows[-1]["cleared"] and rows[-1]["wave"] == 2, room)
    report = dict(case=case, version=version, sources=digest(base/"source.json"), verifier=digest(Path(__file__)),
                  hz=60, step=2, end_exclusive=end, audio=False, seconds=(end-first)/60,
                  toggles_sec=[(t-first)/60 for t in switches], timeline=timeline(rows,first),
                  trace_equal_except_view=True, sampled_rgb=visible(takes,first,end,switches), movies={})
    for v, folder in takes.items():
        path = media/f"{room}-{v}.mp4"
        report["movies"][v] = dict(movie(path, folder/"raw", first, (end-first)//2),
                                    originals=digest(folder/"hashes.json"), trace=digest(folder/"trace.json"))
    report.update(complete=True, exit_code=0)
    write(base/"check.json", report)


if __name__ == "__main__":
    main()

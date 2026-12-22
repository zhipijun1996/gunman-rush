"""Verify and encode M12 comparison takes. No gameplay or rendering.

python3 tools/room_play/capture.py RUN [--before-only | --after-dir DIR]
RUN/before/capture holds the approved recorder's receipt and movie directories.
DIR (default RUN/verified) holds one production chain run (raw, chain.keys.json, chain.json,
camera.json, runtime.sha and game.log). Archive inputs stay read-only.
"""
import argparse
from fractions import Fraction
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
import tempfile
from zipfile import ZipFile

import replay


FF = ["ffmpeg", "-v", "error", "-xerror", "-n", "-filter_complex_threads", "2", "-filter_threads", "2"]
COLOR = "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p"


def check(condition, label):
    if not condition:
        raise ValueError(label)


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def read(path):
    return json.loads(path.read_bytes())


def sequence(folder, n):
    names = [f"{i:05}.jpg" for i in range(n)]
    check(sorted(p.name for p in folder.glob("*.jpg")) == names, f"incomplete sequence: {folder}")
    return {name: digest(folder / name) for name in names}


def legacy(root, refs):
    receipt, = (root / "before/capture").glob("receipt-*/receipt.json")
    paths, camera, starts = [], [], []
    with ZipFile(replay.ARCHIVES / "p02-west.zip") as archive:
        west = sha256(archive.read("game/m2/detail.gd")).hexdigest()
    for name in replay.ROOMS:
        take = read(receipt)["shots"][name + ".mp4"]["takes"][name]
        folder = receipt.parent.parent / Path(take["record"]).parent.name
        record = folder / "record.json"
        check(digest(record) == take["record_sha"], record)
        rec = read(record)
        check(rec["complete"] and rec["before"] == rec["after"] and rec["mode"] == "movie", name)
        for key in ("runtime", "originals", "camera", "trace"):
            check(digest(folder / (key + ".json")) == rec[key], key)
        if name == "two":
            check(read(folder / "runtime.json")["m2/detail.gd"] == west, "P02 west patch")
        case = refs[name]
        check(rec["entry"] == case.args[1] and read(Path(rec["keys"])) == case.keys, name)
        rows = case.rows
        if name == "one":  # Original P01 logged energy separately.
            rows = [{k: v for k, v in row.items() if k != "energy"} for row in rows]
        check(read(folder / "trace.json") == rows, name + " trace")
        check(rec["frames"] * 2 == rec["ticks"] == len(rows) and rec["physics_hz"] == 60, name)
        frames = sequence(folder / "raw", rec["frames"])
        check(frames == read(folder / "originals.json"), name + " originals")
        starts.append(len(paths))
        paths.extend(folder / "raw" / f for f in frames)
        camera.extend(read(folder / "camera.json"))
    return paths, camera, starts, digest(receipt)


def current(folder, case, camera):
    for line in (folder / "runtime.sha").read_text().splitlines():
        expected, rel = line.split("  ", 1)
        check(digest(replay.ROOT / "production" / rel) == expected, rel)
    check("ERROR:" not in (folder / "game.log").read_text(), "Godot error")
    check(read(folder / "chain.keys.json") == case.keys, "chain keys")
    check(read(folder / "camera.json") == camera and len(camera) == len(case.rows), "chain camera")
    diff = replay.compare(case.rows, read(folder / "chain.json"))
    check(not diff["bad_frames"], diff)
    return {p: digest(folder / p) for p in ("chain.json", "chain.keys.json", "camera.json", "runtime.sha", "game.log")}


def movie(path, inputs, n, starts):
    commands = []

    def run(args):
        commands.append(list(map(str, args)))
        return subprocess.check_output(args)

    source = FF.copy()
    for folder in inputs:
        source += ["-threads", "1", "-framerate", "30", "-i", folder / "%05d.jpg"]
    graph = ";".join(f"[{i}:v]{COLOR}[v{i}]" for i in range(len(inputs)))
    if len(inputs) == 2:
        graph += ";[v0][v1]vstack=inputs=2[ref]"
    else:
        graph = graph.replace("[v0]", "[ref]")
    if path.exists():
        raise FileExistsError(path)
    keyframes = "expr:" + "+".join(f"eq(n,{i})" for i in starts)
    run(source + ["-filter_complex", graph, "-map", "[ref]", "-an", "-force_key_frames", keyframes,
                  "-c:v", "libx264", "-threads", "3", "-preset", "veryfast", "-crf", "16",
                  "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                  "-movflags", "+faststart", path])
    data = path.read_bytes()
    check(len(data) < 24_000_000 and 0 < data.index(b"moov") < data.index(b"mdat"), path)
    probe = json.loads(run(["ffprobe", "-v", "error", "-threads", "2", "-show_entries",
                            "frame=pts,duration:stream", "-of", "json", path]))
    stream, = probe["streams"]
    check(stream["codec_name"] == "h264" and stream["pix_fmt"] == "yuv420p", path)
    check((stream["width"], stream["height"]) == (800, 450 * len(inputs)) and not stream.get("side_data_list"), path)
    t = Fraction(stream["time_base"])
    check(len(probe["frames"]) == n and stream["avg_frame_rate"] == "30/1", path)
    check(t * stream["duration_ts"] == Fraction(n, 30), path)
    for i, row in enumerate(probe["frames"]):
        check(t * row["pts"] == Fraction(i, 30) and t * row["duration"] == Fraction(1, 30), (path, i))
    stats = run(source + ["-threads", "1", "-i", path, "-filter_complex",
                          graph + f";[{len(inputs)}:v][ref]psnr=stats_file=-", "-f", "null", "-"])
    quality = [float(x) for x in re.findall(rb"psnr_avg:([0-9.]+|inf)", stats)]
    check(len(quality) == n and min(quality) > 30, (path, len(quality)))
    print(path, len(data), n, min(quality), flush=True)
    return dict(sha256=digest(path), bytes=len(data), stream=stream, min_psnr_db=min(quality),
                lowest_frame=quality.index(min(quality)), pts_exact=True, faststart=True, commands=commands)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run", type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--before-only", action="store_true")
    mode.add_argument("--after-dir", type=Path)
    args = parser.parse_args()
    root = args.run.resolve()
    media, qa = root / "media", root / "qa"
    final = (args.after_dir or root / "verified").resolve()
    media.mkdir(exist_ok=True)
    qa.mkdir(exist_ok=True)
    refs = replay.references()
    paths, camera, starts, receipt = legacy(root, refs)
    n = len(paths)
    report = dict(archives=replay.DIGESTS, receipt=receipt, starts=starts, frames=n, audio=False)
    with tempfile.TemporaryDirectory() as tmp:
        old = Path(tmp)
        for i, src in enumerate(paths):
            (old / f"{i:05}.jpg").symlink_to(src)
        before = media / "before.mp4"
        saved = qa / "capture-before.json"
        if not saved.exists():
            replay.write(saved, movie(before, [old], n, starts))
        report["before"] = read(saved)
        check(report["before"]["sha256"] == digest(before), before)
        if args.before_only:
            return
        report["after_dir"] = str(final)
        report["production"] = current(final, refs["chain"], camera)
        new = final / "raw"
        frames = sequence(new, n)
        report["raw"] = frames
        report["different_jpeg_indices"] = [i for i, h in enumerate(frames.values()) if h != digest(paths[i])]
        report["after"] = movie(media / "after.mp4", [new], n, starts)
        compare = media / "compare.mp4"
        report["compare"] = movie(compare, [old, new], n, starts)
        poster = media / "poster.jpg"
        cmd = FF + ["-threads", "2", "-i", str(compare), "-frames:v", "1", "-q:v", "2",
                    "-threads", "1", "-update", "1", str(poster)]
        subprocess.run(cmd, check=True)
        report["poster"] = dict(frame=0, command=cmd, sha256=digest(poster))
        check(current(final, refs["chain"], camera) == report["production"] and frames == sequence(new, n), final)
        check(legacy(root, refs) == (paths, camera, starts, receipt), "legacy sources changed")
        report.update(complete=True, exit_code=0, script=digest(Path(__file__)))
        replay.write(qa / "capture.json", report)


if __name__ == "__main__":
    main()

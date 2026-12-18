"""Pack a complete P11 record.sh batch into a new directory. Keep stdout private."""
import argparse
import csv
import json
from pathlib import Path
import shutil
from string import Template
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent))
from p11_delivery.pack import MEDIA, TAKES, check, image_size, probe, sha, stamp

# Event, animal, offset in physics ticks, caption. Keep the central animal in
# view from the scattering flock through the crossing, then follow the coin.
SHOTS = {
    "ride": [
        ("paw", 0, -71, "初见"),
        ("paw", 0, 12, "刨地"),
        ("paw", 0, 23, "蓄势"),
        ("bell", 0, 0, "响铃"),
        ("bell", 0, 3, "收角"),
        ("bell", 0, 6, "展翼"),
        ("bell", 0, 10, "翼面展开"),
        ("bell", 0, 46, "跃向翼背"),
        ("board", 0, 0, "落脚"),
        ("flock", 1, 14, "群鸟起飞"),
        ("bell", 1, 1, "再响一铃"),
        ("load", 1, -10, "草捆腾空"),
        ("load", 1, 1, "装载"),
        ("dock", 1, -10, "跃起"),
        ("dock", 1, 0, "停稳"),
        ("board", 1, 0, "踏上兽背"),
        ("mount", 1, 4, "起行"),
        ("mount", 1, 19, "同行"),
        ("unload", 1, 3, "金币飞出"),
        ("unload", 1, 21, "乘风"),
        ("arrive", 1, -12, "落币"),
        ("arrive", 1, 1, "送达"),
        ("coin", None, 5, "金币到账"),
        ("coin", None, 55, "重返翼背"),
        ("sink", 1, -10, "离开翼背"),
        ("sink", 1, 4, "收翼"),
        ("sink", 1, 10, "翼面合拢"),
        ("sink", 1, 17, "沉入草浪"),
    ],
    "low": [
        ("charge", 0, 35, "两兽之间"),
        ("bell", 0, 2, "向下击铃"),
        ("charge", 1, 43, "越过长角"),
        ("paw", 2, -13, "落入草洼"),
        ("paw", 2, 23, "迎面"),
        ("charge", 2, 11, "擦肩"),
        ("charge", 3, 35, "回到高地"),
    ],
    "back": [
        ("jump", None, 18, "折返"),
        ("flee", 3, -1, "触顶"),
        ("flee", 3, 3, "掠过低顶"),
        ("flee", 2, 4, "惊鸟"),
        ("board", 2, -6, "角兽追来"),
        ("board", 2, 8, "借力"),
        ("charge", 1, 8, "迎风跳过"),
        ("ready", 0, 1, "塔下对望"),
        ("charge", 0, 12, "归途"),
    ],
}
ROUTES = dict(zip(SHOTS, list(TAKES)[1:]))
SIZE = (800, 450)


def manifest(base, file):
    files = {}
    for line in (base / file).read_text().splitlines():
        digest, name = line.split(maxsplit=1)
        path = base / name
        check(name not in files and path.resolve().is_relative_to(base)
              and path.is_file() and not path.is_symlink(), f"bad manifest entry: {name}")
        check(sha(path) == digest, f"digest mismatch: {name}")
        files[name] = digest
    return files


def validate(batch):
    check((batch / "status").read_text().strip() == "0", "incomplete recording")
    sources = manifest(batch, "source.sha256")
    recorded = manifest(batch / "media", "SHA256SUMS")
    check(MEDIA | {"chapters.json"} <= recorded.keys(), "missing media")
    check(sources["before.sha256"] == sources["after.sha256"], "unstable source")
    check(sources["pan/panorama.png"] == recorded["panorama.png"], "panorama mismatch")
    for r in ROUTES:
        check(sources[r + "/staged.sha256"] == sources["pan/staged.sha256"], f"{r}: mixed stages")
        for name in ["draw.csv", "original.avi", "ticks.jsonl", "game.log"]:
            check(r + "/" + name in sources, f"{r}: missing {name}")
        check("source/" + r + ".json" in sources, f"{r}: missing route")
    return sources, recorded


def locate(batch, route, count):
    folder = batch / route
    ticks = [json.loads(l) for l in (folder / "ticks.jsonl").read_text().splitlines()]
    tape = json.loads((batch / "source" / (route + ".json")).read_text())
    check([t["tick"] for t in ticks] == list(range(tape["ticks"])) and ticks[-1]["hp"] > 0
          and ticks[-1]["exit"] == 3 - tape["port"], f"{route}: incomplete route")
    rows = list(csv.DictReader((folder / "draw.csv").read_text().splitlines()))
    ids = [int(row["tick"]) for row in rows]
    first = ids.index(0)
    check([int(row["index"]) for row in rows] == list(range(count))
          and ids[first:first + len(ticks)] == list(range(len(ticks))), f"{route}: ambiguous timing")
    events = [e for t in ticks for e in t["events"]]
    result = []
    for kind, animal, delta, title in SHOTS[route]:
        matches = [e for e in events if e["kind"] == kind and
                   (animal is None or e["data"].get("i") == animal)]
        if kind == "shot":
            matches = [e for e in matches if e["data"]["id"] == 2]
        check(matches, f"{route}: missing {kind} {animal}")
        tick = matches[0]["tick"] + delta
        check(0 <= tick < len(ticks) and (not result or tick > result[-1]["tick"]),
              f"{route}: reselect {kind} {animal}")
        frame = first + tick
        result.append(dict(tick=tick, frame=frame, title=title, file=f"{route}-{frame:04d}.webp"))
    return result


def decode(path, numbers):
    select = "+".join(f"eq(n,{n})" for n in numbers)
    pixels = subprocess.check_output([
        "ffmpeg", "-nostdin", "-v", "error", "-xerror", "-threads", "2", "-filter_threads", "2",
        "-i", str(path), "-vf", f"select='{select}'", "-fps_mode", "vfr",
        "-pix_fmt", "rgb24", "-f", "rawvideo", "-"])
    return np.frombuffer(pixels, np.uint8).reshape(len(numbers), SIZE[1], SIZE[0], 3)


def extract(batch, dest, route, chapter, offset):
    shots = locate(batch, route, chapter["frames"])
    indices = [s["frame"] for s in shots]
    master = decode(batch / route / "original.avi", indices)
    # The source and media manifests are separate. Verify the two actual
    # video deliveries against the same selections, including chapter offsets.
    errors = {}
    for name, start in [(chapter["file"], 0), ("film.mp4", offset)]:
        encoded = decode(dest / name, [i + start for i in indices])
        errors[name] = float(np.abs(master.astype(np.int16) - encoded).mean(axis=(1, 2, 3)).max())
        check(errors[name] < 15, f"{route}: check {name} against master")
    for shot, data in zip(shots, master):
        out = dest / shot["file"]
        Image.fromarray(data).save(out, lossless=True, method=2)
        with Image.open(out) as img:
            check(np.array_equal(data, img), f"{out.name}: pixel mismatch")
    return dict(shots=shots, max_frame_mae=errors)


def build(batch, dest, stage):
    sources, recorded = validate(batch)
    if stage == "art" and "parity.json" in sources:
        parity = json.loads((batch / "parity.json").read_text())
        for route in ROUTES:
            check(parity["byte_identical"]
                  and parity["routes"][route]["ticks_sha256"] == sources[route + "/ticks.jsonl"]
                  and parity["routes"][route]["input_sha256"] == sources["source/" + route + ".json"],
                  f"{route}: replay parity mismatch")
    for name in MEDIA:
        shutil.copyfile(batch / "media" / name, dest / name)
        check(sha(dest / name) == recorded[name], f"{name}: copy mismatch")
    chapters = json.loads((batch / "media/chapters.json").read_text())
    check(len(chapters) == len(ROUTES), "expected three routes")
    mw, mh = image_size(dest / "panorama.png", "PNG")
    check((mw, mh) == (3400, 1175), "unexpected room size")
    videos = {k: probe(dest / (k + ".mp4")) for k in TAKES}
    for k, v in videos.items():
        check(v["size"] == image_size(dest / (k + ".jpg"), "JPEG") == SIZE and
              abs(v["frames"] - v["duration"] * 60) < .01, f"{k}: expected 800x450, 60 fps")

    offset, routes = 0, {}
    for (route, name), c in zip(ROUTES.items(), chapters):
        check(c["file"] == name + ".mp4" and c["fps"] == 60 and
              c["frames"] == videos[name]["frames"] and abs(c["start"] * 60 - offset) < .01
              and abs(c["duration"] * 60 - c["frames"]) < .01, f"{route}: chapter mismatch")
        routes[route] = extract(batch, dest, route, c, offset)
        offset += c["frames"]
    check(videos["film"]["frames"] == offset, "joined film length")
    for name in ("viewer.js", "screen.css"):
        shutil.copyfile(HERE / name, dest / name)

    def url(name):
        return name + "?v=" + sha(dest / name)[:12]

    def selected(title):
        return next(s for s in routes["ride"]["shots"] if s["title"] == title)

    cover = url(selected("重返翼背")["file"])
    picks = []
    for title in ("蓄势", "落脚", "金币到账"):
        shot = selected(title)
        image = url(shot["file"])
        picks.append(f'<a href="{image}" data-pick="{shot["frame"]}">'
                     f'<img src="{image}" alt="" width="800" height="450">{title}</a>')

    takes = []
    for name, label in TAKES.items():
        current = ' aria-current="true"' if name == "film" else ""
        duration = stamp(videos[name]["duration"])
        poster = cover if name == "film" else url(name + ".jpg")
        takes.append(f'<a href="{url(name + ".mp4")}" data-poster="{poster}" '
                     f'data-label="{label}"{current}>{label}<time>{duration}</time></a>')

    reels = []
    for route, name in ROUTES.items():
        anchors = "".join(
            f'<a href="{url(s["file"])}" data-frame="{s["frame"]}">{s["title"]}</a>'
            for s in routes[route]["shots"])
        reels.append(f'<div data-route="{TAKES[name]}">{anchors}</div>')

    version = sha(batch / "source.sha256")
    page = Template((HERE / "index.html").read_text()).substitute(
        css=url("screen.css"), js=url("viewer.js"), version=version[:10],
        stage={"sample": "灰盒样本", "art": "正式美术待审"}[stage],
        film=url("film.mp4"), together=url("together.mp4"), poster=cover, picks="".join(picks),
        takes="\n".join(takes),
        panorama=url("panorama.png"), reels="\n".join(reels),
        first=url(routes["ride"]["shots"][0]["file"]))
    (dest / "index.html").write_text(page)
    return dict(batch=str(batch), stage=stage, source_sha256=version,
                commit=(batch / "commit").read_text().strip(),
                staged_sha256=sources["pan/staged.sha256"], media_sha256=sha(batch / "media/SHA256SUMS"),
                videos=videos, routes=routes, panorama=[mw, mh],
                sha256={p.name: sha(p) for p in sorted(dest.iterdir())})


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batch", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--stage", choices=["sample", "art"], required=True)
    args = parser.parse_args()
    dest = args.output.absolute()
    check(not dest.exists() and not dest.is_symlink(), "need a new destination")
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as work:
        root = Path(work) / "album"
        root.mkdir()
        report = build(args.batch.resolve(strict=True), root, args.stage)
        root.rename(dest)
    print(json.dumps(report, ensure_ascii=False, indent=2))

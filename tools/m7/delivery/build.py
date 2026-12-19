"""Assemble a private review folder. Does not publish or modify capture files."""
import argparse
import hashlib
from html import escape
import json
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / "tools/m69"))
import build as atlas_build
import source

ORDER = ["P08", "P12", "P11", "P10", "P06", "P07"]


def sha(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def outline(points):
    return " ".join(f"{x},{y}" for x, y in points)


def render_map(rooms, folder, left, top, width, height):
    """Render the unlabelled layer at native resolution with a transparent exterior."""
    cmd = ["magick", "-limit", "thread", "2", "-size", f"{int(width)}x{int(height)}", "xc:none"]
    for rid in ORDER:
        room = rooms[rid]
        dx, dy = room["x"], room["y"]
        # ImageMagick draws at pixel centres, SVG uses pixel edges.
        mask = outline((x - dx - 0.5, y - dy - 0.5) for x, y in room["outline"])
        cmd += [
            "(", f"{rid}.png", "(", "-size", f"{int(room['w'])}x{int(room['h'])}",
            "xc:black", "+antialias", "-fill", "white", "-draw", "polygon " + mask, "-alpha", "off", ")",
            "-compose", "CopyOpacity", "-composite", ")",
            "-geometry", f"+{int(dx-left)}+{int(dy-top)}", "-compose", "Over", "-composite",
        ]
    subprocess.run(cmd + ["-strip", "PNG32:map.png"], check=True, cwd=folder)


def compose(world, atlas, folder):
    """One SVG user unit per game pixel. Keep PNGs byte-identical and clip in the viewer."""
    rooms = {r["id"]: r for r in world["rooms"] if r["id"] in ORDER}
    doors = [d for d in world["doors"] if d["a"] in rooms and d["b"] in rooms]
    left = min(r["x"] for r in rooms.values()) - 150
    top = min(r["y"] for r in rooms.values()) - 150
    w = max(r["x"] + r["w"] for r in rooms.values()) - left + 150
    h = max(r["y"] + r["h"] for r in rooms.values()) - top + 150
    layers, borders, labels, cards = [], [], [], []
    for rid in ORDER:
        room = rooms[rid]
        path = atlas / f"{rid}.png"
        with path.open("rb") as f:
            signature, width, height = struct.unpack(">8s8xII", f.read(24))
        if signature != b"\x89PNG\r\n\x1a\n" or [width, height] != [room["w"], room["h"]]:
            raise ValueError(f"Wrong PNG or size: {rid}")
        shutil.copyfile(path, folder / path.name)
        pts = outline(room["outline"])
        layers.append(f'''<clipPath id="clip-{rid}"><polygon points="{pts}"/></clipPath>
<image x="{room['x']}" y="{room['y']}" width="{width}" height="{height}"
       href="{path.name}" clip-path="url(#clip-{rid})"/>''')
        borders.append(f'<polygon points="{pts}"/>')
        x, y = room["anchor"]
        labels.append(f'''<g transform="translate({x} {y})">
<rect x="-360" y="-205" width="720" height="410" rx="100" fill="#0a1a23" opacity=".92"/>
<text text-anchor="middle" y="100" font-size="284" font-weight="700" fill="#fff9eb">{rid}</text></g>''')
        cards.append(f'''<button class="card" data-id="{rid}" data-title="{rid} · {escape(room['name'])}">
<img src="{path.name}" width="{width}" height="{height}" alt="">
<span><b>{rid}</b>{escape(room['name'])}</span></button>''')
    ports = "".join(f'<polyline data-door="{d["id"]}" points="{outline(d["p"])}"/>'
                    for d in doors)
    graphic = f'''<svg id="sheet" viewBox="{left} {top} {w} {h}" aria-hidden="true">
{"".join(layers)}
<g id="marks">
<g stroke="#97d4dc" stroke-width="21" fill="none">{"".join(borders)}</g>
<g stroke="#382018" stroke-width="125" fill="none">{ports}</g>
<g stroke="#ffb347" stroke-width="72" fill="none">{ports}</g>
{"".join(labels)}</g></svg>'''
    render_map(rooms, folder, left, top, w, h)
    return graphic, "".join(cards), [d["id"] for d in doors]


def movie(path, folder, name, poster=None):
    target = folder / f"{name}.mp4"
    shutil.copyfile(path, target)
    metadata = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries", "stream=codec_name,codec_type,width,height,pix_fmt:format=duration",
        "-of", "json", target]))
    stream, = [s for s in metadata["streams"] if s["codec_type"] == "video"]
    if stream["codec_name"] != "h264" or stream["pix_fmt"] != "yuv420p":
        raise ValueError(f"Expected mobile H.264 yuv420p: {path}")
    audio = any(s["codec_type"] == "audio" for s in metadata["streams"])
    image = folder / f"{name}.jpg"
    cmd = ["ffmpeg", "-v", "error", "-threads", "2", "-i", poster or target]
    if not poster:
        cmd += ["-vf", "blackframe=amount=0:threshold=34,metadata=mode=select:key=lavfi.blackframe.pblack:value=90:function=less"]
    subprocess.run(cmd + ["-frames:v", "1", "-q:v", "2", "-threads", "1", image], check=True)
    if not image.exists():
        raise ValueError(f"No non-black frame for {path}, provide --poster")
    duration = float(metadata["format"]["duration"])
    html = f'''<video src="{target.name}" poster="{image.name}" controls playsinline preload="metadata"
width="{stream['width']}" height="{stream['height']}" aria-label="实机录像"></video>'''
    return html, duration, audio


def clock(sec):
    return f"{int(sec)//60:02d}:{int(sec)%60:02d}"


def package(opts):
    inputs = [*sorted(HERE.glob("*.py")), HERE / "index.html", HERE / "ui.js", HERE / "style.css",
              opts.film, opts.cues, opts.extra, opts.poster, *(opts.atlas / f"{i}.png" for i in ORDER)]
    hashes = {str(p): sha(p) for p in inputs if p}
    if any("contact1" in p.resolve().parts for p in inputs if p):
        raise ValueError("contact1 is test material only")
    if large := [str(p) for p in inputs if p and p.stat().st_size >= 24 * 1024 * 1024]:
        raise ValueError(f"Expected review assets under 24 MiB: {large}")
    out = opts.output
    dist = out / "dist"
    if dist.exists() and any(dist.iterdir()):
        raise ValueError(f"Choose a clean --output. {dist} already contains files.")
    world = source.load()
    atlas_build.package(out)
    folder = dist / "m7"
    folder.mkdir()
    graphic, cards, ports = compose(world, opts.atlas, folder)
    film, length, audio = movie(opts.film, folder, "film", opts.poster)
    extra = ""
    if opts.extra:
        clip, seconds, _ = movie(opts.extra, folder, "extra")
        extra = f'''<section><h2>附片 · {escape(opts.extra_title)}</h2>{clip}
<a href="extra.mp4">打开附片 ↗　{clock(seconds)}</a></section>'''
    cues = json.loads(opts.cues.read_text(encoding="utf-8-sig"))
    if not cues or not all(isinstance(t, (int, float)) and 0 <= t < length and s.strip() for t, s in cues):
        raise ValueError(f"Check [[seconds, label], ...] within {length} seconds")
    if any(a[0] >= b[0] for a, b in zip(cues, cues[1:])):
        raise ValueError("Expected increasing cue times")
    stops = "".join(f'<button data-sec="{t}"><time>{clock(t)}</time>{escape(s)}</button>' for t, s in cues)
    choices = "".join(f'<option value="{i}">{clock(t)}　{escape(s)}</option>' for i, (t, s) in enumerate(cues))
    parts = dict(VERSION=escape(opts.version), SVG=graphic, CARDS=cards, FILM=film, EXTRA=extra,
                 STOPS=stops, CHOICES=choices, COUNT=len(cues), LENGTH=clock(length),
                 AUDIO="有声" if audio else "无声", JS=(HERE / "ui.js").read_text(),
                 CSS=(HERE / "style.css").read_text())
    html = re.sub(r"<!--@(\w+)-->", lambda m: str(parts[m[1]]), (HERE / "index.html").read_text())
    (folder / "index.html").write_text(html, encoding="utf-8")
    if any(sha(Path(p)) != digest for p, digest in hashes.items()):
        raise ValueError("Inputs changed while packaging")
    built = {str(p.relative_to(dist)): sha(p) for p in sorted(dist.rglob("*")) if p.is_file()}
    if any((dist / name).stat().st_size >= 24 * 1024 * 1024 for name in built):
        raise ValueError("Review files must each be under 24 MiB")
    report = dict(version=opts.version, world=world["sha"], ports=ports, cues=cues, seconds=length,
                  sources=hashes, built=built)
    (out / "m7.json").write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n")
    print(out / "m7.json", built["m7/index.html"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("atlas", "film", "cues", "poster", "extra"):
        parser.add_argument("--" + key, type=Path, required=key in ("atlas", "film", "cues"))
    parser.add_argument("--version", required=True)
    parser.add_argument("--extra-title", default="补充实机录像")
    parser.add_argument("--output", type=Path, default=Path("/dev/shm/m7phone"))
    package(parser.parse_args())

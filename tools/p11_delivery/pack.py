"""Build a private copy of the P11 media page. Run with MEDIA and a new OUTPUT directory."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import shutil
import struct
import subprocess
from string import Template
import tempfile

from PIL import Image


HERE = Path(__file__).resolve().parent
TAKES = {"film": "全程", "together": "同行", "hollow": "草洼", "return": "返程"}
MEDIA = {name + ext for name in TAKES for ext in (".mp4", ".jpg")} | {"panorama.png"}


def check(ok, message):
    if not ok:
        raise ValueError(message)


def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def image_size(path, kind):
    with Image.open(path) as img:
        check(img.format == kind, f"{path.name}: expected {kind}")
        img.load()
        return img.size


def check_faststart(path):
    size = path.stat().st_size
    with path.open("rb") as stream:
        while stream.tell() + 8 <= size:
            start = stream.tell()
            length, tag = struct.unpack(">I4s", stream.read(8))
            if length == 1:
                length, = struct.unpack(">Q", stream.read(8))
            if tag == b"moov":
                return
            if tag == b"mdat" or length < 8:
                break
            stream.seek(start + length)
    raise ValueError(f"{path.name}: rebuild MP4 with +faststart")


def probe(path):
    check_faststart(path)
    streams = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-of", "json", str(path)
    ]))["streams"]
    video, = [s for s in streams if s["codec_type"] == "video"]
    audio, = [s for s in streams if s["codec_type"] == "audio"]
    check(video["codec_name"] == "h264" and video["pix_fmt"] == "yuv420p" and
          audio["codec_name"] == "aac", f"{path.name}: need H.264 yuv420p and AAC")
    duration = float(video["duration"])
    frames = int(video["nb_frames"])
    check(duration > 0 and frames > 0 and abs(float(audio["duration"]) - duration) < .15,
          f"{path.name}: check audio/video durations")
    return {"duration": duration, "frames": frames, "size": (video["width"], video["height"])}


def read_manifest(source):
    recorded = {}
    for line in (source / "SHA256SUMS").read_text().splitlines():
        if not line.strip():
            continue
        digest, name = line.split(maxsplit=1)
        name = name.removeprefix("*").removeprefix("./")
        check(name not in recorded, f"duplicate digest: {name}")
        recorded[name] = digest
    check(MEDIA <= recorded.keys(), f"missing SHA256SUMS entry: {MEDIA - recorded.keys()}")
    return recorded


def stamp(seconds):
    minutes, seconds = divmod(round(seconds), 60)
    return f"{minutes:02d}:{seconds:02d}"


def build(source, out):
    recorded = read_manifest(source)
    chapters_bytes = (source / "chapters.json").read_bytes()
    chapters_hash = hashlib.sha256(chapters_bytes).hexdigest()
    if "chapters.json" in recorded:
        check(chapters_hash == recorded["chapters.json"], "chapters.json: digest mismatch")
    chapters = json.loads(chapters_bytes)
    check([c["file"] for c in chapters] == [f"{k}.mp4" for k in TAKES if k != "film"],
          "unexpected chapter list")
    for name in MEDIA:
        path = source / name
        check(path.is_file() and not path.is_symlink(), f"expected a regular file: {path}")
        shutil.copyfile(path, out / name)
        check(sha(out / name) == recorded[name], f"{name}: digest mismatch")
    for name in ["viewer.js", "screen.css"]:
        shutil.copyfile(HERE / name, out / name)
        recorded[name] = sha(out / name)

    def url(name):
        return name + "?v=" + recorded[name][:12]

    mw, mh = image_size(out / "panorama.png", "PNG")
    videos = {k: probe(out / f"{k}.mp4") for k in TAKES}
    width, height = videos["film"]["size"]
    timeline = 0
    for chapter in chapters:
        name = chapter["file"]
        info = videos[Path(name).stem]
        fps = float(chapter["fps"])
        check(math.isfinite(fps) and fps > 0, f"{name}: bad fps")
        check(info["frames"] == chapter["frames"] and
              abs(info["frames"] / fps - info["duration"]) <= 1 / fps and
              abs(chapter["duration"] - info["duration"]) <= 1 / fps and
              abs(chapter["start"] - timeline) <= 1 / fps,
              f"{name}: mismatched chapter timing")
        timeline += info["duration"]
    check(abs(videos["film"]["duration"] - timeline) < .05,
          "film.mp4 length does not match its chapters")

    links = []
    for i, (name, label) in enumerate(TAKES.items()):
        w, h = image_size(out / f"{name}.jpg", "JPEG")
        check(videos[name]["size"] == (width, height) and abs(w / h - width / height) < .02,
              f"{name}: inconsistent aspect ratio or resolution")
        current = ' aria-current="true"' if i == 0 else ''
        timing = "完整回放 · 原速" if i == 0 else f'{label} · 全片 {stamp(chapters[i-1]["start"])} 起'
        duration = videos[name]["duration"]
        links.append(f'        <a href="{url(name+".mp4")}" data-poster="{url(name+".jpg")}" '
                     f'data-label="{label}回放" data-timing="{timing}"{current}>{label}'
                     f'<time datetime="PT{duration:.3f}S">{stamp(duration)}</time></a>')
    page = Template((HERE / "index.html").read_text()).substitute(
        film=url("film.mp4"), poster=url("film.jpg"), width=width, height=height,
        map=url("panorama.png"), map_width=mw, map_height=mh, links="\n".join(links),
        css=url("screen.css"), js=url("viewer.js"))
    (out / "index.html").write_text(page)
    return {"source": str(source), "chapters_sha256": chapters_hash,
            "chapters_digest_verified": "chapters.json" in recorded,
            "videos": videos, "panorama": [mw, mh],
            "sha256": {p.name: sha(p) for p in sorted(out.iterdir())}}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("media", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    dest = args.output.absolute()
    check(not dest.exists() and not dest.is_symlink(), f"choose a fresh destination: {dest}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as work:
        stage = Path(work) / "herd"
        stage.mkdir()
        report = build(args.media.resolve(strict=True), stage)
        stage.rename(dest)
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()

"""Smoke-test the published file set without a browser, with synthetic media if no path."""
import argparse
from html.parser import HTMLParser
import json
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
from urllib.parse import urlsplit

from PIL import Image

from pack import HERE, MEDIA, TAKES, build, check, sha


class Inspect(HTMLParser):
    def __init__(self, directory):
        super().__init__()
        self.directory = directory
        self.files = set()
        self.ids = set()
        self.anchors = set()
        self.takes = []
        self.players = 0

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if "id" in attributes:
            check(attributes["id"] not in self.ids, f"duplicate ID {attributes['id']}")
            self.ids.add(attributes["id"])
        if "data-poster" in attributes:
            self.takes.append(attributes)
        if tag == "video":
            self.players += 1
            check({"controls", "playsinline"} <= attributes.keys() and
                  {"muted", "autoplay"}.isdisjoint(attributes), "native playback flags")
        for key in ["href", "src", "poster", "data-poster"]:
            if key not in attributes:
                continue
            url = urlsplit(attributes[key])
            if url.fragment:
                self.anchors.add(url.fragment)
                continue
            check(not url.netloc and not url.scheme and Path(url.path).name == url.path,
                  f"unexpected URL {url}")
            check(url.query == "v=" + sha(self.directory / url.path)[:12], f"stale {url.path}")
            self.files.add(url.path)


def verify(directory):
    page = Inspect(directory)
    page.feed((directory / "index.html").read_text())
    page.close()
    check(page.files == MEDIA | {"screen.css", "viewer.js"}, "missing/extra references")
    check({p.name for p in directory.iterdir()} == page.files | {"index.html"}, "extra files")
    check(page.anchors == {"film", "map"} and page.anchors <= page.ids, "missing anchor")
    check(page.players == 1 and len(page.takes) == 4, "missing player or clip")
    for name, take in zip(TAKES, page.takes):
        check(urlsplit(take["href"]).path == name + ".mp4" and
              urlsplit(take["data-poster"]).path == name + ".jpg", "mismatched selector")
    run(["node", HERE / "verify.cjs", directory / "viewer.js", json.dumps(page.takes)], check=True)


def synthetic(work):
    source, stage = work / "media", work / "page"
    source.mkdir()
    stage.mkdir()
    chapters = []
    for i, name in enumerate(TAKES):
        seconds = 1 if i else 3
        run(["ffmpeg", "-loglevel", "error", "-f", "lavfi", "-i", "testsrc2=s=320x180:r=30",
             "-f", "lavfi", "-i", f"sine=frequency={300+i*50}", "-t", str(seconds), "-threads", "1",
             "-c:v", "libx264", "-c:a", "aac", "-movflags", "+faststart", source / f"{name}.mp4"],
            check=True)
        Image.new("RGB", (320, 180), (i * 30, 120, 60)).save(source / f"{name}.jpg")
        if i:
            chapters.append(dict(file=name + ".mp4", frames=30, fps=30, start=i-1, duration=1))
    Image.new("RGB", (4600, 700), "darkgreen").save(source / "panorama.png")
    (source / "chapters.json").write_text(json.dumps(chapters))
    (source / "SHA256SUMS").write_text("".join(
        f"{sha(p)}  {p.name}\n" for p in sorted(source.iterdir())))
    (source / "private.log").write_text("exclude")
    report = build(source, stage)
    check(report["chapters_digest_verified"], "chapter digest was not checked")
    verify(stage)
    (source / "return.jpg").write_bytes(b"corrupt")
    bad = work / "bad"
    bad.mkdir()
    try:
        build(source, bad)
    except ValueError as err:
        check("digest mismatch" in str(err), str(err))
    else:
        raise AssertionError("should reject modified assets")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, nargs="?")
    opts = parser.parse_args()
    if opts.directory:
        verify(opts.directory)
    else:
        with TemporaryDirectory() as folder:
            synthetic(Path(folder))
    print("PASS: local links, player selection, gesture model, orientation and file allowlist")

"""Static checks for the M8.4 page. Pass the directory built with build.py."""
from collections import Counter
from html.parser import HTMLParser
from pathlib import Path
from subprocess import run
import sys

from build import load


class Audit(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids = Counter()
        self.links = set()
        self.tags = Counter()
        self.polygons = {}
        self.doors = []
        self.options = {}
        self.shape = None
        self.js = ""
        self.script = False

    def handle_starttag(self, tag, attrs):
        attr = dict(attrs)
        self.tags[tag] += 1
        if "id" in attr:
            self.ids[attr["id"]] += 1
        if tag == "a":
            ref = attr["href"]
            assert ref.startswith("#") or ref == "../herd-dawn/panorama.png", ref
            if ref.startswith("#"):
                self.links.add(ref[1:])
            if attr.get("class") == "shape":
                self.shape = ref[1:]
        if tag == "polygon":
            self.polygons[self.shape] = [[float(n) for n in point.split(",")] for point in attr["points"].split()]
        if tag == "line":
            self.doors.append((attr["class"], [[float(attr[f"x{i}"]), float(attr[f"y{i}"])] for i in (1, 2)]))
        if tag == "option":
            self.options[attr["value"]] = attr["data-ids"].split()
        if "src" in attr:
            assert tag == "img" and attr["src"] == "../herd-dawn/panorama.png"
        if tag == "script":
            self.script = True

    def handle_data(self, data):
        if self.script:
            self.js += data

    def handle_endtag(self, tag):
        if tag == "script":
            self.script = False


def check(directory):
    world = load()
    page = Audit()
    page.feed((directory / "index.html").read_text(encoding="utf-8"))
    page.close()
    assert not page.links - page.ids.keys(), page.links - page.ids.keys()
    assert all(count == 1 for count in page.ids.values())
    assert {"map", "rooms", "journey", "ecology", "decisions", "assets"} <= page.links
    assert page.tags["polygon"] == 22 and page.polygons == {r["id"]: r["outline"] for r in world["rooms"]}
    assert page.doors == [("gated" if d["gate"] else "port", d["p"]) for d in world["doors"]]
    assert page.tags["li"] == 53  # 23 two-sided internal edges + 7 external.
    assert page.tags["option"] == 2 * len(page.options)
    assert page.options["all"] == list(page.polygons)
    kinds = [rid for key, ids in page.options.items() if key.startswith("type-") for rid in ids]
    assert sorted(kinds) == page.options["all"]
    assert all(ids and set(ids) <= page.polygons.keys() for ids in page.options.values())
    assert page.js
    run(["node", Path(__file__).with_suffix(".js"), directory / "index.html"], check=True)
    print(f"V45 · 22 outlines, 30 openings, 53 door entries, {len(page.options)} filters, "
          f"{len(page.links)} destinations and embedded JS OK")


if __name__ == "__main__":
    check(Path(sys.argv[1]))

"""Static checks for the M8.4R page. Pass the directory built with build.py."""
from collections import Counter
from html.parser import HTMLParser
from html import unescape
import re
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
        self.crossed = set()

    def handle_starttag(self, tag, attrs):
        attr = dict(attrs)
        self.tags[tag] += 1
        if "id" in attr:
            self.ids[attr["id"]] += 1
        if "href" in attr:
            ref = attr["href"]
            assert ref.startswith("#"), ref
            self.links.add(ref[1:])
            if attr.get("class") == "shape":
                self.shape = ref[1:]
        if tag == "polygon":
            self.polygons[self.shape] = [[float(n) for n in point.split(",")] for point in attr["points"].split()]
        if tag == "line":
            self.doors.append((attr["class"], [[float(attr[f"x{i}"]), float(attr[f"y{i}"])] for i in (1, 2)]))
        if tag == "option" and "data-ids" in attr:
            self.options[attr["value"]] = attr["data-ids"].split()
        assert not {"src", "srcset", "action", "poster"}.intersection(attr)
        if "data-edges" in attr:
            self.crossed.update(attr["data-edges"].split())
        if "id" in attr and attr["id"].startswith("facts-"):
            assert tag == "details" and "open" not in attr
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
    html = (directory / "index.html").read_text(encoding="utf-8")
    assert "M8.4R" in html and not re.search(r"[ \t]+$", html, re.M)
    source = unescape(html)
    for r in world["rooms"] + world["external"]:
        assert r["name"] not in source, r["id"]
    for marker in ("../", "asset-", "inventory", "panorama", "herd-dawn", "production/", "docs/",
                   "驮甲", "角兽", "红鸟", "鹰鸟", "晾架", "驮队", "晒被", "asset_", "@import", "url(http"):
        assert marker not in source, marker
    page.feed(html)
    page.close()
    assert not page.links - page.ids.keys(), page.links - page.ids.keys()
    assert all(count == 1 for count in page.ids.values())
    assert {"map", "rooms", "journey", "style", "decisions", "P11"} <= page.links
    assert all("facts-" + r["id"] in page.ids for r in world["rooms"])
    assert page.crossed == {door["id"] for door in world["doors"]}
    assert page.tags["script"] == 1 and page.tags["style"] == 1
    assert not any(page.tags[tag] for tag in ("img", "iframe", "form", "link", "object"))
    assert page.tags["polygon"] == 22 and page.polygons == {r["id"]: r["outline"] for r in world["rooms"]}
    assert page.doors == [("gated" if d["gate"] else "port", d["p"]) for d in world["doors"]]
    assert page.tags["li"] == 53  # 23 two-sided internal edges + 7 external.
    assert page.tags["option"] == 2 * len(page.options) + 1 + sum(k.startswith("route-") for k in page.options)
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

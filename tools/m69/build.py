"""Build the self-contained V45 review and the matching standalone downloads."""
import hashlib
import json
from pathlib import Path
import re
import sys
from xml.etree import ElementTree as ET

import source

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / "build/m69"
sys.path.insert(0, str(ROOT))
from tools.m6.build import render_png  # shared librsvg wrapper only


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def validate(world, rooms, region, svg):
    root = ET.fromstring(svg)
    ids = [el.get("id") for el in root.iter() if el.get("id")]
    if len(ids) != len(set(ids)):
        raise ValueError("Duplicate SVG id")
    for el in root.iter():
        if el.tag.split("}")[-1] in ("script", "foreignObject") or any(
            k.startswith("on") or (k.endswith("href") and not v.startswith("#"))
            for k, v in el.attrib.items()
        ):
            raise ValueError("Unexpected SVG dependency or script")
    inside = {r["id"] for r in world["rooms"]}
    all_ids = inside | {r["id"] for r in world["external"]}
    if {r["id"] for r in rooms} != inside or len(rooms) != len(inside):
        raise ValueError("Room notes must cover the plains exactly once")
    required = {"room-" + i for i in all_ids} | {"door-" + e["id"] for e in world["doors"]}
    if missing := required.difference(ids):
        raise ValueError(f"Missing on map: {sorted(missing)}")
    edges = {frozenset((e["a"], e["b"])) for e in world["doors"]}
    for r in region["routes"] + [{"id": "pilot", "path": region["pilot"]}]:
        path = r["path"]
        if not path or any(frozenset(pair) not in edges for pair in zip(path, path[1:])):
            raise ValueError(f"Unconnected stops in {r['id']}")
        if "notes" in r and len(r["notes"]) != len(path):
            raise ValueError(f"Missing notes in {r['id']}")
    if not region["routes"] or not inside.issuperset(region["pilot"]):
        raise ValueError("Check routes and proposed scope")
    return [float(x) for x in re.split(r"[,\s]+", root.attrib["viewBox"].strip())]


def package(output=OUT):
    files = {}

    def read(path):
        raw = path.read_bytes()
        files[str(path.relative_to(ROOT))] = sha(raw)
        return raw.decode("utf-8")

    world = source.load()
    rooms = json.loads(read(HERE / "data/rooms.json"))
    region = json.loads(read(HERE / "data/region.json"))
    task = read(ROOT / "docs/project/worklines/plains_m69/world-agent.md")
    example = read(HERE / "data/handoff.json")
    if not task.strip() or not isinstance(json.loads(example), dict):
        raise ValueError("Expected task and JSON example")
    svg = read(HERE / "world.svg")
    view = validate(world, rooms, region, svg)
    data = dict(world=world, rooms=rooms, region=region, task=task, example=example)
    parts = {
        "CSS": read(HERE / "style.css"), "JS": read(HERE / "app.js"),
        "SVG": svg[svg.index("<svg"):svg.rindex("</svg>") + 6],
        "DATA": json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c"),
    }
    html = re.sub(r"<!--@(CSS|JS|SVG|DATA)-->", lambda m: parts[m[1]], read(HERE / "index.html"))
    dist = output / "dist"
    dist.mkdir(parents=True, exist_ok=True)
    pages = {"index.html": html, "world.svg": svg, "world-agent.txt": task, "handoff.json": example}
    for name, value in pages.items():
        (dist / name).write_bytes(value.encode())
    render_png(dist / "world.svg", dist / "map.png", view)
    built = {f"dist/{name}": sha((dist / name).read_bytes()) for name in [*pages, "map.png"]}
    for path in (HERE / "source.py", HERE / "build.py", ROOT / "tools/m6/build.py"):
        read(path)
    report = dict(source=files, world_sha256=world["sha"],
                  extracted_sha256=sha(json.dumps(world, sort_keys=True).encode()), built=built)
    (output / "bundle.json").write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(built))


if __name__ == "__main__":
    package()

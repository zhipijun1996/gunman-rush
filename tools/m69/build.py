"""Build the self-contained V45 review and the matching standalone downloads."""
import hashlib
from html import escape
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


def task_page(task, example):
    """Serve the brief even if scripts or the text viewer in a chat app are unavailable."""
    def heading(m):
        level = len(m[1])
        return f'<h{level}>{m[2]}</h{level}>'

    copy = re.sub(r"^(#{1,2}) (.+)$", heading, escape(task), flags=re.M)
    copy = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", copy)
    data = json.dumps(task, ensure_ascii=False).replace("<", "\\u003c")
    return """<!doctype html>
<html lang="zh-Hans">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>世界设计任务书 · 失序之钟</title>
<style>
*{box-sizing:border-box}
body{margin:auto;padding:0 5% 4em;max-width:52rem;color:#163743;background:#fffaf0;font:16px/1.8 system-ui,sans-serif}
nav,header{display:flex;align-items:center;gap:.5em;flex-wrap:wrap}
nav{padding:1em 0;justify-content:space-between}
header{position:sticky;top:0;background:#fffaf0;border-bottom:1px solid #d4d9cb;padding:.6em 0}
button,a{color:#166367;font:600 15px system-ui,sans-serif;min-height:44px;display:inline-flex;align-items:center}
button{border:none;background:#18595f;color:#fffaf0;padding:0 .8em;border-radius:.6em}
header a{padding:0 .2em}
#status{width:100%;font-size:14px}
#status:empty,textarea[hidden]{display:none}
article,pre{white-space:pre-wrap;overflow-wrap:anywhere}
h1,h2{display:inline;line-height:1.45;font-size:1.5em}
h2{color:#166367;font-size:1.17em}
summary{cursor:pointer;font-weight:bold;padding:1em 0}
details,pre{background:#edf3ea;padding:0 1em;border-radius:.8em}
textarea{font:inherit;width:100%;height:12em}
</style>
</head>
<body>
<nav><a href="./">← 风铃平原图志</a><a href="#example">查看交接示例 ↓</a></nav>
<header>
<button id="copy">复制全文</button>
<a href="world-agent.txt" download="world-agent.txt">下载 TXT</a>
<a href="handoff.json" download="handoff.json">下载示例</a>
<div role="status" id="status"></div>
</header>
<textarea hidden readonly aria-label="任务书原文"></textarea>
<article>""" + copy + """</article>
<details id="example" style="scroll-margin-top:10em"><summary>交接示例 · handoff.json</summary><pre>""" + escape(example) + """</pre></details>
<script id="source" type="application/json">""" + data + """</script>
<script>
const task=JSON.parse(document.getElementById("source").textContent);
const field=document.querySelector("textarea");
document.querySelector('a[href="#example"]').onclick=()=>{document.getElementById("example").open=true};
document.getElementById("copy").onclick=async()=>{
  const message=document.getElementById("status");
  try {
    await navigator.clipboard.writeText(task);
    field.hidden=true;
    message.textContent="已复制任务书全文，可粘贴到另一会话。";
  } catch {
    field.hidden=false;
    field.value=task;
    field.focus();
    field.select();
    field.setSelectionRange(0,task.length);
    message.textContent="已选中全文，请长按复制。";
  }
};
</script>
</body>
</html>
"""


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
    pages = {"index.html": html, "world.svg": svg, "world-agent.txt": "\ufeff" + task,
             "world-agent.html": task_page(task, example), "handoff.json": example}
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

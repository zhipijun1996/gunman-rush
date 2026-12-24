#!/usr/bin/env python3
"""Build /repick/ from the public handoff, with hashes outside dist/."""
import argparse
from hashlib import sha256
from html import escape
import json
from pathlib import Path
import re
import sys

from lxml import etree

HERE = Path(__file__).resolve().parent
TITLE = "风铃平原 · P11 重选"
VERSIONS = {"original": "采用原案", "revision": "采用二创", "revise": "需修改", "reject": "退回"}
DRAWINGS = {"original": "原案", "revision": "二创"}
FIELDS = "code source rationale brief original revision verdict comparison audit version".split()


def require(test, message):
    if not test:
        raise ValueError(message)


def check_svg(data):
    root = etree.fromstring(data, etree.XMLParser(no_network=True, resolve_entities=False))
    require(root.tag == "{http://www.w3.org/2000/svg}svg", "Expected SVG")
    require(list(map(float, re.split(r"[\s,]+", root.get("viewBox", "").strip()))) ==
            [0, 0, 3400, 1175], "Unexpected drawing coordinates")
    require(not root.getroottree().docinfo.doctype and not root.xpath("//processing-instruction()"),
            "Unexpected SVG doctype or processing instruction")
    for el in root.iter():
        if not isinstance(el.tag, str):
            continue
        name = etree.QName(el).localname.lower()
        require(name not in {"script", "foreignobject", "iframe", "set", "discard", "handler"}
                and not name.startswith("animate"), "Expected static SVG")
        for attr, value in el.attrib.items():
            key = etree.QName(attr).localname.lower()
            require(not key.startswith("on") and key not in {"base", "src"}
                    and (key != "href" or value.startswith("#")), "Nonlocal reference or event")
        for value in [el.text if name == "style" else "", *el.attrib.values()]:
            require(not re.search(r"""@import|url\(\s*['"]?[^\s'"#]""", value or "", re.I),
                    "External SVG resource")


def render(report, css, js):
    data = {k: escape(report[k]) for k in FIELDS}

    def note(field, title):
        return f'<div><h3>{title}</h3><p>{data[field]}</p></div>'

    def figure(key, label):
        return f'''<figure><figcaption>{label}<span>点图放大 ↗</span></figcaption>
<a href="{key}.svg" data-id="{key}" aria-label="放大{label}整图">
<img src="{key}.svg" alt="{label}草图"></a></figure>'''

    return f'''<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="referrer" content="no-referrer">
<title>{TITLE}</title><style>{css}</style></head>
<body>
<header>
<nav><a href="../panel/#cases">← 六案取舍</a><a href="#decision">总监结论 ↓</a></nav>
<h1>{TITLE}</h1>
<div>总监 {data["code"]}　·　{data["source"]}</div>
</header>
<main>
<section id="compare">
<h2>整房对照<span>设计草图 · 非实机</span></h2>
<div class="pair">{''.join(figure(*item) for item in DRAWINGS.items())}</div>
<div id="preview" hidden>
<button id="start">从右口查看 800 × 450 视域</button>
<span>静态裁切 · 拖动查看 · 同位置切换</span>
</div>
</section>
<section id="decision">
<h2>总监结论<strong>{VERSIONS[data["version"]]}</strong></h2>
<p>{data["verdict"]}</p>
{note("comparison", "原案与二创对照")}
{note("audit", "独立评审")}
</section>
<section><h2>重选与二创</h2>
{note("rationale", "总监重选思路")}
{note("brief", "二创提问")}
<div class="pair">{note("original", "原案玩法")}{note("revision", "二创玩法")}</div>
</section>
<nav><a href="#compare">↑ 回到整房对照</a><a href="#decision">总监结论 ↑</a></nav>
</main>
<dialog aria-label="草图对照">
<div id="reader">
<div class="bar"><button id="close">返回</button>
<div class="switch">{''.join(f'<button id="{key}">{label}</button>' for key, label in DRAWINGS.items())}</div>
<a id="raw" target="_blank" rel="noopener">原图 ↗</a></div>
<div id="stage"><div id="view" tabindex="0" aria-label="拖动或用方向键移动视野">
<img id="sheet" alt="" draggable="false"></div></div>
<output id="hint"></output>
<div class="bar"><button id="fit">整图</button>
<div class="switch"><button id="less" aria-label="缩小">−</button>
<button id="more" aria-label="放大">＋</button></div>
<button id="crop">右口 800 × 450</button></div>
</div></dialog>
<script>{js}</script></body></html>'''


def hashes(files):
    return {name: sha256(value).hexdigest() for name, value in files.items()}


def build(source, output):
    require(not output.exists(), f"Output already exists: {output}")
    drawings = [key + ".svg" for key in DRAWINGS]
    names = [*drawings, "report.json"]
    require({p.name for p in source.iterdir()} == set(names), "Unexpected or missing files")
    require(all((source / n).is_file() and not (source / n).is_symlink() for n in names),
            "Expected plain files")
    inputs = {n: (source / n).read_bytes() for n in names}
    for name in drawings:
        check_svg(inputs[name])
    report = json.loads(inputs["report.json"].decode())
    require(isinstance(report, dict) and set(report) == set(FIELDS)
            and all(isinstance(v, str) and v.strip() for v in report.values()), "Invalid report")
    require(report["version"] in VERSIONS, "Invalid decision")
    tool = {n: (HERE / n).read_bytes() for n in ("pack.py", "screen.css", "viewer.js")}
    html = render(report, tool["screen.css"].decode(), tool["viewer.js"].decode())
    dest = output / "dist" / "repick"
    dest.mkdir(parents=True)
    for name in drawings:
        (dest / name).write_bytes(inputs[name])
    (dest / "index.html").write_text(html, encoding="utf-8")
    manifest = {
        "command": [sys.executable, *sys.argv],
        "tool_sha256": hashes(tool),
        "inputs_sha256": hashes(inputs),
        "outputs_sha256": hashes({p.name: p.read_bytes() for p in sorted(dest.iterdir())}),
    }
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(dest / "index.html", manifest["outputs_sha256"]["index.html"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.source, args.output)

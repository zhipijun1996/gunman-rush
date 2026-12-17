#!/usr/bin/env python3
"""Build a static six-proposal reading page from the public handoff only."""
import argparse
import hashlib
from html import escape
import json
import math
from pathlib import Path
import re
import sys

from lxml import etree

HERE = Path(__file__).resolve().parent
CODES = [f"{n:02}" for n in range(1, 7)]
VERSIONS = {"original": "采用原案", "revision": "采用二创", "reject": "退回", "revise": "需修改"}
TITLE = "风铃平原 P11 六案评议"


def require(test, message):
    if not test:
        raise ValueError(message)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def drawing_ratio(data):
    root = etree.fromstring(data, etree.XMLParser(no_network=True, resolve_entities=False))
    require(root.tag == "{http://www.w3.org/2000/svg}svg", "Expected SVG")
    require(not root.getroottree().docinfo.doctype and not root.xpath("//processing-instruction()"),
            "Unexpected SVG doctype or processing instruction")
    for el in root.iter():
        if not isinstance(el.tag, str):
            continue
        name = etree.QName(el).localname.lower()
        require(name not in {"script", "foreignobject", "iframe", "set", "discard", "handler"}
                and not name.startswith("animate"), "Expected a static drawing")
        for attr, value in el.attrib.items():
            key = etree.QName(attr).localname.lower()
            require(not key.startswith("on") and key not in {"base", "src"}
                    and (key != "href" or value.startswith("#")), "Nonlocal reference or event")
        for value in [el.text if name == "style" else "", *el.attrib.values()]:
            require(not re.search(r"""@import|url\(\s*['"]?[^\s'"#]""", value or "", re.I),
                    "External SVG resource")
    if root.get("viewBox"):
        _, _, w, h = map(float, re.split(r"[\s,]+", root.get("viewBox").strip()))
    else:
        w, h = [float(root.get(key, "").removesuffix("px")) for key in ("width", "height")]
    require(all(math.isfinite(x) and x > 0 for x in (w, h, w / h)), "Bad SVG bounds")
    return w / h


def validate(report, has_revision):
    def check(row, required, optional=()):
        for key in [*required, *optional]:
            require(isinstance(row.get(key), str) and (row[key].strip() or key in optional),
                    f"Expected text for {key}")

    check(report, ["verdict", "version"], ["base", "core", "brief", "response", "revision"])
    require(report["version"] in VERSIONS, "Unknown version")
    require(report["base"] in CODES or
            (not report["base"] and report["version"] in {"reject", "revise"} and not has_revision),
            "Missing or invalid base")
    require(report["version"] != "revision" or has_revision, "Missing revision.svg")
    cards = report["cards"]
    require([row["code"] for row in cards] == CODES, "Expected 01 to 06 in order")
    for row in cards:
        check(row, ["source", "first", "play", "reading", "decision"])


def paragraph(text):
    return f"<p>{escape(text)}</p>"


def render(report, ratios, css, script):
    base, version = report["base"], report["version"]
    cards = {card["code"]: card for card in report["cards"]}
    has_revision = "revision" in ratios

    def label(code):
        src = escape(cards[base if code == "revision" else code]["source"])
        if code == "revision":
            return f"二创 · 基于总监 {base}（{src}）"
        return f"总监 {code} · {src}"

    def picture(code):
        return f'''<a class="art" data-id="{code}" data-ratio="{ratios[code]}" href="{code}.svg"
            aria-label="放大查看{label(code)}">
            <img src="{code}.svg" alt="{label(code)}" style="aspect-ratio:{ratios[code]}">
            </a>'''

    def figure(code, title):
        return f'''<figure><figcaption><strong>{title}</strong>{label(code) if code != "revision" else f"基于总监 {base}"}
            <span>点图放大</span></figcaption>{picture(code)}</figure>'''

    hero = ""
    if base:
        hero = figure(base, "原案")
    if has_revision:
        hero += figure("revision", "二创")
    text = "".join(f"<div><h3>{title}</h3>{paragraph(report[field])}</div>"
                   for field, title in [("core", "核心承诺"), ("brief", "二创提问"),
                                        ("revision", "二创玩法"), ("response", "新旧对照")]
                   if report[field].strip())
    section = "原案与二创" if has_revision or report["revision"] else "原案"
    compare = f'''<section id="compare"><h2>{section}</h2>
          <div class="pair">{hero}</div><div class="notes">{text}</div></section>''' if hero or text else ""
    jump = f'<a href="#compare">{section}</a>' if compare else ""
    links = "".join(f'<a href="#case-{key}" aria-label="{label(key)}">{key}</a>' for key in cards)
    entries = []
    for code, item in cards.items():
        entries.append(f'''<article id="case-{code}">
        <div class="drawing"><h3>总监 {code} <span>{escape(item["source"])}</span></h3>
        {picture(code)}</div>
        <div class="copy"><h4>取舍</h4>{paragraph(item["decision"])}
        <div class="readings"><h4>初读</h4>{paragraph(item["first"])}
        <details><summary>作者原玩法</summary>{paragraph(item["play"])}</details>
        <h4>读后判断</h4>{paragraph(item["reading"])}</div></div></article>''')
    selected = f"<span>{label(base)}</span>" if base else ""
    return f'''<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="referrer" content="no-referrer">
<title>{TITLE}</title><style>{css}</style></head>
<body>
<header><h1>{TITLE}</h1><div>图文初稿 · 非实机<span>← 首访从右向左</span></div></header>
<nav aria-label="章节"><a href="#result">最终判断</a>{jump}<a href="#cases">六案取舍</a></nav>
<main>
<section id="result"><h2>{VERSIONS[version]}{selected}</h2>{paragraph(report["verdict"])}</section>
{compare}
<section id="cases">
<h2>六案取舍<button id="short" aria-pressed="false" hidden>只看取舍</button></h2>
<div class="links">{links}</div>
{"".join(entries)}
</section>
<a class="back" href="#result">↑ 回到最终判断</a>
</main>
<dialog aria-label="整图查看" data-base="{base}">
<div id="reader">
<div class="bar"><button id="close">返回</button>
<button id="prev" aria-label="上一张">‹</button><output id="number"></output>
<button id="next" aria-label="下一张">›</button><button id="full">全屏</button></div>
<div id="view"><img id="sheet" alt="" draggable="false"></div>
<div class="tools">
<div class="zoom"><button id="less" aria-label="缩小">−</button>
<button id="fit" aria-label="恢复整图">100%</button><button id="more" aria-label="放大">＋</button></div>
<button id="swap" hidden></button><a id="raw" target="_blank" rel="noopener">原图 ↗</a></div>
<button id="exit" hidden>退出全屏</button>
</div>
</dialog>
<script>{script}</script></body></html>
'''


def build(source, output):
    require(not output.exists(), f"Output already exists: {output}")
    names = [*CODES]
    if (source / "revision.svg").exists():
        names.append("revision")
    inputs = {"report.json", *(f"{key}.svg" for key in names)}
    require({file.name for file in source.iterdir()} == inputs, "Unexpected or missing public files")
    require(all(not (source / name).is_symlink() for name in inputs), "Unexpected symlink")
    data = {name: (source / name).read_bytes() for name in sorted(inputs)}
    report = json.loads(data["report.json"].decode())
    validate(report, "revision" in names)
    ratios = {key: drawing_ratio(data[key + ".svg"]) for key in names}
    tool = {name: (HERE / name).read_bytes() for name in ("pack.py", "screen.css", "viewer.js")}
    page = render(report, ratios, tool["screen.css"].decode(), tool["viewer.js"].decode())
    dest = output / "dist" / "panel"
    dest.mkdir(parents=True)
    for name in names:
        (dest / (name + ".svg")).write_bytes(data[name + ".svg"])
    (dest / "index.html").write_text(page, encoding="utf-8")
    manifest = {
        "command": [sys.executable, *sys.argv],
        "tool_sha256": {k: digest(v) for k, v in tool.items()},
        "inputs_sha256": {k: digest(v) for k, v in data.items()},
        "outputs_sha256": {p.name: digest(p.read_bytes()) for p in sorted(dest.iterdir())},
    }
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(dest / "index.html", manifest["outputs_sha256"]["index.html"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.source, args.output)

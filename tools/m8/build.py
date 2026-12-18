"""Render the M8.4R proposal as a static fieldbook for the private review site."""
from collections import Counter
from hashlib import sha256
from html import escape as esc
from pathlib import Path
from string import Template
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1]))
from tools.m69.source import load, locked_data
from tools.m8 import region
from tools.m8.facts import duties

PALETTE = (
    "#f4d082", "#82d3cb", "#f69a88", "#9bbff1", "#c7df8a", "#dea7db",
    "#f1af64", "#a9a2ed", "#8dcc98", "#ffbad2", "#81d2f4", "#e7ddba",
    "#ffaec3", "#61bdcc", "#f3ec77", "#d5bbed", "#c7f2cf", "#faa885",
    "#a6d9eb", "#c1ba86", "#daebec", "#e4c0b5",
)


def text(value):
    return esc(value).replace("\n", "<br>")


def badge(room):
    return f'style="--tone:{room["color"]}"'


def movements():
    """Keep room-internal requirements separate from gates at the boundary."""
    tables = locked_data()[1]
    abilities = {"W": "壁攀", "H": "钩索", "D": "二段跳"}

    def requires(keys):
        return "需" + "和".join(abilities[k] for k in keys) if keys else "无需额外能力"

    notes = {}
    for room in tables["rooms"]:
        rid = room["id"]
        if room["region"] != "P":
            continue
        for z in room["zone_links"]:
            if not z["requires"] and not z.get("reverse_requires"):
                continue
            exits = [door["b"] if rid == door["a"] else door["a"] for door in tables["doors"]
                     if door.get("zone_by_room", {}).get(rid) == z["to"]]
            dest = f'通往 {"、".join(exits)} 的出口' if exits else "高处"
            note = f'房内抵达{dest}{requires(z["requires"])}，反向{requires(z.get("reverse_requires", []))}。'
            notes.setdefault(rid, []).append(note)
    return notes


def svg_map(rooms, doors):
    parts = ['<svg viewBox="13500 8850 13000 13000" xmlns="http://www.w3.org/2000/svg" '
             'role="group" aria-label="风铃平原 V45 房间与开口">']
    for rid, r in rooms.items():
        points = " ".join(f"{x},{y}" for x, y in r["outline"])
        x, y = r["anchor"]
        title = esc(f'{rid} · {r["type"]}')
        parts.append(f'<a href="#{rid}" class="shape" aria-label="{title}" {badge(r)}>'
                     f'<title>{title}</title><polygon points="{points}"/>'
                     f'<text x="{x}" y="{y}" dy=".35em">{rid[1:]}</text></a>')
    for d in doors:
        (x1, y1), (x2, y2) = d["p"]
        cls = "gated" if d["gate"] else "port"
        parts.append(f'<g data-edge="{d["id"]}"><path class="sill" d="M{x1} {y1}L{x2} {y2}"/>'
                     f'<line class="{cls}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"/></g>')
        if d["b"] not in rooms:
            dx, dy = {"左": (-750, 0), "右": (750, 0), "下": (0, 650)}[d["side_a"]]
            x, y = (x1+x2)/2 + dx, (y1+y2)/2 + dy
            parts.append(f'<text class="outside" x="{x}" y="{y}" dy=".35em">{d["b"]}</text>')
    return "".join(parts) + "</svg>"


def room_links(ids, rooms):
    def link(rid):
        if rid not in rooms:
            return f'<span>{rid} · 区外</span>'
        return f'<a href="#{rid}" {badge(rooms[rid])}>{rid}</a>'
    return '<div class="links path">' + "".join(map(link, ids)) + '</div>'


def gate_label(door):
    if door["one_way_from"]:
        return f'{door["one_way_from"]} 侧首开，之后双向'
    labels = {
        "W": "壁攀", "H": "钩索", "town_arrival": "P08 与米拉交谈",
        "heart_inspected": "Z01 调查主轴", "intro_active_skill": "P18 领取新招式",
        "encounter_P07_clear": "P07 两波连战后确认胜利",
        "encounter_P21_clear": "P21 战胜首领并确认",
        "discover_p02_low_slope": "靠近才发现入口，无实体锁",
        "discover_p04_old_road_niche": "靠近才发现入口，无实体锁",
    }
    return " 且 ".join(labels[key] for key in door["requires"]) or "门无附加条件"


def adjacent(rid, rooms, doors):
    parts = []
    for d in doors:
        if rid not in (d["a"], d["b"]):
            continue
        origin, dest = ("a", "b") if d["a"] == rid else ("b", "a")
        other = d[dest]
        target = f'<a href="#{other}">{other}</a>' if other in rooms else other + " · 区外"
        parts.append(f'<li><b>{d["side_"+origin]}口</b>{target}<small>{esc(gate_label(d))}</small></li>')
    return "".join(parts)


def card(r, rooms, doors, routes):
    rid = r["id"]
    hard = list(r["hard"])
    hold = r.get("continuity")
    if hold:
        if rid == "P07":  # Keep only the brief's additions to the two-wave commitment.
            hard = ["开战前能退，用基础动作能打完连战。"]
        hard.append(hold["hold"])
    landmark = {"P08": "小镇", "P12": "钟心塔"}.get(rid)
    basis = esc(hold["basis"]) if hold else "既定职责"
    if landmark:
        basis = f"{landmark} · {basis}"
    kept = "".join(f"<p>{text(v)}</p>" for v in hard)
    trips = "".join(f'<a href="#route-{k}">{esc(v["title"])}</a>'
                    for k, v in enumerate(routes, 1) if rid in v["path"])
    purpose = text(r["purpose"]) if r["purpose"] else '<span class="blank">留白</span>'
    return f"""
    <article id="{rid}" class="room" {badge(r)} tabindex="-1">
      <div class="room-head"><a class="number" href="#{rid}">{rid}</a>
        <h3>{esc(r["type"])}</h3><a class="locate" href="#map">看地图</a>
      </div>
      <p class="purpose">{purpose}</p>
      <details id="facts-{rid}">
        <summary>已定条件与相邻房间</summary>
        <small>外接框 {r["w"]:g} × {r["h"]:.8g} 像素</small>
        <small>按 800 × 450 估算，横向约 {r["w"]/800:.1f} 屏，纵向约 {r["h"]/450:.1f} 屏。仅示大小。</small>
        {'<aside><b>' + basis + '</b>' + kept + '</aside>' if kept else ''}
        {'<p class="condition">' + text("".join(r["moves"])) + '</p>' if r["moves"] else ''}
        <h4>相邻开口</h4>
        <p class="hint">门能开，仍要看从房内能否抵达、是否需要互动。</p>
        <ul class="doors">{adjacent(rid, rooms, doors)}</ul>
      </details>
      {'<h4>经过这里的旅程</h4><div class="links">' + trips + '</div>' if trips else ''}
      <div class="back"><a href="#rooms">选房</a><a href="#journey">看全部旅程</a></div>
    </article>"""


def render(world, proposals, plan, continuity, signature="模拟"):
    rooms = {r["id"]: {key: r[key] for key in ("id", "w", "h", "outline", "anchor")} for r in world["rooms"]}
    if [r["id"] for r in proposals] != list(rooms):
        raise ValueError("Expected P01–P22 in order")
    types = Counter(r["type"] for r in proposals)
    colors = {kind: PALETTE[k % len(PALETTE)] for k, kind in enumerate(types)}
    moves, brief = movements(), duties()
    for r in proposals:
        rid = r["id"]
        rooms[rid].update(type=r["type"], purpose=r["purpose"], color=colors[r["type"]],
                          hard=brief[rid]["hard"], moves=moves.get(rid, []))
    for item in continuity:
        for rid in item["rooms"]:
            rooms[rid]["continuity"] = item

    def essays(rows):
        return "".join(f'<article class="essay"><h4>{esc(v["title"])}</h4>'
                       f'<p>{text(v["body"])}</p></article>' for v in rows)

    questions = "".join(f'<details><summary><i>{k:02}</i>{esc(v["title"])}</summary>'
                        f'<p>{text(v["body"])}</p></details>' for k, v in enumerate(plan["questions"], 1))
    routes, jumps = [], []
    itineraries = []
    doors = {frozenset([e["a"], e["b"]]): e["id"] for e in world["doors"]}
    all_ids = " ".join(rooms)
    options = [f'<option value="all" data-ids="{all_ids}">全部房间</option>', '<optgroup label="按旅程">']
    swatches = ['<button data-key="all" aria-pressed="true">全部</button>']
    for k, v in enumerate(plan["routes"], 1):
        stops = list(dict.fromkeys(rid for rid in v["path"] if rid in rooms))
        key = f"route-{k}"
        jumps.append(f'<option value="{key}">{k:02} · {esc(v["title"])}</option>')
        edges = " ".join(doors[frozenset(pair)] for pair in zip(v["path"], v["path"][1:]))
        steps = "".join(f'<button data-stop="{rid}" {badge(rooms[rid])}>{rid}</button>' if rid in rooms
                        else f'<span>{rid}</span>' for rid in v["path"])
        itineraries.append(f'<div data-route="{key}" data-edges="{edges}" hidden>'
                           f'<p class="hint">亮起的门段在本段旅程上。按顺序点房号定位，灰字为区外站。</p>'
                           f'<div class="trail">{steps}</div><a href="#{key}">读旅程 · {esc(v["title"])}</a></div>')
        routes.append(f"""
        <article class="essay" id="{key}">
          <small>旅程 {k:02}</small><h3>{esc(v['title'])}</h3>
          {room_links(v['path'], rooms)}
          <p class="condition">{text(v['condition'])}</p>
          <p>{text(v['body'])}</p>
          <a class="on-map" data-trip="{key}" href="#map">在图上看这段旅程</a><a class="reselect" href="#journey">换一段</a>
        </article>""")
        options.append(f'<option value="{key}" data-ids="{" ".join(stops)}">{k:02} · {esc(v["title"])}</option>')
    options.append('</optgroup><optgroup label="按提案类型">')
    for k, (kind, color) in enumerate(colors.items(), 1):
        ids = " ".join(rid for rid, r in rooms.items() if r["type"] == kind)
        label = f"{esc(kind)} · {types[kind]}"
        options.append(f'<option value="type-{k}" data-ids="{ids}">{label}</option>')
        swatches.append(f'<button data-key="type-{k}" style="--tone:{color}" aria-pressed="false">{label}</button>')
    options.append('</optgroup>')
    index = "".join(f'<a href="#{rid}" {badge(r)} aria-label="{rid} {esc(r["type"])}">{rid}</a>'
                    for rid, r in rooms.items())
    cards = "".join(card(r, rooms, world["doors"], plan["routes"]) for r in rooms.values())
    page = Template((HERE / "index.html").read_text(encoding="utf-8")).substitute(
        title=text(plan["title"]), lead=text(plan["lead"]), identity=text(plan["identity"]),
        questions=questions, options="".join(options), swatches="".join(swatches), index=index,
        itineraries="".join(itineraries), signature=signature[:12],
        svg=svg_map(rooms, world["doors"]), cards=cards, art=essays(plan["art"]),
        play=essays(plan["play"]), routes="".join(routes), jumps="".join(jumps),
        style=(HERE / "style.css").read_text(encoding="utf-8"),
        script=(HERE / "app.js").read_text(encoding="utf-8"), edition="__EDITION__")
    page = "\n".join(line.rstrip(" \t") for line in page.split("\n"))
    return page.replace("__EDITION__", sha256(page.encode()).hexdigest()[:10])


def build(out):
    data, world = region.dataset(), load()
    signature = region.validate(data, world)
    if data["record"]["version"] != "M8.4R":
        raise ValueError("Expected the M8.4R dataset")
    html = render(world, data["rooms"], data["direction"], data["record"]["continuity"], signature)
    out.mkdir(parents=True, exist_ok=True)
    target = out / "index.html"
    target.write_text(html, encoding="utf-8")
    print(sha256(target.read_bytes()).hexdigest(), target)


if __name__ == "__main__":
    build(Path(sys.argv[1]))

"""Render the M8.4 proposal as a static fieldbook for the private review site."""
from collections import Counter
from hashlib import sha256
from html import escape as esc
import json
from pathlib import Path
from string import Template
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1]))
from tools.m69.source import load, locked_data
from tools.m8 import region

PALETTE = (
    "#f4d082", "#82d3cb", "#f69a88", "#9bbff1", "#c7df8a", "#dea7db",
    "#f1af64", "#a9a2ed", "#8dcc98", "#ffbad2", "#81d2f4", "#e7ddba",
    "#ffaec3", "#61bdcc", "#f3ec77", "#d5bbed", "#c7f2cf", "#faa885",
    "#a6d9eb", "#c1ba86", "#daebec", "#e4c0b5",
)
GROUPS = ("生物", "机关", "环境", "美术")


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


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
        zones = {z["id"]: z["name"] for z in room["zones"]}
        for z in room["zone_links"]:
            if not z["requires"] and not z.get("reverse_requires"):
                continue
            a, b = zones[z["from"]], zones[z["to"]]
            exits = [door["b"] if rid == door["a"] else door["a"] for door in tables["doors"]
                     if door.get("zone_by_room", {}).get(rid) == z["to"]]
            label = f'（通往{"、".join(exits)}）' if exits else ""
            note = f'从{a}到{b}{label}{requires(z["requires"])}，反向{requires(z.get("reverse_requires", []))}。'
            notes.setdefault(rid, []).append(note)
        for reward in tables["rewards"]:
            if reward["room"] == rid and reward.get("delivery_mode") == "collection" and set(reward["requires"]) & abilities.keys():
                notes.setdefault(rid, []).append(f'取{reward["display_name"]}{requires(reward["requires"])}。')
    return notes


def svg_map(rooms, doors):
    parts = ['<svg viewBox="13500 8850 13000 13000" xmlns="http://www.w3.org/2000/svg" '
             'role="group" aria-label="风铃平原 V45 房间与开口">']
    for rid, r in rooms.items():
        points = " ".join(f"{x},{y}" for x, y in r["outline"])
        x, y = r["anchor"]
        title = esc(f'{rid} {r["name"]} · {r["type"]}')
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


def room_links(ids, rooms, names, route=False):
    def link(rid):
        label = f"{rid} {esc(names[rid])}"
        if rid not in rooms:
            return f'<span>{label} · 区外</span>'
        return f'<a href="#{rid}" {badge(rooms[rid])}>{label}</a>'
    return '<div class="links' + (' path' if route else '') + '">' + "".join(map(link, ids)) + '</div>'


def adjacent(rid, rooms, doors, names):
    parts = []
    for d in doors:
        if rid not in (d["a"], d["b"]):
            continue
        origin, dest = ("a", "b") if d["a"] == rid else ("b", "a")
        other = d[dest]
        label = f"{other} {esc(names[other])}"
        target = f'<a href="#{other}">{label}</a>' if other in rooms else label + " · 区外"
        gate = esc(d["gate"] or "门无附加条件").replace("W 爬墙", "壁攀").replace("H 钩索", "钩索")
        parts.append(f'<li><b>{d["side_"+origin]}口</b><div>{target}<small>{gate}</small></div></li>')
    return "".join(parts)


def card(r, rooms, names, doors, assets, routes):
    rid = r["id"]
    hard = list(r["hard"])
    hold = r.get("continuity")
    basis = "已定 · 需要保留"
    if hold:
        basis = esc(hold["basis"])
        if rid != "P07":  # Two-wave battle already covered in the brief.
            hard.append(hold["hold"])
    kept = "".join(f"<p>{text(v)}</p>" for v in hard) or "<p>保留房形、开口和既有进度，具体体验可另提。</p>"
    seeds = "".join(f'<a href="#asset-{esc(sid)}">{esc(assets[sid]["name"])} · {assets[sid]["status"]}</a>'
                    for sid in r["seeds"])
    trips = "".join(f'<a href="#route-{k}">{esc(v["title"])}</a>'
                    for k, v in enumerate(routes, 1) if rid in v["path"])
    notes = "".join(f"<dt>{label}</dt><dd>{text(r[key])}</dd>" for label, key in (
        ("玩法提案", "play"), ("画面提案", "look"), ("来路与回访", "return"), ("留给作者", "open")))
    return f"""
    <article id="{rid}" class="room" {badge(r)} tabindex="-1">
      <div class="room-head"><a class="number" href="#{rid}">{rid}</a>
        <h3>{esc(r["name"])}</h3><a class="locate" href="#map">看地图</a>
      </div>
      <small>原名仅供定位 · 外接框 {r["w"]:g} × {r["h"]:.8g} 像素</small>
      <small>约横 {r["w"]/800:.1f} 屏、纵 {r["h"]/450:.1f} 屏（按 800 × 450 估算），仅示量级，镜头另定。</small>
      <span class="tag">{esc(r["type"])} · 提案</span>
      <p class="purpose">{text(r["purpose"])}</p>
      <aside><b>{basis}</b>{kept}</aside>
      <dl>{notes}</dl>
      {'<p class="condition">' + text(hold["test"]) + '</p>' if rid == "P11" else ''}
      {'<h4>房内到达条件</h4><p>' + text("".join(r["moves"])) + '</p>' if r["moves"] else ''}
      <h4>相邻房间与门条件</h4>
      <p class="hint">门能开，仍要看从房内能否抵达、是否需要互动。</p>
      <ul class="doors">{adjacent(rid, rooms, doors, names)}</ul>
      {'<h4>可借用的资产</h4><div class="links">' + seeds + '</div>' if seeds else ''}
      {'<h4>经过这里的旅程</h4><div class="links">' + trips + '</div>' if trips else ''}
      <div class="back"><a href="#rooms">选房</a><a href="#map">回地图</a></div>
    </article>"""


def inventory(items, link):
    groups, entries = [], []
    for k, group in enumerate(GROUPS, 1):
        rows = [row for row in items if row["group"] == group]
        if not rows:
            continue
        groups.append(f'<a href="#group-{k}">{group} · {len(rows)}</a>')
        entries.append(f'<h3 id="group-{k}" class="sub">{group}</h3>')
        for row in rows:
            entries.append(f"""
              <details id="asset-{esc(row['id'])}">
                <summary><span class="state">{esc(row['status'])}</span>{esc(row['name'])}</summary>
                <p>{text(row['fact'])}</p>
                {link(row['rooms']) if row['rooms'] else ''}
                <p><b>建议　</b>{text(row['advice'])}</p>
                <small>来源　{esc(row['source'])}</small>
              </details>""")
    return "".join(groups), "".join(entries)


def render(world, brief, proposals, plan, items, continuity, signature="模拟"):
    rooms = {r["id"]: r.copy() for r in world["rooms"]}
    names = {r["id"]: r["name"] for r in world["rooms"] + world["external"]}
    assets = {r["id"]: r for r in items}
    if any([r["id"] for r in rows] != list(rooms) for rows in (brief, proposals)):
        raise ValueError("Expected P01–P22 in order")
    types = Counter(r["type"] for r in proposals)
    colors = {kind: PALETTE[k % len(PALETTE)] for k, kind in enumerate(types)}
    moves = movements()
    for r, b in zip(proposals, brief):
        rooms[r["id"]].update(r, color=colors[r["type"]], hard=b["hard"], moves=moves.get(r["id"], []))

    for item in continuity:
        for rid in item["rooms"]:
            rooms[rid]["continuity"] = item

    def links(ids, route=False):
        return room_links(ids, rooms, names, route)

    def essays(rows):
        return "".join(f'<article class="essay"><h3>{esc(v["title"])}</h3>'
                       f'<p>{text(v["body"])}</p>{links(v["rooms"])}</article>' for v in rows)

    questions = "".join(f'<details><summary><i>{k:02}</i>{esc(v["title"])}</summary>'
                        f'<p>{text(v["body"])}</p></details>' for k, v in enumerate(plan["questions"], 1))
    routes = []
    itineraries = []
    doors = {frozenset([e["a"], e["b"]]): e["id"] for e in world["doors"]}
    all_ids = " ".join(rooms)
    options = [f'<option value="all" data-ids="{all_ids}">全部房间</option>', '<optgroup label="按旅程">']
    swatches = ['<button data-key="all" aria-pressed="true">全部</button>']
    for k, v in enumerate(plan["routes"], 1):
        stops = list(dict.fromkeys(rid for rid in v["path"] if rid in rooms))
        key = f"route-{k}"
        edges = " ".join(doors[frozenset(pair)] for pair in zip(v["path"], v["path"][1:]))
        steps = "".join(f'<button data-stop="{rid}" {badge(rooms[rid])}>{rid}</button>' if rid in rooms
                        else f'<span>{rid}</span>' for rid in v["path"])
        itineraries.append(f'<div data-route="{key}" data-edges="{edges}" hidden>'
                           f'<p class="hint">亮起的门段在本段旅程上。按顺序点房号定位，灰字为区外站。</p>'
                           f'<div class="trail">{steps}</div><a href="#{key}">读旅程 · {esc(v["title"])}</a></div>')
        routes.append(f"""
        <article class="essay" id="{key}">
          <small>旅程 {k:02}</small><h3>{esc(v['title'])}</h3>
          {links(v['path'], True)}
          <p class="condition">{text(v['condition'])}</p>
          <p>{text(v['body'])}</p>
          <a class="on-map" data-trip="{key}" href="#map">在图上看这段旅程</a>
        </article>""")
        options.append(f'<option value="{key}" data-ids="{" ".join(stops)}">{k:02} · {esc(v["title"])}</option>')
    options.append('</optgroup><optgroup label="按提案类型">')
    for k, (kind, color) in enumerate(colors.items(), 1):
        ids = " ".join(rid for rid, r in rooms.items() if r["type"] == kind)
        label = f"{esc(kind)} · {types[kind]}"
        options.append(f'<option value="type-{k}" data-ids="{ids}">{label}</option>')
        swatches.append(f'<button data-key="type-{k}" style="--tone:{color}" aria-pressed="false">{label}</button>')
    options.append('</optgroup>')
    index = "".join(f'<a href="#{rid}" {badge(r)} aria-label="{rid} {esc(r["name"])}">{rid}</a>'
                    for rid, r in rooms.items())
    cards = "".join(card(r, rooms, names, world["doors"], assets, plan["routes"]) for r in rooms.values())
    groups, entries = inventory(items, links)
    page = Template((HERE / "index.html").read_text(encoding="utf-8")).substitute(
        title=text(plan["title"]), lead=text(plan["lead"]), identity=text(plan["identity"]),
        questions=questions, options="".join(options), swatches="".join(swatches), index=index,
        itineraries="".join(itineraries), signature=signature[:12],
        svg=svg_map(rooms, world["doors"]), cards=cards, sections=essays(plan["sections"]),
        arcs=essays(plan["arcs"]), routes="".join(routes), groups=groups, inventory=entries,
        style=(HERE / "style.css").read_text(encoding="utf-8"),
        script=(HERE / "app.js").read_text(encoding="utf-8"), edition="__EDITION__")
    page = "\n".join(line.rstrip(" \t") for line in page.split("\n"))
    return page.replace("__EDITION__", sha256(page.encode()).hexdigest()[:10])


def build(out):
    data, world = region.dataset(), load()
    signature = region.validate(data, world)
    html = render(world, read(HERE.parent / "m69/data/rooms.json"),
                  data["rooms"], data["direction"], data["inventory"], data["record"]["continuity"], signature)
    out.mkdir(parents=True, exist_ok=True)
    target = out / "index.html"
    target.write_text(html, encoding="utf-8")
    print(sha256(target.read_bytes()).hexdigest(), target)


if __name__ == "__main__":
    build(Path(sys.argv[1]))

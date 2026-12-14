"""Render the mobile review map from the locked world and its real door lines."""
from html import escape
from math import floor, ceil

from production_sources import World


ROUTES = {
    "main": ("首访主线", {"P01", "P02", "P03", "P04", "P05", "P06", "P07", "P08", "P09", "P12", "P18", "P21"}),
    "roof": ("屋脊与风车回访", {"P10", "P11", "P22"}),
    "ridge": ("壁攀回访", {"P13", "P14", "P15"}),
    "branch": ("探索支路", {"P16", "P17", "P19", "P20"}),
}
CONDITIONS = {
    "encounter_P07_clear": "驿院清场",
    "encounter_P21_clear": "巡航机战胜",
    "discover_p02_low_slope": "发现田埂低坡入口",
    "discover_p04_old_road_niche": "发现旧路支龛入口",
    "intro_active_skill": "取得共鸣脉冲",
    "town_arrival": "与米拉交谈",
    "heart_inspected": "现场调查 Z01 钟心",
}


def draw_room(row, group, destination):
    polygon = row["navigation"]["polygon"]
    points = " ".join(f"{x:.3f},{y:.3f}" for x, y in polygon)
    x, y = row["navigation"]["label_anchor"]
    room = row["id"]
    label = escape(f"{room} · {row['name']}", quote=True)
    return (f'<a class="atlas-room atlas-{group}" href="#{destination}" aria-label="{label}">'
            f'<title>{label}</title><polygon points="{points}"/>'
            f'<text x="{x:.3f}" y="{y:.3f}">{escape(room)}</text></a>')


def draw_door(door):
    opening = door["door"]
    start, end, fixed = (opening[key] for key in ("start", "end", "fixed"))
    points = ((fixed, start), (fixed, end)) if opening["axis"] == "v" else ((start, fixed), (end, fixed))
    (x1, y1), (x2, y2) = points
    gated = " atlas-gated" if door["requires"] or door["unlock_flag"] else ""
    return (f'<line class="atlas-door{gated}" data-door="{door["id"]}" '
            f'x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"/>')


def connection_row(door, world, plains):
    def endpoint(room):
        label = escape(f"{room} {world.rooms[room]['name']}")
        return f'<a href="#status-{room}">{label}</a>' if room in plains else label

    conditions = [world.abilities.get(flag, CONDITIONS.get(flag, flag)) for flag in door["requires"]]
    if door["unlock_flag"]:
        conditions.append(f"从 {door['one_way_from']} 一侧开闩后双向可走")
    elif door["one_way_from"]:
        conditions.append(f"从 {door['one_way_from']} 单向通行")
    requirement = " · ".join(conditions) or "双向连接"
    description = f'<p>{escape(door["note"])}</p>' if door.get("note") else ""
    a, b = endpoint(door["a"]), endpoint(door["b"])
    return (f'<li id="connection-{door["id"]}"><strong>{door["id"]} · {a} / {b}</strong>'
            f'<p>{escape(requirement)}</p>{description}</li>')


def render(world):
    plains = {room for room, row in world.rooms.items() if row["region"] == "P"}
    routes = {room: group for group, (_, rooms) in ROUTES.items() for room in rooms}
    if set(routes) != plains:
        raise ValueError(f"地图分组与当前平原房号不一致：{sorted(set(routes) ^ plains)}")
    doors = sorted((door for door in world.data["doors"] if {door["a"], door["b"]} & plains),
                   key=lambda door: door["id"])
    frontiers = {door[end]: door["id"] for door in doors for end in ("a", "b") if door[end] not in plains}
    visible = {room: world.rooms[room] for room in sorted(plains | frontiers.keys())}
    xs, ys = zip(*(point for row in visible.values() for point in row["navigation"]["polygon"]))
    x, y = floor(min(xs) - .8), floor(min(ys) - .8)
    width, height = ceil(max(xs) + .8) - x, ceil(max(ys) + .8) - y
    room_shapes = [draw_room(row, routes.get(room, "outside"),
                             f"connection-{frontiers[room]}" if room in frontiers else f"status-{room}")
                   for room, row in visible.items()]
    legend = [f'<li class="atlas-{group}"><i></i>{title}</li>' for group, (title, _) in ROUTES.items()]
    legend.extend(['<li class="atlas-outside"><i></i>跨区接收口</li>',
                   '<li class="atlas-gate-key"><i></i>有条件的门</li>'])
    return "\n".join([
        '<section id="region-map" aria-labelledby="region-map-title">',
        '  <h2 id="region-map-title">风铃平原连接图</h2>',
        f'  <p>{escape(world.lock["content_version"])} · {len(plains)} 间房 · {len(doors)} 条门线。点房号去整房图，跨区房号可查看接收门。</p>',
        '  <label class="atlas-zoom"><input type="checkbox" id="atlas-zoom"> 放大地图</label>',
        '  <div class="atlas-scroll">',
        f'    <svg class="atlas-svg" viewBox="{x} {y} {width} {height}" xmlns="http://www.w3.org/2000/svg" aria-labelledby="atlas-title">',
        '      <title id="atlas-title">风铃平原的实际地图轮廓和门线</title>',
        *[f"      {shape}" for shape in room_shapes],
        *[f"      {draw_door(door)}" for door in doors],
        '    </svg>',
        '  </div>',
        '  <ul class="atlas-legend">' + "".join(legend) + '</ul>',
        '  <details id="connections"><summary>查看所有门线与通行条件</summary>',
        '    <ul class="atlas-connections">',
        *[f"      {connection_row(door, world, plains)}" for door in doors],
        '    </ul>',
        '  </details>',
        '</section>',
    ]) + "\n"


if __name__ == "__main__":
    print(render(World()), end="")

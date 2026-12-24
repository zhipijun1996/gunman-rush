"""Audit and project the locked V45 plains into shared layer pixels."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORLD = ROOT / "production/config/imported_world"
OUT = ROOT / "build/m69"
V45 = "e84e9d7f71b31c109122051100a830d03cff20636584060d26b7b919ec4205ac"
SCALE = 500
CONDITIONS = {
    "encounter_P07_clear": "P07 两段连战胜利",
    "discover_p02_low_slope": "靠近揭示低坡入口（无实体锁）",
    "discover_p04_old_road_niche": "靠近揭示支龛入口（无实体锁）",
    "intro_active_skill": "P18 领取共鸣脉冲",
    "town_arrival": "P08 与米拉交谈",
    "heart_inspected": "Z01 调查主轴",
    "encounter_P21_clear": "P21 巡航机胜利",
    "W": "W 爬墙",
    "H": "H 钩索",
}


def check(test, subject):
    if not test:
        raise ValueError(f"V45 atlas mismatch: {subject}")


def locked_data():
    lock = json.loads((WORLD / "current.lock.json").read_bytes())
    manifest = json.loads((WORLD / lock["manifest_path"]).read_bytes())
    raw = (WORLD / lock["content_path"]).read_bytes()
    bundle = manifest["bundle"]
    check(hashlib.sha256(raw).hexdigest() == V45 == lock["bundle_sha256"] == bundle["sha256"]
          and len(raw) == bundle["size_bytes"], "review the new version before rebuilding")
    src = json.loads(raw)
    for key in ("world_id", "content_version", "source_model_sha256", "schema_version"):
        check(lock[key] == src[key] == manifest[key], key)
    binding = json.loads((WORLD / "bindings.json").read_bytes())
    check(binding["world_id"] == src["world_id"], "bindings")
    return src["content_version"], src["data"], binding["rooms"]


def pixels(coords):
    return [round(x * SCALE, 6) for x in coords]


def translate(points, x, y):
    return [[round(x + u, 6), round(y + v, 6)] for u, v in points]


def read_room(r, status):
    c = r["authoring"]["construction"]
    for scale in (r["authoring"]["construction_scale"], c["scale"]):
        check(scale["x"] == scale["y"] == SCALE and scale["isotropic"], r["id"])
    x, y = pixels(c["local_origin_map"])
    _, _, w, h = c["bounds_world"]
    outline = translate(c["outline_world"], x, y)
    xs, ys = zip(*outline)
    check(c["map_layer"] == r["map_layer"] == "world"
          and outline == list(map(pixels, r["navigation"]["polygon"]))
          and [x, y, w, h] == pixels(r["rect"])
          and [0, 0, w, h] == c["bounds_world"]
          and [min(xs), min(ys), max(xs), max(ys)] == [x, y, round(x + w, 6), round(y + h, 6)],
          r["id"] + " outline")
    return dict(id=r["id"], name=r["name"], x=x, y=y, w=w, h=h,
                outline=outline, status=status, anchor=pixels(r["navigation"]["label_anchor"]))


def side(outline, p, axis):
    """Require a whole opening on one edge. V45 outlines wind clockwise in screen space."""
    edges = list(zip(outline, outline[1:] + outline[:1]))
    check(sum(x*v - y*u for (x, y), (u, v) in edges) > 0, "winding")
    k = {"v": 0, "h": 1}[axis]
    j = 1 - k
    for a, b in edges:
        if (a[k] == p[0][k] == p[1][k] == b[k]
                and min(a[j], b[j]) <= p[0][j] < p[1][j] <= max(a[j], b[j])):
            if axis == "v":
                return "右" if b[j] > a[j] else "左"
            return "上" if b[j] > a[j] else "下"
    raise ValueError(f"Port outside the boundary: {p}")


def endpoint(row, room, other, link, p):
    i = link["id"]
    line = link["door"]
    axis = line["axis"]
    contact, = [v for v in row["navigation"]["boundary_contacts"] if v["edge_id"] == i]
    end, = [v for v in row["authoring"]["construction"]["doors"] if v["id"] == i]
    check(contact["door"] == line and end["other_room"] == other and end["axis"] == axis
          and end["kind"] == link["connection_type"] == "physical"
          and end["zone"] == link.get("zone_by_room", {}).get(row["id"])
          and end["shared_layer_opening_world"] == p
          and translate(end["opening_world"], room["x"], room["y"]) == p
          and end["clear_span_world"] == round(SCALE * (line["end"] - line["start"]), 6),
          f"{row['id']} {i}")
    return side(room["outline"], p, axis)


def read_door(v, rooms, data):
    i, a, b = v["id"], v["a"], v["b"]
    line = v["door"]
    p = [pixels([line["fixed"], t] if line["axis"] == "v" else [t, line["fixed"]])
         for t in (line["start"], line["end"])]
    sa = endpoint(rooms[a], data[a], b, v, p)
    sb = endpoint(rooms[b], data[b], a, v, p)
    check(sa + sb in ("上下", "下上", "左右", "右左"), i)
    gate = " 且 ".join(CONDITIONS[r] for r in v["requires"])
    if v["one_way_from"]:
        check(v["one_way_from"] in (a, b) and v["unlock_flag"] and not gate, i)
        gate = f'{v["one_way_from"]} 侧首开，之后双向'
    return dict(id=i, a=a, b=b, gate=gate, p=p, side_a=sa, side_b=sb,
                requires=v["requires"], one_way_from=v["one_way_from"], unlock_flag=v["unlock_flag"])


def load():
    version, d, bindings = locked_data()
    rooms = {r["id"]: r for r in d["rooms"]}
    plains = {i for i in rooms if rooms[i]["region"] == "P"}
    links = [v for v in d["doors"] if {v["a"], v["b"]} & plains]
    ids = {v[k] for v in links for k in ("a", "b")}
    check(plains == {f"P{i:02}" for i in range(1, 23)} and len(links) == 30
          and len({v["id"] for v in links}) == 30
          and sum({v["a"], v["b"]} <= plains for v in links) == 23
          and ids - plains == {"F01", "F08", "F16", "G01", "G05", "M01", "Z01"}, "scope")
    for i in ids:
        status = "authored" if i in plains else "placeholder"
        path = "res://rooms/world/" + ("" if i in plains else "receivers/") + i + ".json"
        check(bindings[i]["status"] == status and bindings[i]["document_path"] == path, i)
    data = {i: read_room(rooms[i], bindings[i]["status"]) for i in ids}
    doors = [read_door(v, rooms, data) for v in sorted(links, key=lambda x: x["id"])]
    return dict(version=version, sha=V45, scale=SCALE, doors=doors,
                rooms=[data[i] for i in sorted(plains)], external=[data[i] for i in sorted(ids - plains)])


def ports(data):
    lines = ["# V45 共边开口（同层绝对像素，右下为正，非出生点）", "",
             "A、B 沿用锁包次序。门条件留空时另查房内动线和现场交互。区外端只绑定接收段。", "",
             "|门|A|B|门段|门条件|", "|---|---|---|---|---|"]
    for e in data["doors"]:
        lines.append("|{id}|{a}{side_a}|{b}{side_b}|{p}|{gate}|".format(**e))
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    data = load()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "base.json").write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    (OUT / "ports.md").write_text(ports(data))
    print(f"{data['version']}: 22 authored rooms, 7 receivers, 23 internal + 7 external ports, 60 ends verified")

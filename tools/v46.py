"""V46 authoring diagnostics. No gameplay rules or new room data are loaded at runtime."""
import argparse
from collections import Counter

from room_review.production_sources import ELEMENTS, read_json, resource
from room_review.world_graph import Graph, WORK, index, require

STATUS = {"plan": "仅规划", "authored": "完整房源", "placeholder": "接收段"}
MODE = {"boundary": "边界", "interaction": "交互", "pending": "未双侧绑定"}


def entities(g, room):
    return Counter(e["definition_id"] for e in g.docs.get(room, {}).get("entities", {}).values())


def node(g, name):
    return name if "/" in name else g.node(name)


def probes(g, journey):
    for p in journey["probes"]:
        start, end = [node(g, p[k]) for k in ("from", "to")]
        path = g.route(start, end, p["flags"], bound=True)
        yield p, start, end, path


def check(g, journeys):
    tests = 0
    for key, row in journeys.items():
        require(row["probes"] and row["question"] and row["falsifier"] and row["proposal"], key)
        for room, ids in row["sources"].items():
            missing = set(ids) - entities(g, room).keys()
            require(room in g.docs and not missing, f"{key} {room} 依赖改变 {missing}，请复核设计假设")
        for p, start, end, path in probes(g, row):
            actual = None if path is None else [step for step, dst in path]
            require(actual == p["via"], f"{key} {start} → {end} {p['flags']} 预期 {p['via']} 得到 {actual}")
            tests += 1
    require(tests > 0, "未登记探索路径")
    return f"V46 OK rooms={len(g.rooms)} nodes={len(g.nodes)} doors={len(g.doors)} journeys={len(journeys)} probes={tests}"


def audit(g):
    print(g.world.lock["content_version"], g.world.lock["bundle_sha256"])
    print("区域   完整房源  接收段  仅规划")
    for region in sorted({row["region"] for row in g.rooms.values()} | {"全部"}):
        count = Counter(g.status(r) for r, row in g.rooms.items() if region in ("全部", row["region"]))
        print(f"{region:4} {count['authored']:7} {count['placeholder']:7} {count['plan']:7}")
    print("设计连接", dict(Counter(d["connection_type"] for d in g.doors.values())))
    print("双侧房源", {MODE[k]: v for k, v in Counter(g.crossings.values()).items()})
    print("房内连接", sum(len(r["zone_links"]) for r in g.rooms.values()))
    print("解锁", " ".join(f"{a['room']} {a['id']} {a['name']}" for a in g.data["abilities"]))
    catalog = read_json(ELEMENTS / "index.json")
    libraries = Counter(read_json(resource(p))["library"] for p in catalog["definitions"].values())
    print("对象库", dict(libraries), "行为", len(catalog["behaviors"]))
    print("全图规划", {k: len(g.data[k]) for k in ("events", "rewards", "encounters", "enemy_groups",
          "enemy_species", "equipment", "npcs", "quests", "endings")})
    print("物种绑定", len(g.world.bindings["enemy_species"]))
    for k, v in g.policy["physical_interactions"].items():
        print(k, v)


def show_room(g, room, journeys):
    r = g.rooms[room]
    c = r["authoring"]["construction"]
    print(room, r["name"], STATUS[g.status(room)], r["role"])
    print("图纸范围", c["bounds_world"], "运行范围", g.docs.get(room, {}).get("bounds", "未制作"))
    for here in sorted(g.nodes):
        if here.split("/")[0] != room:
            continue
        print(here)
        for key, (dst, needs) in g.arcs[here].items():
            door = g.doors.get(key, {})
            mode = MODE[g.crossings[key]] if door else "房内"
            print("  →", dst, key, mode, "条件", ",".join(sorted(needs)) or "无",
                  "开闩侧 " + door["one_way_from"] if door.get("one_way_from") else "")
            s = g.openings[room].get(key)
            if s:
                print("    ", s.get("opening_world", s.get("entry_reference_world")), door["note"])
    for table in ("events", "rewards", "encounters", "enemy_groups"):
        for x in g.data[table]:
            if x["room"] == room:
                print("规划", table, x["id"], x.get("display_name", x.get("name", "")), x.get("requires", []))
    if room in g.docs:
        print("房源", g.bindings[room]["document_path"])
        print("原始实体", dict(entities(g, room)), "站点", list(g.docs[room]["sites"]))
    for key, row in journeys.items():
        if room in row["sources"] or any(room in (p[k].split("/")[0] for k in ("from", "to")) for p in row["probes"]):
            print("待实测", key, row["question"])


def show_path(start, end, flags, path):
    detail = "无路径" if path is None else start + "".join(f" —{k}→ {dst}" for k, dst in path)
    print(start, "→", end, flags, detail)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    cmd = parser.add_subparsers(required=True, dest="command")
    cmd.add_parser("check")
    cmd.add_parser("audit")
    cmd.add_parser("room").add_argument("id")
    cmd.add_parser("journey").add_argument("id", nargs="?")
    route = cmd.add_parser("route")
    route.add_argument("start")
    route.add_argument("end")
    route.add_argument("--flags", nargs="*", default=[])
    route.add_argument("--bound", action="store_true", help="只查已有房源与双侧连接，含接收段")
    args = parser.parse_args()
    g = Graph()
    journeys = index(read_json(WORK / "journeys.json"), "行程")
    if args.command == "check":
        print(check(g, journeys))
        return
    print("静态设计分析 · 不推演拾取、战斗和移动物理，不代表实机可达")
    if args.command == "audit":
        audit(g)
    elif args.command == "room":
        show_room(g, args.id, journeys)
    elif args.command == "journey":
        for k in ([args.id] if args.id else journeys):
            row = journeys[k]
            print(k, row["name"], row["question"], row["proposal"], row["falsifier"], sep="\n")
            for p, start, end, path in probes(g, row):
                show_path(start, end, p["flags"], path)
    else:
        start, end = node(g, args.start), node(g, args.end)
        print("双侧绑定范围" if args.bound else "规划范围")
        show_path(start, end, args.flags, g.route(start, end, args.flags, args.bound))


if __name__ == "__main__":
    try:
        main()
    except (KeyError, TypeError, ValueError, OSError) as error:
        raise SystemExit(f"V46 检查失败 {error}")

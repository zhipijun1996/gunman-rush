"""Exhaustive, room-level M6 contract tests. No Godot or neighboring region simulation."""
import argparse
from collections import defaultdict, deque
from copy import deepcopy
import json
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parent
PLAINS = {f"P{i:02}" for i in range(1, 23)}
FOREST = "forest_slope_return_open"
WICKET = "town_east_wicket_open"
CLEAR = "encounter_P07_clear"
WAVES = "两波已打完，待上划"  # Transient, lost on leaving P07 without swiping.
WEST, EAST = "west_ladder", "east_ladder"
TOWN = "town_arrival"
HEART = "heart_inspected"
WIN = "encounter_P21_clear"
SKILL = "intro_active_skill"
SEAMS = {
    "G01": ("P09", ""), "G05": ("P14", "W"),
    "F01": ("P05", ""), "F08": ("P01", FOREST), "F16": ("P06", "H"),
    "M01": ("P15", ""), "Z01": ("P12", ""),
}
# These interactions are optional. Even the reward in P18 can be left behind.
ACTIONS = {
    "P01": [("gun", set())],
    "P05": [(WEST, set())],
    "P11": [(EAST, set())],
    "P03": [(EAST, {WEST}), (WEST, {EAST})],  # board, ride, step on far plate
    "P08": [(TOWN, {CLEAR})],
    "Z01": [(HEART, set())],
    "P21": [(WIN, {TOWN, HEART})],
    "P18": [(SKILL, {WIN})],
    "F08": [(FOREST, set())],
    "P09": [(WICKET, set())],
}
FINISHED = frozenset(("gun", WEST, EAST, CLEAR, TOWN, HEART, WIN, SKILL))
STARTS = {
    "first": ("P01", frozenset()), "east": ("P03", frozenset({"gun"})),
    "press": ("G01", FINISHED), "forest": ("F08", FINISHED),
    "W": ("G05", FINISHED | {"W"}), "WD": ("P08", FINISHED | {"W", "D"}),
    "H": ("F16", FINISHED | {"H"}),
}


def require(test, category, detail):
    if not test:
        raise ValueError(f"{category} — {detail}")


def data(name):
    return json.loads((ROOT / "data" / f"{name}.json").read_text(encoding="utf-8"))


def records(rows, fields):
    require(len(rows) == len(PLAINS) and {r["id"] for r in rows} == PLAINS, "房间集合", fields)
    for row in rows:
        for key in fields.split():
            require(isinstance(row.get(key), str) and row[key].strip(), "空字段", (row["id"], key))


def graph(plan):
    adj = defaultdict(dict)
    known = FINISHED | {"loft", WICKET, FOREST, "W", "H", "D"}
    for edge in plan["edges"]:
        a, b, gate = edge["a"], edge["b"], edge["gate"]
        keys = {s.strip() for s in gate.split("+")} if gate else set()
        require(keys <= known and keys <= plan["gates"].keys(), "未知条件", edge)
        require({a, b} <= PLAINS | SEAMS.keys() and a != b, "端点", edge)
        require(type(edge["one"]) is bool, "方向", edge)
        for src, dst in [(a, b)] if edge["one"] else [(a, b), (b, a)]:
            require(dst not in adj[src], "重复通道", (src, dst))
            adj[src][dst] = keys
    for ext, (port, gate) in SEAMS.items():
        expected = {port: {gate} if gate else set()}
        entering = {p: exits[ext] for p, exits in adj.items() if ext in exits}
        require(adj[ext] == entering == expected, "外接缝", ext)
    return adj


def walk(adj, room, flags):
    for dst, keys in adj[room].items():
        # The return from P06 lands on the east plate even on an old save.
        # In the other direction a west-only player must ride first (see ACTIONS).
        if "loft" in keys and (room == "P06" or EAST in flags):
            keys = keys - {"loft"}
        after = flags - {WAVES}
        if (room, dst) == ("P06", "P03"):
            after = after | {EAST}
        if (room, dst) == ("P07", "P08") and WAVES in flags:
            after = after | {CLEAR}  # swipe on first crossing
        if keys <= after:
            yield dst, after


def actions(room, flags):
    if room == "P07" and "gun" in flags and not {WAVES, CLEAR} & flags:
        yield room, flags | {WAVES}
    for key, needs in ACTIONS.get(room, []):
        if key not in flags and needs <= flags:
            yield room, flags | {key}


def explore(adj, start):
    # Retain paths for witnesses. Reverse search uses movement alone so the player
    # cannot be forced to win, claim the skill or open a shortcut to get back.
    paths = {start: [start[0]]}
    queue = deque([start])
    reverse = defaultdict(set)
    while queue:
        state = queue.popleft()
        room, flags = state
        for nxt in walk(adj, room, flags):
            if nxt[1] == flags - {WAVES}:
                reverse[nxt].add(state)
            if nxt not in paths:
                swipe = ["+低台上划"] if CLEAR in nxt[1] - flags else []
                paths[nxt] = paths[state] + swipe + [nxt[0]]
                queue.append(nxt)
        for nxt in actions(room, flags):
            if nxt not in paths:
                paths[nxt] = paths[state] + ["+" + next(iter(nxt[1] - flags))]
                queue.append(nxt)
    safe = {s for s in paths if s[0] in {"P01", "P08"}}
    queue.extend(safe)
    while queue:
        for prev in reverse[queue.popleft()] - safe:
            safe.add(prev)
            queue.append(prev)
    for (room, flags), path in paths.items():
        if room != "P01":
            require("gun" in flags, "空手出发", path)
        if room == "P08":
            require(CLEAR in flags, "绕过连战", path)
        if room == "P06":
            require(EAST in flags, "绕过登岸", path)
        if room == "P18":
            require(WIN in flags, "提前领奖", path)
        if room == "P20":
            require({"W", "D"} <= flags, "提前双跃", path)
        if room == "P21":
            require({TOWN, HEART} <= flags, "提前主战", path)
        if room in {"P09", "G01", "G05"}:
            require(SKILL in flags, "提前工城", path)
        if room in {"P14", "P15", "M01"}:
            require("W" in flags, "提前矿路", path)
        if room == "P22":
            require("H" in flags, "提前选战", path)
    for state, path in paths.items():
        # F08 is itself an outside start. It can turn back into the forest.
        if state != start or state[0] != "F08":
            require(state in safe, "无法回撤", path)
    return paths


def route(adj, row):
    key, path = row["id"], row["path"]
    room, flags = STARTS[key]
    require(len(path) > 1 and path[0] == room, "路线起点", key)
    # Replay the promised actions, including the reverse order of Mira and Z01.
    for i, (a, b) in enumerate(zip(path, path[1:]), 1):
        for _, after in actions(a, flags):
            if key == "east" and a == "P08" and HEART not in flags:
                continue
            if a == "P03" and not (b == "P06" and EAST not in flags):
                continue
            flags = after
        nxt = next((f for dst, f in walk(adj, a, flags) if dst == b), None)
        require(nxt is not None, "路线门槛", (key, i, a, b, adj[a].get(b)))
        flags = nxt
    if key == "first":
        require(path[-1] == "G01" and FINISHED | {WICKET} <= flags, "首程缺步", path)
    if key == "east":
        require(path[-1] == "P21" and WEST not in flags and {EAST, TOWN, HEART} <= flags,
                "东路缺步", path)


def check(plan):
    records(plan["rooms"], "name zone role beat landmark")
    adj = graph(plan)
    first = explore(adj, STARTS["first"])
    require(("G01", FINISHED) in first, "首程断路", "G01")
    require(STARTS["east"] in first, "东路起点不可达", "P03")
    # A visit to P08 after victory alone is insufficient evidence of leaving P18.
    for before, steps in [
        ({"gun"}, ["P04", "P16", "P17", "P19", "P10"]),
        ({"gun"}, ["P11", "P10", "P03", "P02", "P01"]),
        ({"gun", EAST, WAVES}, ["P07", "P06", "P03", "P02", "P01"]),
        ({"gun", EAST, CLEAR}, ["Z01", "P12", "P13", "P08"]),
        (FINISHED - {SKILL}, ["P18", "P21", "P08"]),
    ]:
        flags = frozenset(before)
        require((steps[0], flags) in first, "缺回撤样本", steps)
        for a, b in zip(steps, steps[1:]):
            after = flags - {WAVES}
            require((b, after) in walk(adj, a, flags), "回撤断路", (a, b))
            flags = after
    seen = set(first)
    for key, start in STARTS.items():
        if key != "first":
            seen.update(explore(adj, start))
    basic = PLAINS - {"P14", "P15", "P20", "P22"} | {"F01", "G01", "Z01"}
    require({room for room, _ in first} == basic, "首程范围", basic ^ {r for r, _ in first})
    require(all(not e["one"] for e in plan["edges"]), "单向通道", "全图应可双向通行")
    # Check local conditions too. A missing W in a W+D lock or a
    # missing linked grille is otherwise invisible under normal story ordering.
    for a, b, keys in [
        ("P15", "P20", {"W", "D"}), ("P20", "P13", {"W", "D"}),
        ("P14", "P19", {"W", CLEAR}), ("P22", "P16", {"H", CLEAR}),
        ("P08", "P09", {WICKET}), ("P12", "P08", {HEART}),
        ("P05", "P03", {WEST}), ("P11", "P03", {EAST}),
        ("P03", "P06", {"loft"}), ("P18", "P09", {WIN, SKILL}),
    ]:
        require(adj[a].get(b) == adj[b].get(a) == keys, "局部门槛", (a, b))
    require(("P03", {EAST}) in walk(adj, "P06", frozenset()), "旧档回滩", "P06")
    missing = (PLAINS | SEAMS.keys()) - {room for room, _ in seen}
    require(not missing, "不可达", sorted(missing))
    require({r["id"] for r in plan["routes"]} == STARTS.keys()
            and len(plan["routes"]) == len(STARTS), "路线集合", list(STARTS))
    for row in plan["routes"]:
        route(adj, row)
    return len(first), len(seen)


def mutations(plan):
    """Only a rejection on the intended invariant counts as a caught fault."""
    def reject(test, expected):
        try:
            check(test)
        except ValueError as exc:
            if str(exc).startswith(expected + " — "):
                print("拦截", exc)
                return
            raise
        raise ValueError(f"反例漏检 — {expected}")

    test = deepcopy(plan)
    test["edges"].append(dict(a="P01", b="P08", one=False, gate="gun", via=""))
    reject(test, "绕过连战")
    for a, b, change, expected in [
        ("P01", "P02", dict(gate=""), "空手出发"),
        ("P03", "P06", dict(gate=""), "绕过登岸"),
        ("P10", "P11", dict(one=True), "无法回撤"),
        ("P08", "P21", dict(gate=TOWN), "提前主战"),
        ("P08", "P21", dict(gate=HEART), "提前主战"),
        ("P18", "P09", dict(gate=WIN), "提前工城"),
        ("P01", "F08", dict(gate=""), "外接缝"),
        ("P15", "P20", dict(gate="W"), "提前双跃"),
        ("P22", "P16", dict(gate="H"), "局部门槛"),
    ]:
        test = deepcopy(plan)
        edge = next(e for e in test["edges"] if (e["a"], e["b"]) == (a, b))
        edge.update(change)
        reject(test, expected)
    test = deepcopy(plan)
    east = next(row["path"] for row in test["routes"] if row["id"] == "east")
    east[:4] = ["P03"]  # continuous graph, but attempting the high exit from low ground
    reject(test, "路线门槛")


def assets(plan):
    rows = [row for i in (1, 2, 3) for row in data(f"rooms-{i}")]
    records(rows, "size space play choice returning art")
    ids = [el.get("id") for el in ET.parse(ROOT / "world.svg").iter() if el.get("id")]
    require(len(set(ids)) == len(ids), "SVG", "重复 id")
    wanted = {"room-" + node for node in PLAINS | SEAMS.keys()}
    wanted.update(f"edge-{i}" for i in range(len(plan["edges"])))
    found = {i for i in ids if i.startswith(("room-", "edge-"))}
    require(wanted == found, "SVG 锚点不符", sorted(wanted ^ found))
    print(f"详情 {len(rows)}，地图锚点 {len(wanted)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--plan-only", action="store_true", help="skip detail and SVG checks")
    args = parser.parse_args()
    plan = data("plan")
    first, total = check(plan)
    print(f"首程 {first}，含重访去重 {total} 状态，{len(SEAMS)} 接缝，{len(STARTS)} 路线")
    mutations(plan)
    if not args.plan_only:
        assets(plan)

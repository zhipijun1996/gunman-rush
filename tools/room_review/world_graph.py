"""Read-only spatial index. Design reachability is never a controller verdict."""
from collections import defaultdict, deque
from math import isclose

from .production_sources import ROOT, World, read_json

WORK = ROOT / "docs/project/worklines/v46"


def require(ok, detail):
    if not ok:
        raise ValueError(detail)


def index(rows, label):
    result = {row["id"]: row for row in rows}
    require(len(result) == len(rows), f"{label} ID 重复")
    return result


def same(a, b):
    return len(a) == len(b) and all(isclose(x, y, abs_tol=.01) for x, y in zip(a, b))


class Graph:
    def __init__(self, world=None):
        self.world = world or World()
        self.data = self.world.data
        self.rooms = index(self.data["rooms"], "房间")
        self.doors = index(self.data["doors"], "连接")
        self.flags = set(index(self.data["flags"], "状态"))
        self.bindings = self.world.bindings["rooms"]
        self.docs = {k: self.world.document(k) for k in self.bindings}
        self.policy = read_json(WORK / "baseline.json")
        self.openings = {}
        self.nodes = set()
        self.arcs = defaultdict(dict)
        self.crossings = {}
        self._build()

    def status(self, room):
        return self.bindings.get(room, {}).get("status", "plan")

    def node(self, room, zone=None):
        require(room in self.rooms, f"未知房间 {room}")
        zone = zone or self.rooms[room]["default_zone"]
        return f"{room}/{zone}" if zone else room

    def connect(self, key, start, end, flags):
        require(start in self.nodes and end in self.nodes and start != end,
                f"{key} 分区端点无效 {start} {end}")
        require(key not in self.arcs[start], f"{start} 重复连接 {key}")
        missing = set(flags) - self.flags
        require(not missing, f"{key} 未知条件 {missing}")
        self.arcs[start][key] = (end, frozenset(flags))

    def _build(self):
        policy = self.policy
        for k in ("content_version", "bundle_sha256"):
            require(self.world.lock[k] == policy[k], f"{k} 改变，请复核世界差异与行程后更新 V46 基线")
        for room, row in self.rooms.items():
            c = row["authoring"]["construction"]
            self.openings[room] = index(c["doors"], room)
            scale = c["scale"]
            require(scale["x"] == scale["y"] > 0 and all(
                scale[i] == row["authoring"]["construction_scale"][i] for i in "xy"), f"{room} 比例")
            zones = index(row["zones"], room)
            self.nodes.update(self.node(room, z) for z in (zones or [None]))
            require(row["default_zone"] in (zones or [None]), f"{room} 默认分区")
            for link in row["zone_links"]:
                a, b = (self.node(room, link[i]) for i in ("from", "to"))
                self.connect(link["id"], a, b, link["requires"])
                self.connect(link["id"], b, a, link["reverse_requires"])
        for key in policy["physical_interactions"]:
            require(self.doors.get(key, {}).get("connection_type") == "physical", f"{key} 交互例外过期")
        for key, door in self.doors.items():
            a, b, kind = door["a"], door["b"], door["connection_type"]
            require(kind in ("interior", "physical"), f"{key} 连接类型")
            require(door["one_way_from"] in (None, a, b) and
                    (not door["one_way_from"] or door["unlock_flag"]), f"{key} 门栓归属")
            zones = door.get("zone_by_room", {})
            require(set(zones) <= {a, b}, f"{key} 多余分区")
            require(not door.get("excludes"), f"{key} 含未处理的排除条件")
            if kind == "physical":
                require(self.rooms[a]["map_layer"] == self.rooms[b]["map_layer"], f"{key} 跨层共边")
            needs = list(door["requires"])
            if door["unlock_flag"]:
                needs.append(door["unlock_flag"])
            for src, dst in ((a, b), (b, a)):
                self.connect(key, self.node(src, zones.get(src)), self.node(dst, zones.get(dst)), needs)
                s = self.openings[src].get(key, {})
                require(s.get("kind") == kind and s.get("other_room") == dst, f"{src}/{key} 开口错接")
                if kind == "physical":
                    self.check_line(src, key, s, door["door"])
                else:
                    require(door["door"] is None and len(s["entry_reference_world"]) == 2
                            and src in door["entrances"], f"{src}/{key} 室内入口")
            self.crossings[key] = self.crossing(key, a, b, kind)
        for room, sides in self.openings.items():
            for k in sides:
                d = self.doors.get(k, {})
                require(room in (d.get("a"), d.get("b")), f"{room}/{k} 孤立开口")
        self.check_bindings()

    def check_line(self, room, key, side, door):
        c = self.rooms[room]["authoring"]["construction"]
        label = f"{room}/{key} 接缝"
        axis = side["axis"]
        require(axis in ("h", "v") and axis == door["axis"] and door["end"] > door["start"], label)
        require(len(side["opening_world"]) == len(side["shared_layer_opening_world"]) == 2, label)
        factor = c["scale"]["x"]
        for i, end in enumerate(("start", "end")):
            line = [door[end], door["fixed"]]
            if axis == "v":
                line.reverse()
            local = [(v - origin) * factor for v, origin in zip(line, c["local_origin_map"])]
            require(same(local, side["opening_world"][i]) and
                    same([v * factor for v in line], side["shared_layer_opening_world"][i]), label)

    def crossing(self, key, a, b, kind):
        if kind == "interior":
            return "interaction" if all(key in self.docs.get(r, {}).get("sites", {}) for r in (a, b)) else "pending"
        pair = [self.docs.get(r, {}).get("exits", {}).get(key) for r in (a, b)]
        require(bool(pair[0]) == bool(pair[1]), f"{key} 运行出口只接了一侧")
        if not pair[0]:
            return "pending"
        mode = key in self.policy["physical_interactions"]
        for room, gate in zip((a, b), pair):
            require(bool(gate.get("interaction")) == mode, f"{room}/{key} 意外交互方式")
            side = self.openings[room][key]
            i = int(side["axis"] == "v")
            require(gate["direction"][i] == 0 and abs(gate["direction"][1-i]) == 1,
                    f"{room}/{key} 法向")
            p, q = side["opening_world"]
            low, high, plane = p[i], q[i], p[1-i]
            if room in self.policy["compact_arenas"]:
                bounds = self.docs[room]["bounds"]
                width = high - low
                low = max(bounds[i], min(low, bounds[i] + bounds[i+2] - width))
                high = low + width
                plane = bounds[1-i] + (bounds[3-i] if gate["direction"][1-i] > 0 else 0)
            require(same(gate["span"], [low, high]) and low <= gate["point"][i] <= high and
                    same([gate["point"][1-i]], [plane]), f"{room}/{key} 实机开口偏移")
        require(pair[0]["direction"] == [-x for x in pair[1]["direction"]], f"{key} 同向出口")
        return "interaction" if mode else "boundary"

    def check_bindings(self):
        for k in self.policy["preserve_authored"]:
            require(self.status(k) == "authored", f"{k} 完整房源回退")
        for k in self.policy["preserve_at_least_receiver"]:
            require(k in self.docs, f"{k} 接收段丢失")
        for room, doc in self.docs.items():
            require(room in self.rooms and doc["room_id"] == room and doc["schema"] == 3
                    and self.status(room) in ("authored", "placeholder"), f"{room} 错误绑定")
            require(set(doc["exits"]) <= self.openings[room].keys(), f"{room} 多余运行出口")
            if self.status(room) == "authored":
                for key in self.openings[room]:
                    require(self.crossings[key] != "pending", f"{room}/{key} 未接通")
            arena = self.policy["compact_arenas"].get(room)
            if arena:
                site = doc["sites"][arena]
                require(site["arena"]["whole_room"] and same(site["boss"]["bounds"], doc["bounds"]),
                        f"{room} 非独立竞技场")
            else:
                c = self.rooms[room]["authoring"]["construction"]
                require(same(doc["bounds"], c["bounds_world"]), f"{room} 实机与图纸边界不符")

    def route(self, start, end, flags=(), bound=False):
        """Shortest path with fixed facts. No implicit pickups, combat or shortcuts."""
        require(start in self.nodes and end in self.nodes, f"未知分区 {start} 或 {end}")
        require(not set(flags) - self.flags, f"未知状态 {set(flags) - self.flags}")
        seen, queue = {start}, deque([(start, [])])
        while queue:
            here, path = queue.popleft()
            if bound and here.split("/")[0] not in self.docs:
                continue
            if here == end:
                return path
            for key, (dst, needs) in self.arcs[here].items():
                if dst in seen or not needs.issubset(flags):
                    continue
                if bound and self.crossings.get(key) == "pending":
                    continue
                seen.add(dst)
                queue.append((dst, path + [(key, dst)]))
        return None

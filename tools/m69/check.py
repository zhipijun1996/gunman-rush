"""Independent V45 atlas audit. Run with python3 tools/m69/check.py."""
import json
import xml.etree.ElementTree as ET
from copy import deepcopy
from decimal import Decimal
from hashlib import sha256
from pathlib import Path

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parents[1] / "production/config/imported_world"
V45 = "e84e9d7f71b31c109122051100a830d03cff20636584060d26b7b919ec4205ac"
NS = "{http://www.w3.org/2000/svg}"


def check(condition, issue):
    if not condition:
        raise ValueError(issue)


def load():
    lock = json.loads((SOURCE / "current.lock.json").read_bytes())
    blob = (SOURCE / lock["content_path"]).read_bytes()
    check(sha256(blob).hexdigest() == lock["bundle_sha256"] == V45, "recheck release")
    world = json.loads(blob, parse_float=Decimal)
    check(world["content_version"] == lock["content_version"] == "world-room-model-45", "version")
    return world["data"]


def index(rows):
    entries = {row["id"]: row for row in rows}
    check(len(rows) == len(entries), "duplicate id")
    return entries


data = load()
rooms = index(data["rooms"])
local = {k for k, r in rooms.items() if r["region"] == "P"}
doors = {k: d for k, d in index(data["doors"]).items() if {d["a"], d["b"]} & local}
adjacent = {frozenset((d["a"], d["b"])): d for d in doors.values()}
shown = set().union(*adjacent)
outside = shown - local
internal = sum(pair <= local for pair in adjacent)
check((len(local), internal, len(doors), len(adjacent), len(outside)) == (22, 23, 30, 30, 7),
      "scope")
check(index(json.loads((HERE / "data/rooms.json").read_bytes())).keys() == local, "room cards")


def absolute(points, origin):
    return [[x + origin[0] * 500, y + origin[1] * 500] for x, y in points]


def geometry(svg, source_rooms=rooms):
    x, y, w, h = map(Decimal, svg.attrib["viewBox"].split())
    check(w * Decimal(svg.get("height")) == h * Decimal(svg.get("width")), "scale")
    groups = {}
    for el in svg.iter():
        key = el.get("id", "")
        if key.startswith(("room-", "door-")):
            check(el in svg and el.tag == NS + "g" and key not in groups, key)
            groups[key] = el
    check(groups.keys() == {"room-" + r for r in shown} | {"door-" + d for d in doors}, "SVG ids")

    def shape(key, tag, name):
        g = groups[key]
        matches = [e for e in g if e.tag == NS + tag and name in e.get("class", "").split()]
        check(len(matches) == 1, key + " " + name)
        check(all("transform" not in el.attrib for el in (svg, g, matches[0])), key + " transform")
        return matches[0]

    outlines = {}
    for key in sorted(shown):
        r = source_rooms[key]
        a = r["authoring"]
        c = a["construction"]
        check(r["map_layer"] == c["map_layer"] == "world", key + " layer")
        check(a["construction_scale"]["x"] == a["construction_scale"]["y"] == 500, key)
        polygon = [[i * 500, j * 500] for i, j in r["navigation"]["polygon"]]
        check(absolute(c["outline_world"], c["local_origin_map"]) == polygon, key + " local")
        check(all(x <= i <= x + w and y <= j <= y + h for i, j in polygon), key + " clipped")
        g = groups["room-" + key]
        check(("outer" in g.get("class").split()) == (key in outside), key + " region")
        check(g.findtext(NS + "title").split() == [key, r["name"]], key + " title")
        # Current SVG uses absolute M/L with one coordinate pair per command.
        tokens = shape("room-" + key, "path", "ground").get("d").split()
        check(tokens[-1] == "Z" and tokens[:-1:3] == ["M"] + ["L"] * (len(polygon)-1), key)
        actual = [[Decimal(i), Decimal(j)] for i, j in zip(tokens[1::3], tokens[2::3])]
        check(len(tokens) == 3 * len(polygon) + 1 and actual == polygon, key + " outline")
        outlines[key] = actual

    for key, d in doors.items():
        g = groups["door-" + key]
        mode = "found" if "discovery" in d else "locked" if d["requires"] or d["one_way_from"] else "open"
        check(set(g.get("class").split()) == {"port", mode}, key + " legend")
        check(g.findtext(NS + "title").split()[:4] == [key, d["a"], "↔", d["b"]], key + " pair")
        line = shape("door-" + key, "line", "seam")
        seam = [[Decimal(line.get(axis + n)) for axis in "xy"] for n in "12"]
        span = d["door"]
        fixed = int(span["axis"] == "h")
        expected = [[span["fixed"] * 500, span[i] * 500] for i in ("start", "end")]
        if fixed == 1:
            expected = [p[::-1] for p in expected]
        check(seam == expected, key + " seam")
        moving = 1 - fixed
        lo, hi = (p[moving] for p in seam)
        sides = []
        for source, target in ((d["a"], d["b"]), (d["b"], d["a"])):
            r = source_rooms[source]
            c = r["authoring"]["construction"]
            port = index(c["doors"])[key]
            why = key + " " + source
            check(port["other_room"] == target and port["axis"] == span["axis"], why)
            check(port.get("zone") == d.get("zone_by_room", {}).get(source), why + " zone")
            check(port["shared_layer_opening_world"] == seam and port["clear_span_world"] == hi-lo > 0, why)
            check(absolute(port["opening_world"], c["local_origin_map"]) == seam, why + " local")
            contacts = [b["door"] for b in r["navigation"]["boundary_contacts"] if b["edge_id"] == key]
            check(contacts == [span], why + " contact")
            # Signed polygon area normalizes winding before comparing shared edge directions.
            pts = outlines[source]
            edges = list(zip(pts, pts[1:] + pts[:1]))
            area = sum(i * v - j * u for (i, j), (u, v) in edges)
            covering = [area * (q[moving]-p[moving]) for p, q in edges
                        if p[fixed] == q[fixed] == seam[0][fixed]
                        and min(p[moving], q[moving]) <= lo < hi <= max(p[moving], q[moving])]
            check(len(covering) == 1, why + " boundary")
            sides.extend(covering)
        check(sides[0] * sides[1] < 0, key + " same side")
    return sum(map(len, outlines.values()))


events = index(data["events"])
actions = {**events, **index(data["encounters"]), **index(data["rewards"]), **index(data["coin_caches"])}
town = {"encounter_P07_clear", "town_arrival"}
# Zero-based stops. Only these deliberate actions are assumed, including optional claims.
plans = {
    "first": (set(), {6: ["enc_P07"], 7: ["town_arrival"], 9: ["heart_inspected"],
                      12: ["enc_P21"], 13: ["intro_active_skill"]}),
    "hollows": (set(), {1: ["coin20_P16", "wr_P16_primary"], 4: ["wr_TG03"]}),
    "forest": (set(), {5: ["scatter22_P17", "wr_P17_primary"], 6: ["wr_TG01"]}),
    "circle": (town, {3: ["wr_P12_primary"]}),
    "wicket": (town | {"intro_active_skill", "heart_inspected", "encounter_P21_clear"}, {}),
    "wall": ({"W"}, {0: ["wr_TG02"]}),
    "reverse": (town | {"W"}, {}),
    "hook": ({"W", "H"}, {3: ["enc_P22", "wr20_equipment_B28"]}),
    "double": (town | {"W", "D"}, {1: ["wr_P12_revisit_D"]}),
}


def allowed(rule, state):
    return (all(set(rule.get(k, [])) <= state for k in ("requires", "minimum_abilities", "completion_requires"))
            and not state.intersection(rule.get("excludes", [])))


def move(room, start, goal, state):
    # Explore only the current room, never escape through a neighbouring region.
    links = rooms[room].get("zone_links", [])
    reached = {start}
    for _ in links:
        for edge in links:
            a, b = edge["from"], edge["to"]
            if a in reached and allowed(edge, state):
                reached.add(b)
            if b in reached and set(edge["reverse_requires"]) <= state:
                reached.add(a)
    check(goal in reached, f"{room} {start} → {goal}")
    return goal


def walk(path, initial=(), stops=None):
    stops = stops or {}
    check(path and set(path) <= shown and all(0 <= i < len(path) for i in stops), "path")
    zone = rooms[path[0]].get("default_zone")
    state = set(initial)
    used = []
    for i, room in enumerate(path):
        for key in stops.get(i, []):
            action = actions[key]
            check(action["room"] == room and allowed(action, state), key + " at " + room)
            zone = move(room, zone, action.get("zone"), state)
            state.add(action.get("completion_flag", key))
        if i == len(path) - 1:
            break
        target = path[i+1]
        d = adjacent.get(frozenset((room, target)))
        check(d is not None, f"no door {room} → {target}")
        zones = d.get("zone_by_room", {})
        move(room, zone, zones.get(room), state)
        if "discovery" in d:
            reveal = d["discovery"]
            event = events[reveal["event"]]
            physical = "physical_requires" if room == reveal["source_room"] else "reverse_physical_requires"
            check(set(reveal["runtime_plan"][physical]) <= state, d["id"])
            if room in {site["room"] for site in event["interaction_sites"]} and allowed(event, state):
                state.add(event["id"])
        check(allowed(d, state), d["id"] + " requires")
        if d["one_way_from"] and d["unlock_flag"] not in state:
            check(room == d["one_way_from"], d["id"] + " latch")
            state.add(d["unlock_flag"])
        zone = zones.get(target)
        used.append(d["id"])
    return used


def verify_routes(region):
    routes = index(region["routes"])
    check(routes.keys() == plans.keys(), "review changed routes")
    covered = set()
    for key, r in routes.items():
        check(len(r["notes"]) == len(r["path"]) and all(r["notes"]), key + " stops")
        used = walk(r["path"], *plans[key])
        covered.update(used)
        print(key, *used)
    check(covered == doors.keys(), f"missing {doors.keys() - covered}")
    pilot = region["pilot"]
    check(pilot == routes["circle"]["path"] and pilot[0] == pilot[-1] == "P08"
          and len(set(pilot)) == len(pilot)-1 and set(pilot) <= local, "pilot cycle")
    walk(pilot, town)  # No CAP01, investigation, W or H.
    walk(pilot[::-1], town | {"W"})
    walk(routes["hook"]["path"], {"W", "H"})  # Bench visit without boss victory.
    walk(["F08", "P01", "F08"])
    walk(["G05", "P14", "G05"], {"W"})
    walk(["P08", "P21", "P08"], town | {"heart_inspected"})
    walk(["P07", "P06"])
    walk(["P08", "P12", "Z01", "P12", "P08"], town)
    walk(["P22", "P10"], {"H"})
    walk(["P13", "P03", "P04"])
    walk(["P18", "P21", "P08"], town | {"heart_inspected", "encounter_P21_clear"})
    walk(["P16", "P02", "P16"], stops={0: ["wr_P16_primary"], 2: ["coin20_P16"]})
    walk(["P17", "P04", "P17"], stops={0: ["wr_P17_primary"], 2: ["scatter22_P17"]})


def negatives(svg, region):
    # Reject for the expected reason. Never touch the checked inputs on disk.
    def reject(reason, fn, *args):
        try:
            fn(*args)
        except ValueError as exc:
            check(reason in str(exc), f"expected {reason}, got {exc}")
            return
        raise ValueError("accepted negative " + reason)

    altered = deepcopy(svg)
    p = altered.find(".//*[@id='room-P02']/*[@class='ground']")
    p.set("d", p.get("d").replace("18190.2345", "18190"))
    reject("P02 outline", geometry, altered)
    altered = deepcopy(svg)
    altered.find(".//*[@id='door-d400']/*[@class='seam']").set("x1", "21076")
    reject("d400 seam", geometry, altered)
    altered = deepcopy(svg)
    altered.find(".//*[@id='room-F01']").set("transform", "translate(20,0)")
    reject("room-F01 transform", geometry, altered)
    altered_rooms = {**rooms, "Z01": deepcopy(rooms["Z01"])}
    ports = index(altered_rooms["Z01"]["authoring"]["construction"]["doors"])
    ports["d246"]["opening_world"][0][1] += 1
    reject("d246 Z01 local", geometry, svg, altered_rooms)
    first = index(region["routes"])["first"]["path"]
    for omitted, gate in [(6, "d007"), (7, "d016"), (9, "d400"), (12, "d401"), (13, "d011")]:
        reject(gate, walk, first, (), {i: a for i, a in plans["first"][1].items() if i != omitted})
    reject("d400", walk, ["P08", "P21"], {"heart_inspected"})
    reject("d595", walk, ["P22", "P10"], {"W"})
    reject("d008 latch", walk, ["P08", "P09"], plans["wicket"][0])
    reject("d223 latch", walk, ["P01", "F08"])
    reject("P03_switchback", walk, ["P03", "P13"])
    reject("P06_road", walk, region["pilot"][::-1], town)
    reject("P10_main", walk, ["P10", "P22"], {"W"})
    reject("d224", walk, ["F16", "P06"], {"W"})
    reject("d221", walk, ["G05", "P14"])
    reject("wr_P12_revisit_D", walk, ["P12"], {"W"}, {0: ["wr_P12_revisit_D"]})
    reject("wr20_equipment_B28", walk, ["P22"], {"W", "H"}, {0: ["wr20_equipment_B28"]})
    reject("no door", walk, ["F01", "F08"])


if __name__ == "__main__":
    svg = ET.parse(HERE / "world.svg").getroot()
    region = json.loads((HERE / "data/region.json").read_bytes())
    print("V45:", geometry(svg), "vertices,", len(local), "+", len(outside), "rooms,",
          internal, "+", len(doors)-internal, "doors,", 2*len(doors), "openings")
    verify_routes(region)
    negatives(svg, region)
    print("PASS: static atlas, routes, pilot and negative controls only")

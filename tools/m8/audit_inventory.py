"""Audit the M8 field guide against the locked world and Godot-decoded rooms.

Run python3 tools/m8/audit_inventory.py at repository root after production import.
Only verifies membership, selected bindings and evidence. No play or art acceptance.
"""
from collections import Counter, defaultdict
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from room_review.production_sources import ELEMENTS, ROOT, World, read_json, resource, snapshot

DATA = Path(__file__).with_name("data") / "inventory.json"

# A single family can cover several definitions. Qualified selectors split
# materially different effective modes. Do not add the counts of assembly parts.
FAMILIES = {
    "patrol": "enemy.patrol",
    "charger": "enemy.charger",
    "sentry": "enemy.sentry",
    "diver": "enemy.diver",
    "hopper": "enemy.hopper",
    "beetle": "enemy.shell_beetle",
    "bud": "enemy.chime_target",
    "bellstrider": "boss.bellstrider",
    "windkeeper": "boss.windkeeper",
    "fan": "enemy.fan_sentry enemy.ground_fan_sentry",
    "root_bell": "enemy.root_bell",
    "cart": "platform.moving@motion_mode=manual_cart",
    "dock": "platform.moving@motion_mode=call_dock",
    "shuttle": "platform.moving@motion_mode=cycle",
    "rail": "platform.shot_rail",
    "spring": "traversal.launcher",
    "branch": "terrain.extending",
    "lure": "interaction.sound_lure",
    "hook": "traversal.hook",
    "sink": "platform.windchime_dandelion",
    "arena": "gate.masonry",
    "flip": "assembly.windchime_flip_bridge switch.shot platform.rotating_beam internal.route_switch",
    "plate": "switch.pressure",
    "chest": "interaction.coin_chest",
    "ground": "terrain.polygon",
    "decks": "platform.timber platform.beam platform.stairs platform.solid",
    "spikes": "hazard.spikes hazard.retracting_spikes",
    "wind": "zone.environment@mode=wind",
    "cover": "zone.foreground_cover",
    "sign": "interaction.sign",
    "anchor": "recovery.anchor",
    "rest": "recovery.station",
    "bell_kit": "assembly.bell_carrier assembly.bell_gate assembly.windchime_bell_walkway",
    "drive": "assembly.counterweight_pair assembly.windchime_windmill",
    "passage": "assembly.dual_route_switch assembly.one_shot_route",
    "rope": "traversal.moving_hook traversal.pull_block traversal.hook_point",
    "portal": "traversal.portal_pair",
    "slide": "platform.conveyor surface.motion",
    "freight": "terrain.push_crate hazard.falling_weight",
    "fragile": "platform.crumble terrain.breakable hazard.explosive_container",
    "traps": "hazard.cyclic_press hazard.gear hazard.periodic_emitter hazard.area",
    "shot": "surface.projectile_mirror terrain.projectile_grate zone.projectile_barrier zone.projectile_drag",
    "light": "environment.local_light switch.light zone.sight_occluder",
    "water": "zone.water_level traversal.rising_bubble zone.environment@mode=water",
    "shelter": "zone.environment_shelter zone.environment@mode=gas",
    "vortex": "zone.environment@wind_pattern=vortex",
}

# Explicit anchors for the non-catalogued layer. Trial rooms indicate the
# location of a separate build and never count as production placements.
TRIAL = {"herd", "birds", "delivery", "herd_art"}
SPECIAL = {
    "nest": ["P06"], "bells": ["P06"], "meadow": ["P06"],
    "winch": ["P07"], "fight_art": ["P07"], "return_light": ["P07"],
    "herd": ["P11"], "birds": ["P11"], "delivery": ["P11"], "herd_art": ["P11"],
    "dawn": ["P06"],
}


def require(ok, detail):
    if not ok:
        raise ValueError(detail)


def inspect_world(world, decoded):
    locations = defaultdict(set)
    index = read_json(ELEMENTS / "index.json")
    rooms = decoded["rooms"]
    selectors = {}
    for family, keys in FAMILIES.items():
        for key in keys.split():
            obj, _, mode = key.partition("@")
            selectors[obj, mode] = family
            if obj.startswith("boss."):
                resource(decoded["native_boss_scenes"][obj.split(".")[1]])
                continue
            definition = read_json(resource(index["definitions"][obj]))
            require(definition.get("placeable") and "windchime_plains" in decoded["regions"][obj], obj)
            if obj.startswith("enemy."):
                registration = decoded["enemy_registry"][definition["defaults"]["behavior"]]
                require(registration["resource"] == definition["definition_resource"], obj)
                resource(registration["resource"])
                resource(registration["scene"])
            if mode:
                field, option = mode.split("=")
                contract = read_json(resource(index["behaviors"][definition["component"]]))
                require(option in contract["fields"][field]["choices"], key)

    def add(room, obj, props):
        matched = False
        for (identity, mode), family in selectors.items():
            if identity != obj:
                continue
            if mode:
                field, value = mode.split("=")
                if props[field] != value:
                    continue
            locations[family].add(room)
            matched = True
        require(matched, f"{room} 未归类 {obj}")

    encountered = {e["id"]: e for e in world.data["encounters"]}
    caches = {c["id"]: c for c in world.data["coin_caches"]}
    amounts = defaultdict(list)
    for d in world.data["doors"]:
        if d.get("one_way_from"):
            for r in {d["a"], d["b"]} & rooms.keys():
                require(d["id"] in rooms[r]["exits"], d["id"])
                if r == d["one_way_from"]:
                    require("at" in rooms[r]["sites"][d["id"]], d["id"])
                locations["wicket"].add(r)
    for room, doc in rooms.items():
        require(doc["room_id"] == room and doc["root"]["properties"]["region_id"] == "windchime_plains", room)
        for row in doc["entities"].values():
            props = row["properties"]
            add(room, row["definition_id"], props)
            if row.get("assembly_definition_id"):
                add(room, row["assembly_definition_id"], {})
            if row["definition_id"] == "interaction.coin_chest":
                if props.get("cache_id"):
                    cache = caches[props["cache_id"]]
                    require(cache["room"] == room, cache["id"])
                    amount = cache["amount"]
                elif props.get("action_id"):
                    amount = next(a["amount"] for a in doc["actions"] if a["id"] == props["action_id"])
                else:
                    amount = props["amount"]
                amounts[room].append(amount)
            if room == "P20" and row["definition_id"] == "switch.pressure":
                require(props["release_hold_s"] == 10, "P20 踏板")
        sites = doc.get("sites", {})
        for key, site in sites.items():
            if "arena" in site:
                require(encountered[key]["room"] == room, key)
                locations["combat"].add(room)
            if "boss" in site:
                add(room, "boss." + site["boss"]["id"], {})
        for reward in world.data["rewards"]:
            if reward["room"] == room and reward["id"] in sites and reward["delivery_mode"] == "collection":
                family = "gears" if reward["reward_kind"] == "lost_gear" else "finds"
                locations[family].add(room)
        for key, family in [("p01_sidearm", "gun"), ("intro_active_skill", "pulse"),
                            ("town_arrival", "town"), ("tp_P08", "station")]:
            if key in sites:
                locations[family].add(room)
        if any(n["room"] == room and n["id"] in sites for n in world.data["npcs"]):
            locations["people"].add(room)
        if any("interaction" in door for door in doc["exits"].values()):
            locations["tower"].add(room)
        scenery = doc.get("scenery", {})
        if scenery.get("backdrop"):
            resource(scenery["backdrop"])
            locations["panorama"].add(room)
        for key, family in [("mill_cues", "hints"), ("terrace_lesson", "landing")]:
            if key in scenery:
                locations[family].add(room)
        if doc.get("buildings"):
            locations["indoors"].add(room)
    require({r: sorted(v) for r, v in amounts.items()} ==
            dict(P01=[5], P03=[5], P05=[4, 6], P06=[12, 35], P11=[5], P16=[40], P17=[7]), amounts)
    locations["chest_art"] = locations["chest"]
    require(locations["combat"] == locations["arena"], "封场绑定")
    del locations["combat"]
    require(rooms["P07"]["sites"]["enc_P07"]["waves"] ==
            [["fly1", "press1"], ["fly2", "press2", "near2"]], "P07 两波")
    require(rooms["P11"]["entities"]["lee_coins"]["properties"]["cache_id"] == "scatter22_P11", "P11")
    require({n["name"].split("-")[-1] for n in world.data["npcs"] if n["room"] == "P08"
             and n["id"] in rooms["P08"]["sites"]} == {"杜兰", "米拉", "诺拉", "艾达", "莱昂"}, "P08 居民")
    require(any(s["id"] == "tp_P08" and s["room"] == "P08"
                for s in world.data["transport"]["stations"]), "P08 钟站")
    require(rooms["P06"]["entities"]["latch_ring"]["properties"]["hang_enabled"] is False, "西口门闩")
    require(rooms["P07"]["entities"]["west_lift"]["definition_id"] == "platform.windchime_dandelion", "P07 西台")
    require(rooms["P11"]["entities"]["lee_coins"]["definition_id"] == "interaction.coin_chest", "P11 正式箱")
    # Local host paths protect against incorrectly treating stale scripts as placements.
    host = (ROOT / "production/rooms/world/world_game_host.gd").read_text(encoding="utf-8")
    for room in ("P06", "P07"):
        path = f"res://rooms/plains/{room.lower()}/room.gd"
        require(path in host and f'"{room}"' in host, path)
        resource(path)
    require(set(world.document("P06")["ferry_crossing"]) >= {"L", "R", "bridge", "ferry"}, "双铃渡")
    locations.update(SPECIAL)
    for key in FAMILIES:
        locations.setdefault(key, set())
    return locations


def main():
    world = World()
    rooms = sorted(r for r, room in world.rooms.items() if room["region"] == world.rooms["P06"]["region"])
    require(rooms == [f"P{i:02}" for i in range(1, 23)], rooms)
    require(all(world.bindings["rooms"][r]["status"] == "authored" for r in rooms), "正式房绑定")
    locations = inspect_world(world, snapshot(*rooms))
    rows = read_json(DATA)
    require(len(rows) == len(locations) and {r["id"] for r in rows} == set(locations), "缺项或重复")
    for row in rows:
        key = row["id"]
        require(set(row) == set("id group name status rooms fact advice source".split()), key)
        require(re.fullmatch("[a-z_]+", key) and row["group"] in {"生物", "机关", "环境", "美术"}, key)
        require(all(isinstance(row[k], str) and row[k].strip() for k in row if k != "rooms"), key)
        path = ROOT / row["source"]
        require(path.is_file() and path.resolve().is_relative_to(ROOT) and not Path(row["source"]).is_absolute(), path)
        expected = sorted(locations[key])
        status = "试作" if key in TRIAL else "基准" if key == "dawn" else "在用" if expected else "库内"
        require(row["rooms"] == expected and row["status"] == status, f"{key} 应为 {status} {expected}")
    planned = defaultdict(set)
    for group in world.data["enemy_groups"]:
        if group["room"] in rooms:
            for enemy in group["enemies"]:
                obj = world.bindings["enemy_species"][enemy["species_id"]]["definition_id"]
                planned[obj].add(group["room"])
    print(world.lock["content_version"], len(rooms), "间正式房", dict(Counter(r["status"] for r in rows)))
    print("锁包普通敌群仅为规划，未计入实装位置", {k: sorted(v) for k, v in planned.items()})


if __name__ == "__main__":
    main()

"""选稿后对照本区与直接邻房的机关和怪物。只读，勿转交匿名作者或首遇。"""
import argparse
from collections import Counter, defaultdict
import json
import subprocess

from room_review.production_catalog import Catalog
from room_review.production_context import placed
from room_review.production_sources import World, snapshot


def cast(world, room, focus=()):
    if room not in world.rooms:
        raise ValueError(f"未知房号：{room}")
    area = world.rooms[room]["region"]
    doors = {edge["id"]: edge["a"] if edge["b"] == room else edge["b"]
             for edge in world.data["doors"] if room in (edge["a"], edge["b"])}
    scope = {key for key, value in world.rooms.items() if value["region"] == area}
    scope.update(doors.values())
    status = {key: world.bindings["rooms"].get(key, {}).get("status", "unbound")
              for key in sorted(scope)}
    authored = [key for key in status if status[key] == "authored"]
    catalog = Catalog(world, snapshot(*authored) if authored else snapshot("--catalog"))
    local = world.document(room)
    region = local["root"]["properties"].get("region_id") if local else None

    choices = {}
    for key in focus:
        row = next(iter(catalog.detail(key).values()))
        identity, mode = row["id"], row["mode"]
        full = identity + ("@" + mode if mode else "")
        choices[full] = {
            "name": row["name"], "implementation": row["implementation"],
            "placeable": row.get("placeable"), "judgment": row["judgment"],
            "documentation": row["documentation"],
            "region_match": region in row["regions"] if region and row["regions"] else None,
        }

    focus_ids = {key.partition("@")[0] for key in choices}

    def selected(identity, modes=()):
        return not choices or identity in choices or any(identity + "@" + m in choices for m in modes)

    instances, assemblies, plans = (defaultdict(Counter) for _ in range(3))
    for key in authored:
        origins = set()
        for item in placed(catalog, catalog.snapshot["rooms"][key]):
            identity = item["object"]
            if selected(identity, item["modes"]):
                # Keep effective fields together so a multi-mode instance counts once.
                signature = identity + "".join("@" + m for m in sorted(item["modes"]))
                instances[signature][key] += 1
            origin = item["assembly"]
            if origin and (not choices or origin in focus_ids):
                origins.add((origin, item["assembly_instance"]))
        for origin, _ in sorted(origins):
            assemblies[origin][key] += 1

    for group in world.data["enemy_groups"]:
        if group["room"] not in scope:
            continue
        for enemy in group["enemies"]:
            species = enemy["species_id"]
            identity = world.bindings["enemy_species"].get(species, {}).get("definition_id", "未绑定")
            if selected(identity):
                plans[f"{species} → {identity}"][group["room"]] += enemy["count"]

    return {
        "room": room, "area": area, "runtime_region": region, "neighbors": doors,
        "bindings": status, "focus": choices, "authored_instances": instances,
        "assembly_origins_all_modes": assemblies, "planned_enemy_groups_by_species": plans,
        "scope": "同区和直接邻房。正式实例按生效模式合并，预组仅列来源，规划敌群另计。"
                 "focus 按定义或模式筛选，世界物种映射到同一行为。空值待核。数量不能证明玩家经历。",
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("room")
    parser.add_argument("--focus", nargs="+", help="Definition、世界物种或 ID@字段=模式")
    args = parser.parse_args()
    try:
        print(json.dumps(cast(World(), args.room, args.focus or ()), ensure_ascii=False, indent=2))
    except (KeyError, ValueError, OSError, subprocess.SubprocessError) as exc:
        parser.error(str(exc))

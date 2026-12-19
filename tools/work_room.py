"""构思阶段只投影锁包里的接缝与通行条件。出口登记不等同于实机可通行。"""
import argparse
import json
import re

from room_review.production_sources import PROJECT, World, read_json


def _select(record, *fields):
    return {key: record[key] for key in fields if key in record}


def _side(construction, door):
    axis = 0 if door["axis"] == "v" else 1
    origin = construction["bounds_world"][axis]
    edge = door["opening_world"][0][axis]
    if edge == origin:
        return ("left", "top")[axis]
    if edge == origin + construction["bounds_world"][axis + 2]:
        return ("right", "bottom")[axis]
    return None


def _opening_side(world, construction, door):
    side = _side(construction, door)
    if side:
        return side
    # 非矩形房间有内凹接缝，改看对面房间的边界。
    other = world.rooms[door["other_room"]]["authoring"]["construction"]
    peer = next(item for item in other["doors"] if item["id"] == door["id"])
    opposite = {"left": "right", "right": "left", "top": "bottom", "bottom": "top"}
    return opposite.get(_side(other, peer))


def _binding(world, room):
    binding = world.bindings["rooms"].get(room)
    if not binding:
        return "unbound", set()
    return binding["status"], set(world.document(room)["exits"])


def scale_facts():
    project = (PROJECT / "project.godot").read_text()
    pixels = [int(re.search(rf"^window/size/viewport_{key}=(\d+)$", project, re.M)[1])
              for key in ("width", "height")]
    camera = read_json(PROJECT / "config/world_camera.json")
    shape = (PROJECT / "game/player/player.tscn").read_text()
    dims = re.search(r'^size = Vector2\((\d+), (\d+)\)$', shape, re.M)
    tuning = read_json(PROJECT / "config/player_tuning.json")
    return dict(viewport=pixels, view_world=[size/camera["zoom"] for size in pixels],
                collision=[int(n) for n in dims.groups()],
                movement=_select(tuning, "ground_speed", "gravity", "max_jumps", "jump_speeds",
                                 "shot_burst_speed", "shot_burst_duration", "max_air_shots"))


def entry_centers(facts, world=None):
    """Optional landing constraints for sketches, independent of the original layout."""
    if facts['runtime']['binding'] == 'unbound':
        return {}
    document = (world or World()).document(facts['room'])
    if world is not None and document['bounds'] != facts['plan']['bounds_world']:
        # Some prior battle rooms were bound to a cropped frame.
        return {}
    exits = document['exits']
    result = {}
    for door in facts['plan']['doors']:
        center = exits.get(door['id'], {}).get('spawn')
        if (isinstance(center, list) and len(center) == 2
                and all(type(n) in (float, int) for n in center)):
            result[door['id']] = center
    return result


def room_facts(room):
    world = World()
    if room not in world.rooms:
        raise ValueError(f"未知房号：{room}")
    source = world.rooms[room]
    construction = source["authoring"]["construction"]
    plan = _select(source, "region", "map_layer", "default_zone")
    plan["construction_scale"] = _select(source["authoring"]["construction_scale"], "x", "y")
    plan["bounds_world"] = construction["bounds_world"]
    plan["abilities"] = world.abilities
    plan["ability_events"] = [
        _select(event, "event", "zone", "requires") for event in world.data["events"]
        if event["room"] == room and event["event"] in world.abilities
    ]
    # One state can be opened from several rooms. Preserve the local interaction
    # site and prerequisites, never the action text, display name or reward.
    local_events = []
    for event in world.data['events']:
        if event['event'] in world.abilities:
            continue
        sites = [s for s in event.get('interaction_sites', []) if s['room'] == room]
        if not sites and event['room'] == room:
            sites = [event]
        for site in sites:
            row = _select(event, 'event', 'requires', 'automatic_on_entry', 'permanent')
            row['zone'] = site.get('zone', plan['default_zone'])
            local_events.append(row)
    if local_events:
        plan['local_events'] = local_events
    plan["zone_links"] = [
        _select(link, "id", "from", "to", "requires", "reverse_requires")
        for link in source["zone_links"]
    ]
    plan["doors"] = []
    status, exits = _binding(world, room)
    runtime = {"binding": status, "doors": {}}
    connections = {item["id"]: item for item in world.data["doors"]}
    for door in construction["doors"]:
        key, other = door["id"], door["other_room"]
        connection = connections[key]
        detail = _select(door, "id", "other_room", "kind", "opening_world", "entry_reference_world")
        if door["kind"] == "physical":
            detail["side"] = _opening_side(world, construction, door)
        detail["zone"] = connection.get("zone_by_room", {}).get(room, door.get("zone"))
        detail.update(_select(connection, "requires", "one_way_from", "unlock_flag",
                              "minimum_abilities", "first_route_requires",
                              "first_open_room", "first_open_zone"))
        plan["doors"].append(detail)
        other_status, other_exits = _binding(world, other)
        runtime["doors"][key] = {
            "local_exit": key in exits, "other_binding": other_status, "other_exit": key in other_exits,
        }
    return {"room": room, "scale": scale_facts(), "content_version": world.lock["content_version"],
            "plan": plan, "runtime": runtime}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("room")
    try:
        print(json.dumps(room_facts(parser.parse_args().room), ensure_ascii=False, indent=2))
    except ValueError as error:
        parser.error(str(error))

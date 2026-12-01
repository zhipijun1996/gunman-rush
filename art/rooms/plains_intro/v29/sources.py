"""Identify the published world lock, room document and directly authored scenery by content."""
import hashlib
import json
import re
import sys
from pathlib import Path

production = Path(__file__).resolve().parents[4] / "production"
bindings_path = Path("config/imported_world/bindings.json")
room_bindings = json.loads((production / bindings_path).read_text())["rooms"]


def document_path(room):
    return Path(room_bindings[room]["document_path"].removeprefix("res://"))


room_path = document_path(sys.argv[1])
document = json.loads((production / room_path).read_text())
lock = json.loads((production / "config/imported_world/current.lock.json").read_text())


def resources(value):
    if isinstance(value, str) and value.startswith("res://"):
        yield Path(value.removeprefix("res://"))
    elif isinstance(value, dict):
        for child in value.values():
            yield from resources(child)
    elif isinstance(value, list):
        for child in value:
            yield from resources(child)


# Room JSON selects these materials by ID. The rendered atlas can change
# without touching a room document, and a Godot TileSet references an external PNG.
registry_path = Path("config/terrain_materials.json")
registry = json.loads((production / registry_path).read_text())
files = {room_path, registry_path, *resources(document)}
shown_rooms = [document]
if sys.argv[1] == "P01":
    # Both first-visit takes end after physically crossing d001 into P02.
    files.add(document_path("P02"))
if sys.argv[1] == "P05":
    files.update(map(Path, (
        "game/presentation/ui/world/world_camera.gd", "game/presentation/ui/world/world_camera_zones.gd",
        "rooms/world/world_game_host.gd", "rooms/world/world_passage.gd",
        "game/enemies/behaviors/enemy_patrol_ai.gd", "game/enemies/presentation/enemy_presentation.gd",
        "game/enemies/scenes/patrol_drone.tscn", "resources/enemies/patrol_drone.tres",
        "config/world_elements/definitions/traversal.launcher.json", "game/world/elements/world_launcher.gd",
        "config/world_elements/definitions/enemy.patrol.json", "assets/plains_v4/spatial/actors.png",
        "config/world_elements/definitions/hazard.spikes.json", "config/surface_styles.json",
        "game/presentation/world/plains_v07/world_spike_art.gd",
    )))
    surfaces = json.loads((production / "config/surface_styles.json").read_text())
    for entity in document["entities"].values():
        if entity["definition_id"] == "hazard.spikes":
            default = surfaces["materials"].get(document["root"]["properties"]["terrain_material"], surfaces["default"])
            appearance = entity["properties"].get("appearance") or default
            files.update(resources(surfaces["styles"][appearance]))
if sys.argv[1] == "P04":
    files.update({Path("game/world/elements/perception/foreground_cover.gd"),
                  Path("game/world/elements/perception/foreground_cover.gdshader")})
if sys.argv[1] == "P06":
    files.update(map(Path, (
        "game/presentation/ui/world/world_camera.gd", "game/presentation/ui/world/world_camera_zones.gd",
        "rooms/world/world_game_host.gd", "rooms/world/world_passage.gd",
        "game/player/actions/traversal_ability.gd", "rooms/world/world_room_dressing.gd",
        "config/world_elements/definitions/switch.pressure.json", "game/world/mechanisms/hazards/pressure_plate.gd",
        "config/world_elements/definitions/platform.moving.json", "game/world/components/carrier_route.gd",
        "game/world/components/world_counterweight.gd",
        "game/world/components/world_moving_platform.gd", "game/world/elements/carrier_presets.gd",
        "config/world_elements/definitions/assembly.counterweight_pair.json",
        "config/world_elements/definitions/internal.counterweight.json",
    )))
    rig = Path("game/presentation/world/stepped_drum_rig.gd")
    files.add(rig)
    files.update(map(Path, re.findall(r'preload\("res://([^"]+)"\)', (production / rig).read_text())))
if sys.argv[1] == "P03":
    files.update(map(Path, ("game/world/components/world_moving_platform.gd",
                            "game/world/components/world_environment_zone.gd",
                            "game/world/components/world_shot_rail.gd",
                            "game/world/mechanisms/hazards/retracting_spikes.gd",
                            "config/world_elements/definitions/platform.shot_rail.json",
                            "config/world_elements/definitions/hazard.retracting_spikes.json")))
side_neighbours = {"P03": ("P02", "P04", "P13"), "P04": ("P03", "P05", "P17"), "P06": ("P05", "P07", "P10", "F16"), "P05": ("P04", "F01", "P06"), "P16": ("P02",), "P17": ("P04",), "P19": ("P02", "P20"), "P20": ("P19",)}
if sys.argv[1] in side_neighbours:
    for neighbour in side_neighbours[sys.argv[1]]:
        path = document_path(neighbour)
        files.add(path)
        linked_room = json.loads((production / path).read_text())
        files.update(resources(linked_room))
        if sys.argv[1] in ("P05", "P06"):
            # The forest forecourt and the road have different regional atlases.
            shown_rooms.append(linked_room)
catalog = json.loads((production / "config/world_elements/index.json").read_text())
material_ids = set()
for shown in shown_rooms:
    root = shown["root"]["properties"]
    material_ids.add(root["terrain_material"])
    paint = root.get("terrain_paint", {})
    for row in [*paint.get("regions", []), *paint.get("surfaces", [])]:
        if "material_id" in row:
            material_ids.add(row["material_id"])
    entities = shown["entities"].values()
    if any(entity["definition_id"] == "platform.masonry" or
           entity.get("properties", {}).get("material") == "masonry" for entity in entities):
        material_ids.add("mill_masonry")
    skin_path = Path("config/world_elements/mechanisms/regions") / (root["region_id"] + ".json")
    files.add(skin_path)
    skins = json.loads((production / skin_path).read_text())["skins"]
    for entity in entities:
        element_id = entity["definition_id"]
        files.update(resources(skins.get(element_id, {})))
        definition_path = Path(catalog["definitions"][element_id].removeprefix("res://"))
        files.add(definition_path)
        definition = json.loads((production / definition_path).read_text())
        behavior_resource = catalog["behaviors"].get(definition.get("component"))
        if behavior_resource:
            behavior_path = Path(behavior_resource.removeprefix("res://"))
            files.add(behavior_path)
            files.update(resources(json.loads((production / behavior_path).read_text())))
    if "midground" in shown.get("scenery", {}):
        files.add(Path("rooms/world/world_backdrop.gd"))
if any(row["definition_id"] == "interaction.coin_chest" for row in document["entities"].values()):
    files.update(map(Path, (
        "config/world_elements/definitions/interaction.coin_chest.json",
        "config/world_elements/behaviors/WorldCoinChest.json",
        "game/world/components/world_coin_chest.gd",
        "game/rewards/drops/world_coin_drops.gd",
        "game/rewards/drops/plains_loot_motion.gd",
        "game/presentation/effects/art/coin_chest_sprite.gd",
        "game/presentation/world/art/plains_stage_visual.gd",
        "assets/objects/chests/coin_chest_motion.png",
        "assets/vfx/gunman-chest-rays/gunman-chest-rays.tres",
    )))
if sys.argv[1] in ("P17", "P20"):
    files.update(map(Path, (
        "game/application/world_acquisition.gd",
        "game/presentation/world/world_acquisition_presentation.gd",
        "game/presentation/audio/game_audio.gd",
        "assets/world_interactions/major_acquisition/raise.png",
        "assets/world_interactions/major_acquisition/field_fanfare.wav",
        "assets/equipment/icons/G02.png" if sys.argv[1] == "P17" else "assets/plains_v07/native/time_gear.png",
    )))
for key in material_ids:
    material = registry["materials"][key]
    if material.get("runtime_native_atlas"):
        files.update(resources(material["authoring_tileset"]))
        files.add(Path("terrain47/manifest.json"))
    else:
        files.update(resources(material))
for tileset in tuple(path for path in files if path.suffix == ".tres"):
    for reference in re.findall(r'^\[ext_resource [^\n]*?path="res://([^"]+)"', (production / tileset).read_text(), re.M):
        files.add(Path(reference))
files = sorted(files)
render_files = [
    Path("game/presentation/world/terrain/native_terrain_atlas.gd"),
    Path("game/presentation/world/terrain/terrain_composer.gd"),
    Path("game/presentation/world/underworld_plains/underworld_terrain.gd"),
    Path("game/presentation/world/underworld_plains/underworld_polygon_terrain.gd"),
    Path("shaders/native_atlas_boundary.gdshader"),
    Path("shaders/native_atlas_tile.gdshader"),
]


def fingerprints(paths):
    return {str(path): hashlib.sha256((production / path).read_bytes()).hexdigest() for path in paths}


recordings = {
    r: (f"art/rooms/{r}/play.gd", f"production/tests/plains_{r.lower()}.gd", "production/tests/plains_route_driver.gd",
        "production/tests/plains_touch_driver.gd", "art/rooms/plains_intro/v29/record_windward.sh")
    for r in ("P05", "P06")
}
recordings["P03"] = ("art/rooms/P03/record.sh", "production/tests/plains_ravine.gd",
                     "production/tests/plains_touch_driver.gd", "production/tests/plains_route_driver.gd")
recordings["P04"] = ("art/rooms/P04/record.sh", "art/rooms/P04/compare.py", "production/tests/plains_ravine.gd",
                     "production/tests/p04_grass_camera.gd", "production/tests/p04_grass_approach.gd",
                     "production/tests/plains_touch_driver.gd", "production/tests/plains_route_driver.gd")
recordings["P05"] = ("art/rooms/P05/record.sh", "art/rooms/P05/play.gd", "production/tests/plains_p05.gd",
                     "production/tests/plains_route_driver.gd", "production/tests/plains_touch_driver.gd")
print(json.dumps({
    "room": sys.argv[1],
    "world_bundle": lock["bundle_sha256"],
    **({"room_bindings": {r: room_bindings[r] for r in (sys.argv[1], *side_neighbours[sys.argv[1]])}}
       if sys.argv[1] in side_neighbours else {}),
    "content_version": lock["content_version"],
    "authored_inputs_sha256": fingerprints(files),
    "terrain_renderer_sha256": fingerprints(render_files),
    **({"recording_sha256": {
        path: hashlib.sha256((production.parent / path).read_bytes()).hexdigest()
        for path in recordings[sys.argv[1]]
    }} if sys.argv[1] in recordings else {}),
}, ensure_ascii=False, indent=2))

"""Describe the actual grant, counter, room and route consumed by a review take."""
import hashlib
import json
import subprocess
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
project = here.parents[3]
production = project / "production"
room = sys.argv[1]
if room not in {"P16", "SHOP", "P19"}:
    raise SystemExit("Expected P16, SHOP or P19")
lock_path = Path("config/imported_world/current.lock.json")
lock = json.loads((production / lock_path).read_text())
result = {"content_version": lock["content_version"], "world_bundle": lock["bundle_sha256"]}
files = {lock_path}
route = [here / "play.gd", here / "side_play.gd", production / "tests/plains_touch_driver.gd"]
if room == "SHOP":
    result.update({
        "room": "N02",
        "scene": "content_channel_room test floor with the production shop and session",
        "npc": "npc20_mine",
        "offer": "shop20_collectible_RES04",
        "initial_wallet": 145,
        "initial_abilities": ["W", "H", "D"],
    })
    files.update(map(Path, (
        "tests/content_channel_room.json", "game/content/world_content_menu.gd",
        "game/content/world_content_sites.gd", "game/content/world_content_catalog.gd",
        "assets/underworld_plains/actors/merchant.png",
    )))
    route = [here / "shop.gd", production / "tests/plains_touch_driver.gd"]
else:
    result["room_sources"] = {
        id: json.loads(subprocess.check_output([sys.executable, here / "sources.py", id]))
        for id in (("P19", "P20") if room == "P19" else ("P16",))
    }
    route.append(here.parent.parent / room / "play.gd")
if room in {"P16", "SHOP"}:
    files.update(map(Path, (
        "game/application/world_acquisition.gd", "game/progression/world/world_grant_result.gd",
        "game/presentation/world/world_acquisition_presentation.gd", "game/presentation/audio/game_audio.gd",
        "game/world/state/fixed_world_state.gd", "rooms/ordinary_room_session.gd",
    )))
    fragment = "health_shard" if room == "P16" else "resonance_shard"
    files.add(Path(f"assets/plains_v07/native/{fragment}.png"))
    art = production / "assets/world_interactions/major_acquisition"
    files.update(p.relative_to(production) for p in art.iterdir() if p.suffix in {".png", ".wav"})
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

result["source_sha256"] = {str(path): digest(production / path) for path in sorted(files)}
result["recording_sha256"] = {str(p.relative_to(project)): digest(p) for p in route}
print(json.dumps(result, ensure_ascii=False, indent=2))

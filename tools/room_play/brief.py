"""Plan a post-selection technical handoff. Paths are repository-relative."""
import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools import work_roles
from tools.room_play import catalog, replay
from tools.room_play.catalog import BRANCHES, HOST, NATIVE, PLAINS, ROOMS, STAGE, VIEWS, WORLD, documents

LIB = HOST / "library"
BELL = {LIB / "bell.gd", LIB / "bell_art.gd", LIB / "bell_plumage.gd"}
FINCH = {LIB / "finch.gd", LIB / "finch_dawn.gd"}
WATERSIDE = VIEWS / "waterside.gd"
DAWN = VIEWS / "dawn"
CANAL_GRAIN = DAWN / "canal_grain.gd"
UPDRAFT = VIEWS / "updraft.gd"
EDDY = DAWN / "eddy.gd"
TERRACE_REEDS = DAWN / "terrace_reeds.gd"
TERRACE_PAINT = FINCH | {VIEWS / "plumes.gd", TERRACE_REEDS}
CLOCKHEART = VIEWS / "clockheart"
DAWN_SHARED = {PLAINS / "p06/visual" / name for name in
               ("paint.gd", "vista.gd", "light.gd", "wind.gd")}
WINDKEEPER = Path("production/game/bosses/windkeeper")
# Keep shared encounter code (including the Bellstrider base class) shared.
COURT = {WINDKEEPER / "windcourt_floor.gd", WINDKEEPER / "windkeeper_phase_screen.gd",
         Path("production/game/presentation/audio/windkeeper_pressure_audio.gd"),
         Path("production/scripts/bosses/windkeeper_pressure_definition.gd"),
         Path("production/scenes/bosses/windkeeper_pressure.tscn"),
         Path("production/resources/bosses/windkeeper_storm.tres"),
         Path("production/resources/bosses/windkeeper_pressure_health.tres")}
# Existing campaign receivers are checked as dependencies, not trial rooms.
RECEPTIONS = {"P12": WORLD / "receivers/Z01.json"}
ROLES = ("engineer", "enemy", "integration", "system_review")


def enemy_parts(room):
    for row in room.get("enemies", []):
        if row.get("variant") == "fixed_dive":
            yield LIB / "fixed_dive.gd"
        if row.get("variant") == "patrol_dive":
            yield LIB / "patrol_dive.gd"
        if row.get("variant") == "interruptible":
            yield LIB / "interruptible_sentry.gd"
        if row.get("skin") == "finch":
            yield from FINCH
        if row.get("skin") == "bell":
            yield from BELL


def view_layers(scene):
    """Follow local brush and layer preloads, including shared Dawn scripts."""
    pending, layers = [scene], set()
    while pending:
        path = pending.pop()
        if path in layers:
            continue
        layers.add(checked(path))
        # A selector points to multiple unrelated rooms. Only follow the
        # registered artwork for the current visit in components().
        if path == catalog.WORLD_VIEW:
            continue
        code = (ROOT / path).read_text()
        for name in re.findall(r'(?:extends\s+|preload\(\s*)["\']([^"\']+\.gd(?:shader)?)["\']', code):
            asset = (Path("production") / name[6:] if name.startswith("res://") else path.parent / name)
            local = Path(os.path.normpath(asset))
            if local.is_relative_to(VIEWS) or local.is_relative_to(PLAINS / "p06/visual"):
                pending.append(local)
    return layers


def components(room, details, art):
    """Optional slots only. Common code (including shared validation) falls back to all."""
    if "room_id" in room:
        key = room["room_id"]
        paths = {catalog.source(room)}
        if key not in catalog.ORDINARY:
            paths.add(catalog.assembly(key))
        if key == "P22":
            # CrestVisit inherits Mill.Visit for the isolated return loadout.
            paths.add(STAGE / "p10.gd")
            paths.update(COURT)
            paths.update(view_layers(catalog.scenery(key)))
            paths.update(p.relative_to(ROOT) for p in (ROOT / WINDKEEPER).glob("windkeeper_pressure*.gd"))
        if key in catalog.STAGED_SCENERY:
            paths.add(catalog.scenery(key))
        if key in {"P09", "P10", "P11", "P18", "P21", *catalog.RETURN_ROOMS}:
            paths.update(p.relative_to(ROOT) for p in (ROOT / STAGE).glob(f"{key.lower()}_*.gd"))
        if key in catalog.RETURN_ROOMS:
            # All three colour studies inherit the original P14 brush.
            paths.update(view_layers(catalog.scenery(key)))
        elif key in {"P09", "P21", "P18"}:
            paths.update(p.relative_to(ROOT) for p in (ROOT / VIEWS).glob(f"{key.lower()}_*.gd"))
            # These visits mount a second observer alongside PlayScenery.
            paths.update(view_layers(VIEWS / f"{key.lower()}_view.gd"))
        if key == "P10":
            # The moving rig observes the same clock as the retained study.
            paths.update(view_layers(catalog.scenery(key)))
        if key in {"P11", "P18"}:
            # Both visits opt the original hopper into its Dawn presentation.
            paths.update(view_layers(STAGE / "p11_hopper.gd"))
        if key in catalog.REWARD_APPROACHES:
            paths.add(catalog.TREASURE_VIEW)
        elif key in art:
            paths.add(catalog.WORLD_VIEW)
        if key in art:
            paths.update(view_layers(VIEWS / art[key]))
        if key == "P08":
            paths.update(DAWN_SHARED)
            paths.update(p.relative_to(ROOT) for p in (ROOT / STAGE).glob("p08_*.gd"))
            paths.update(p.relative_to(ROOT) for p in (ROOT / VIEWS / "town").rglob("*.gd"))
            paths.update(p.relative_to(ROOT) for p in (ROOT / ROOMS / "town").glob("*.json"))
        return paths
    # Compact world visits mount the cues directly. Their replay camera inherits them.
    paths = {catalog.source(room), VIEWS / "rewards.gd", *enemy_parts(room)}
    if room["id"] == "P04":
        paths.add(VIEWS / "causeway.gd")
    if room["id"] == "P12":
        paths.add(STAGE / "p12_camera.gd")
    if room["id"] in art:
        scene = VIEWS / art[room["id"]]
        paths.add(scene)
        if scene.parent in (DAWN, CLOCKHEART):
            # P06 paints sky and fields and provides lighting and wind for both views.
            paths.update(DAWN_SHARED)
        if scene == CLOCKHEART / "room.gd":
            # Registration covers both the finished scenery and the retained F6 view.
            paths.add(VIEWS / "p12.gd")
            paths.update(p.relative_to(ROOT) for p in (ROOT / CLOCKHEART).glob("*.gd"))
            paths.update(DAWN / name for name in ("shore.gd", "vista.gd"))
        if scene == DAWN / "room.gd":
            landscape = catalog.constant(scene, "Landscapes")[room["id"]]
            paths.update(DAWN / name for name in (landscape, "shore.gd", "air.gd", "vista.gd"))
            if room["id"] == "P01":
                paths.add(DAWN / "porch.gd")
                if room.get("shortcut") == "d223":
                    paths.add(DAWN / "western_jamb.gd")
            if room["id"] == "P19":
                paths.add(DAWN / "cistern_latch.gd")
        if room["id"] == "P04":
            paths.update(view_layers(scene))
    if "latch" in room:
        paths.add(LIB / "latch_step.gd")
    for row in room.get("devices", []):
        params = row.get("params", {})
        if (row["id"] == "zone.environment" and params.get("mode", "wind") == "wind"
                and params.get("wind_pattern", "directional") == "directional"
                and params.get("wind_direction", [0, -1]) == [0, -1]):
            paths.add(UPDRAFT)
            if room["id"] == "P05" and art.get("P05") == "dawn/room.gd":
                paths.add(EDDY)
    if "gun" in room:
        paths.update([LIB / "sidearm_pickup.gd", LIB / "world_opening.gd"])
    if "shortcut" in room:
        paths.add(LIB / "forest_shortcut.gd")
    if room["view"] == "canal":
        # The guide chick uses the shared brush even without an adult sentry.
        paths.update(BELL)
        paths.update(view_layers(CANAL_GRAIN))
    if room["view"] == "terraces":
        paths.update(view_layers(TERRACE_REEDS))
    detail = details.get(room["view"])
    if detail:
        paths.add(VIEWS / detail)
    if any(row.get("skin") == "straw" for row in room.get("devices", [])):
        paths.add(LIB / "straw_screen.gd")
    return paths


def checked(path):
    file = ROOT / path
    source = path in COURT or any(path.is_relative_to(base) for base in (
        "production/rooms", "production/game", "production/config/world_elements", "production/config/imported_world"))
    if (not source or file.resolve() != file or
            path.suffix not in {".json", ".gd", ".gdshader", ".tscn", ".tres"} or not file.is_file()):
        raise ValueError(f"expected a local production source: {path}")
    return path


def checks(affected, opening, out):
    result = [["python3", "tools/room_play/catalog.py", "--smoke", *sorted(affected)]]
    tests = []
    if affected - NATIVE.keys() or "P13" in affected:
        tests.append("room_play_world_parts")
    if affected - {"P07"}:
        tests.append("room_play_world_seams")
    tests.extend(catalog.ROOM_TESTS[key] for key in sorted(affected & catalog.ROOM_TESTS.keys()))
    # Town, boss, workshop and east wicket form one return route.
    if affected & {"P08", "P09", "P18", "P21"}:
        for linked in ("P08", "P21", "P18", "P09"):
            if linked not in affected:
                tests.extend(NATIVE[linked])
        tests.append("world_shortcuts")
    # P13 shares d017 with compact P03, d018 with P14 and d019 with P15.
    if "P13" in affected:
        for neighbour in ("P14", "P15"):
            if neighbour not in affected:
                tests.extend(NATIVE[neighbour])
    elif affected & {"P03", "P14", "P15"}:
        tests.extend(NATIVE["P13"])
    # Check both sides of each live passage through the P10 shaft.
    if "P10" in affected:
        for neighbour in ("P06", "P11", "P22"):
            if neighbour not in affected:
                tests.extend(NATIVE[neighbour])
    elif affected & {"P06", "P11", "P22"}:
        tests.extend(NATIVE["P10"])
    if "P11" in affected and "P12" not in affected:
        tests.append(catalog.ROOM_TESTS["P12"])
    if affected & {"P03", "P04", "P05", "P17"}:
        tests.append("room_play_p04_seams")
    for reward, approach in catalog.REWARD_APPROACHES.items():
        if approach in affected and reward not in affected:
            tests.extend(NATIVE[reward])
    if affected & ({"P05"} | NATIVE.keys()):
        tests.append("room_play_world")
    if opening:
        result.append(shlex.split(opening))
        tests.append("room_play_host")
    if opening or affected & BRANCHES:
        tests.extend(["room_play_library", "room_play_art", "room_play_dawn_reveal"])
    if affected & BRANCHES:
        result.append(["python3", "tools/room_play/branch_replay.py", str(out)])
    if affected & (BRANCHES | {"P02"}):
        tests.append("room_play_branches")
    if affected & NATIVE.keys():
        tests.append("room_play_stage")
        if affected & catalog.REWARD_APPROACHES.keys():
            tests.append("room_play_treasure_views")
        for key in sorted(affected & NATIVE.keys()):
            tests.extend(NATIVE[key])
    for name in tests:
        result.append(["godot", "--headless", "--path", "production", "--fixed-fps", "60",
                       "--script", f"res://tests/{name}.gd"])
    return result


def run(plan):
    if plan["missing_replay"]:
        raise ValueError(f"no registered regression for {plan['missing_replay']}")
    for cmd in plan["checks"]:
        print(shlex.join(cmd), flush=True)
        with tempfile.TemporaryDirectory() as home:
            result = subprocess.run(cmd, cwd=ROOT, env={**os.environ, "HOME": home},
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=900)
        print(result.stdout, end="", flush=True)
        if result.returncode or "ERROR:" in result.stdout:
            raise RuntimeError(f"check failed: {shlex.join(cmd)}")


def packet(role, changed, rooms, cases, extra=(), expand=False, out="build/room_play/branches"):
    if role not in ROLES or not changed:
        raise ValueError("specify a technical role and changed files after selection")
    files = set(map(checked, changed))
    details = catalog.constant(VIEWS / "setup.gd", "DETAILS")
    art = catalog.art_paths(rooms)
    slots = {key: components(room, details, art) for key, room in rooms.items()}
    impact, shared = {}, []
    for path in sorted(files):
        users = [key for key, room in rooms.items() if path == RECEPTIONS.get(key) or path in slots[key] or
                 ("room_id" in room and key not in catalog.STAGED and key not in catalog.ORDINARY
                  and path.is_relative_to(catalog.assembly(key).parent))]
        if not users:
            shared.append(str(path))
        impact[str(path)] = users or list(rooms)
    affected = set(rooms) if expand else set().union(*impact.values())
    if role in ("enemy", "engineer") and files & (BELL | {WATERSIDE, CANAL_GRAIN}):
        files.update(BELL)
        if any(WATERSIDE in slots[key] for key in affected):
            files.add(WATERSIDE)
    if role in ("enemy", "engineer") and files & TERRACE_PAINT:
        for key in affected:
            files.update(slots[key] & TERRACE_PAINT)
    files.update(map(checked, extra))
    reuse = {}
    for key in sorted(affected):
        document = catalog.source(rooms[key])
        files.add(document)
        if key in RECEPTIONS:
            files.add(checked(RECEPTIONS[key]))
            files.add(checked(STAGE / "p12_camera.gd"))
        if "room_id" in rooms[key]:
            assembly = catalog.assembly(key)
            files.add(STAGE / "host.gd")
            if role == "system_review" or key in catalog.ORDINARY:
                files.update([WORLD / "world_game_host.gd", WORLD.parent / "ordinary_room_session.gd"])
            if key in catalog.ORDINARY:
                files.update(map(checked, slots[key]))
                reuse[key] = sorted(map(str, (slots[key] - {document}) | {STAGE / "geometry.gd"}))
                continue
            files.add(assembly)
            reuse[key] = [str(assembly)]
            if catalog.WORLD_VIEW not in slots[key]:
                reuse[key].append(str(STAGE / "geometry.gd"))
            if key in catalog.STAGED:
                if key in catalog.STAGED_SCENERY:
                    files.add(catalog.scenery(key))
                if key in catalog.REWARD_APPROACHES or key in {"P09", "P10", "P11", "P18", "P21", *catalog.RETURN_ROOMS}:
                    files.update(slots[key])
                reuse[key].extend(sorted(map(str, slots[key] - {assembly, document})))
            continue
        if key in art:
            files.add(VIEWS / art[key])
        choices = slots[key] - {document}
        if rooms[key].get("devices"):
            choices.add(LIB / "devices.gd")
        if rooms[key].get("enemies"):
            choices.add(LIB / "encounters.gd")
        # Shared P06 art is outside the play host, as are native room assemblies.
        reuse[key] = sorted(str(path.relative_to(HOST) if path.is_relative_to(HOST) else path)
                            for path in choices)
        if role == "enemy":
            files.add(LIB / "encounters.gd")
            files.update(enemy_parts(rooms[key]))
        elif role == "engineer" and rooms[key].get("devices"):
            files.update([LIB / "setup.gd", LIB / "devices.gd"])
            if EDDY in choices:
                files.update([UPDRAFT, EDDY])
        elif role == "system_review":
            files.update([STAGE / "host.gd", STAGE / "source.gd", STAGE / "session.gd",
                          HOST / "world_parts.gd", WORLD / "world_game_host.gd",
                          WORLD.parent / "ordinary_room_session.gd"])
    route = work_roles.route(role)
    read = route["read"] + sorted(map(str, files))
    fingerprint = sha256()
    for name in read:
        fingerprint.update(name.encode() + b"\0" + sha256((ROOT / name).read_bytes()).digest())

    # Use every receipt for each consumer, including failures and controls.
    if cases is None:
        cases = replay.references() if affected.intersection(replay.ROOMS.values()) else {}
    selected, covered = [], set()
    for name, case in cases.items():
        touched = {case.args[0]} if name != "chain" else {row["room"] for row in case.rows}
        if touched & affected:
            selected.append(name)
            if name != "chain":
                covered.update(touched)
    if selected and len(selected) == len(cases):
        selected = ["all"]
    command = "python3 tools/room_play/replay.py --server --confirm -q " + " ".join(selected) if selected else None
    # A view test does not replace a missing opening replay.
    covered.update(BRANCHES, NATIVE, catalog.ROOM_TESTS.keys() - set(replay.ROOMS.values()))
    return dict(role=role, skill=route["skill"], read=read, sha256=fingerprint.hexdigest(),
                impact=impact, shared_or_unknown=shared, rooms=sorted(affected), reuse=reuse,
                replay=command, checks=checks(affected, command, out),
                missing_replay=sorted(affected - covered))


def measure(plan):
    """Count the same handoff plus each unique input, with/without the full source tree."""
    def count(names):
        raw = (json.dumps(plan, ensure_ascii=False) + "\n").encode()
        raw += b"".join((ROOT / name).read_bytes() for name in sorted(names))
        return dict(files=len(names), chars=len(raw.decode()), utf8_bytes=len(raw))

    inputs = set(plan["read"])
    full = inputs | {str(p.relative_to(ROOT)) for p in (ROOT / HOST).rglob("*.gd")}
    full.update(str(p.relative_to(ROOT)) for p in (ROOT / ROOMS).glob("*.json"))
    for key in NATIVE:
        full.add(str(WORLD / (key + ".json")))
        full.update(str(p.relative_to(ROOT)) for p in (ROOT / PLAINS / key.lower()).rglob("*.gd"))
    return dict(selected=count(inputs), full=count(full))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("role", choices=ROLES)
    cli.add_argument("--changed", action="append", type=Path, required=True)
    cli.add_argument("--include", action="append", type=Path, default=[], help="additional read-only source")
    cli.add_argument("--all", action="store_true", help="expand room and replay coverage")
    cli.add_argument("--branch-out", default="build/room_play/branches", help="new or empty replay directory")
    group = cli.add_mutually_exclusive_group()
    group.add_argument("--run", action="store_true", help="execute selected checks with temporary HOME")
    group.add_argument("--measure", action="store_true", help="print input sizes instead of the handoff")
    args = cli.parse_args()
    try:
        plan = packet(args.role, args.changed, documents(), None, args.include, args.all, args.branch_out)
        if args.run:
            return run(plan)
        print(json.dumps(measure(plan) if args.measure else plan, ensure_ascii=False))
    except (KeyError, IndexError, TypeError, OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        cli.error(str(error))


if __name__ == "__main__":
    main()

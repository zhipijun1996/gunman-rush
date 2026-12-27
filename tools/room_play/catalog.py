"""Check run.gd room sources and view registrations, optionally exercising the live entry."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools.room_play import replay

ROOMS = Path("production/rooms/play")
HOST = Path("production/game/room_play")
VIEWS = HOST / "views"
TREASURE_VIEW = VIEWS / "treasure_view.gd"
WORLD_VIEW = VIEWS / "world_view.gd"
WORLD = Path("production/rooms/world")
PLAINS = Path("production/rooms/plains")
STAGE = HOST / "stage"
BINDINGS = Path("production/config/imported_world/bindings.json")
# Base scenery without an additional DETAILS observer.
BASE_VIEWS = {"plain", "meadow"}
BRANCHES = {"P05", "P19"}
ROOM_TESTS = {"P03": "room_play_p03_views", "P04": "room_play_p04",
              "P05": "room_play_p05_views", "P12": "room_play_p12"}
# Each reward room's suite also exercises the passage from its approach.
REWARD_APPROACHES = {"P16": "P02", "P17": "P04", "P20": "P19"}
# Native world documents with a trial assembly in the play host.
RETURN_ROOMS = {"P13", "P14", "P15"}
STAGED = {
    "P13": ["room_play_p13", "room_play_p13_views"],
    "P14": ["room_play_p14", "room_play_p14_views"],
    "P15": ["room_play_p15", "room_play_p15_views"],
    "P21": ["room_play_p21", "room_play_p21_views"],
    "P18": ["room_play_p18", "room_play_p18_views"],
    "P09": ["room_play_p09", "room_play_p09_views", "room_play_p09_seams"],
    "P10": ["room_play_p10", "room_play_p10_views"],
    "P11": ["room_play_p11", "room_play_p11_views", "room_play_p11_hopper", "room_play_p11_coin"],
    "P08": ["room_play_p08_layout", "room_play_p08", "room_play_p08_seams"],
    **{key: [f"room_play_{key.lower()}"] for key in REWARD_APPROACHES},
}
STAGED_SCENERY = {"P08", "P09", "P10", "P11", "P21", "P18", "P22", *RETURN_ROOMS, *REWARD_APPROACHES}
# The ordinary room loads its encounter from the bound world document.
# No per-room assembly is installed by WorldGameHost for this room.
ORDINARY = {"P22"}
NATIVE = {
    "P06": ["plains_p06", "plains_p06_coins"],
    "P07": ["plains_p07", "plains_p07_retry"],
    "P22": ["room_play_p22", "room_play_p22_views", "plains_p10", "plains_windkeeper", "plains_windkeeper_retry", "world_encounters"],
    **STAGED,
}


def unique(items):
    value = {}
    for key, row in items:
        if key in value:
            raise ValueError(f"duplicate key: {key}")
        value[key] = row
    return value


def constant(path, name):
    """Runtime registries are literal dictionaries, with optional local preloads."""
    code = (ROOT / path).read_text()
    match = re.search(rf"(?m)^(?:const|static var)\s+{name}\s*:?=\s*(\{{[^{{}}]*\}})", code)
    if not match:
        raise ValueError(f"expected a literal dictionary for {path} {name}")
    literal = re.sub(r",\s*}", "}", match[1])
    if name == "ENTRIES":
        return json.loads(literal, object_pairs_hook=unique)
    # Require preloads, not strings which would only fail at .new() during a visit.
    data = re.sub(r'preload\(("[\w./-]+\.gd")\)', r'{"script":\1}', literal)
    scripts = json.loads(data, object_pairs_hook=unique)
    for key, row in scripts.items():
        if not isinstance(row, dict) or "script" not in row:
            raise ValueError(f"{name}/{key}: expected a local script preload")
        require(path.parent / row["script"])
    return {key: row["script"] for key, row in scripts.items()}


def source(room):
    if "room_id" in room:
        return WORLD / (room["room_id"] + ".json")
    return ROOMS / (room["id"] + ".json")


def assembly(key):
    if key in ORDINARY:
        return None
    if key in STAGED:
        return STAGE / (key.lower() + ".gd")
    return PLAINS / key.lower() / "room.gd"


def scenery(key):
    if key == "P10":
        return STAGE / "p10_view.gd"
    if key == "P11":
        return STAGE / "p11_land.gd"
    return VIEWS / (key.lower() + ".gd")


def treasure_art():
    studies = constant(TREASURE_VIEW, "STUDIES")
    finished = constant(TREASURE_VIEW, "FINISHED")
    if studies != {key: scenery(key).name for key in REWARD_APPROACHES}:
        raise ValueError("mismatched reward room studies")
    for key, script in finished.items():
        if key not in studies or script != "treasures/" + studies[key]:
            raise ValueError(f"{key}: mismatched reward room artwork")
    return finished


def world_art():
    """Only bound world visits without their own finished-art selector can opt in."""
    finished = constant(WORLD_VIEW, "FINISHED")
    invalid = finished.keys() - ((STAGED.keys() | ORDINARY) - {"P08", *REWARD_APPROACHES})
    if invalid:
        raise ValueError(f"invalid world view registration: {sorted(invalid)}")
    return finished


def art_paths(rooms):
    art = constant(VIEWS / "setup.gd", "ART")
    if rooms.keys() & REWARD_APPROACHES.keys():
        art.update(treasure_art())
    if rooms.keys() & (STAGED.keys() | ORDINARY):
        art.update(world_art())
    return art


def require(path):
    file = ROOT / path
    if path.is_absolute() or not file.is_file() or file.resolve() != file:
        raise ValueError(f"missing or non-local source: {path}")


def documents():
    entries = constant(STAGE / "host.gd", "ENTRIES")
    details = constant(VIEWS / "setup.gd", "DETAILS")
    art = constant(VIEWS / "setup.gd", "ART")
    for path in (HOST / "run.gd", VIEWS / "scenery.gd", VIEWS / "geometry.gd", STAGE / "geometry.gd"):
        require(path)
    rooms = {}
    for path in sorted((ROOT / ROOMS).glob("*.json")):
        require(path.relative_to(ROOT))
        room = json.loads(path.read_bytes(), object_pairs_hook=unique)
        key = path.stem
        if not key.isidentifier() or room.get("id") != key or "room_id" in room or key in entries:
            raise ValueError(f"duplicate or mismatched room ID: {path}")
        if room.get("view") not in BASE_VIEWS | details.keys():
            raise ValueError(f"{key}: unknown view {room.get('view')}")
        if not room.get("entrance") or not isinstance(room["entrance"], dict):
            raise ValueError(f"{key}: missing entrance")
        for alias, entry in room.get("aliases", {}).items():
            if entry not in room["entrance"] or alias in room["entrance"]:
                raise ValueError(f"{key}: invalid entrance alias {alias}")
        rooms[key] = room
    unknown = art.keys() - rooms.keys()
    if unknown:
        raise ValueError(f"ART requires a local play document: {sorted(unknown)}")
    for key, room in rooms.items():
        edges = {row[0] for group in ("sides", "wells") for row in room[group]}
        for edge, (target, entry) in room["links"].items():
            other = rooms.get(target, {})
            landing = other.get("aliases", {}).get(entry, entry)
            if edge not in edges or landing not in other.get("entrance", {}):
                raise ValueError(f"{key}/{edge}: invalid link to {target}/{entry}")
    bindings = json.loads((ROOT / BINDINGS).read_bytes(), object_pairs_hook=unique)["rooms"]
    for key, entry in entries.items():
        binding = bindings.get(key, {})
        if (not key.isidentifier() or binding.get("status") != "authored" or
                binding.get("document_path") != f"res://rooms/world/{key}.json"):
            raise ValueError(f"{key}: invalid world binding")
        if key not in ORDINARY:
            require(assembly(key))
        if key in STAGED_SCENERY:
            require(scenery(key))
        path = WORLD / (key + ".json")
        require(path)
        room = json.loads((ROOT / path).read_bytes(), object_pairs_hook=unique)
        if room["room_id"] != key or len(room["exits"].get(entry, {}).get("spawn", [])) != 2:
            raise ValueError(f"{key}: invalid world source or entry {entry}")
        rooms[key] = room
    missing = (BRANCHES | ROOM_TESTS.keys() | set(replay.ROOMS.values())) - (rooms.keys() - entries.keys())
    missing.update(NATIVE.keys() - entries.keys())
    if missing:
        raise ValueError(f"missing registered room sources: {sorted(missing)}")
    treasure_art()
    world_art()
    return dict(sorted(rooms.items()))


def registry(rooms):
    entries = constant(STAGE / "host.gd", "ENTRIES")
    art = art_paths(rooms)
    index = {}
    for key, room in rooms.items():
        entry = entries[key] if key in entries else next(iter(room["entrance"]))
        view = "formal" if key in entries else room["view"]
        index[key] = dict(source=str(source(room)), entry=entry, view=view, alternate="geometry")
        if key == "P22":
            index[key]["flags"] = ["H"]
        if key in STAGED:
            index[key]["assembly"] = str(assembly(key))
        if key in STAGED_SCENERY:
            index[key]["scenery"] = str(scenery(key))
        if key == "P08":
            index[key]["art"] = str(VIEWS / "town/finished/room.gd")
        if key in art:
            index[key]["art"] = str(VIEWS / art[key])
    return index


def confirmable(key, rows, diff):
    # Only the known P05 east sentry wall contact qualifies for a fresh-process comparison.
    return (key == "P05" and all(len(row["enemies"]) > 4 and row["enemies"][4]["uid"] == "east_fan" for row in rows)
            and bool(diff["fields"]) and all(path in ("enemies[4].x", "enemies[4].y")
            and change.get("max_abs", 1) <= .01 for path, change in diff["fields"].items()))


def verify_views(rows, swap, key):
    for tick, row in enumerate(rows):
        expected = "geometry" if swap and not 2 <= tick < 6 else "formal"
        if row.pop("view") != expected:
            raise ValueError(f"{key}: wrong view at tick {tick}")


def fresh_pair(cmd, requests, home):
    traces = []
    for args in requests:
        trace = home / ("fresh-" + Path(args[3]).name)
        result = subprocess.run([*cmd, *args[:3], str(trace), *args[4:]], cwd=ROOT, timeout=300,
                                env={**os.environ, "HOME": str(home)}, text=True,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        if result.returncode or "ERROR:" in result.stdout:
            raise RuntimeError(result.stdout[-3000:])
        rows = json.loads(trace.read_bytes())
        verify_views(rows, len(traces) == 1, "P05")
        traces.append(rows)
    if len(traces[0]) != 8 or traces[0] != traces[1]:
        raise ValueError(f"P05: independent comparison failed: {replay.compare(*traces)}")
    print("P05: independent views match exactly", file=sys.stderr)


def smoke(index, selected):
    """Use run.gd's real server, including changes of host; do not record footage."""
    with tempfile.TemporaryDirectory() as tmp:
        home = Path(tmp).resolve()
        inbox, keys, log = home / "request.json", home / "keys.json", home / "godot.log"
        replay.write(keys, [[8, ""]])
        cmd = ["godot", "--headless", "--fixed-fps", "60", "--path", "production",
               "--script", "res://game/room_play/run.gd", "--", f"server={inbox}"]
        retry = []
        with log.open("w") as stream, log.open("rb") as reader:
            server = subprocess.Popen(cmd, cwd=ROOT, env={**os.environ, "HOME": str(home)},
                                      stdout=stream, stderr=subprocess.STDOUT)
            try:
                for key in selected:
                    item = index[key]
                    pair = []
                    for swap in (False, True):
                        trace = home / f"{key}-{swap}.json"
                        flags = ["view=geometry", "toggle=2,6"] if swap else []
                        pair.append([key, item["entry"], str(keys), str(trace), "chain", "capture",
                                     *item.get("flags", []), *flags])
                        replay.request(inbox, pair[-1])
                        replay.wait_for(server, reader, trace)
                        rows = json.loads(trace.read_bytes())
                        if len(rows) != 8 or any(row["room"] != key for row in rows):
                            raise ValueError(f"{key}: wrong room or incomplete trace")
                        verify_views(rows, swap, key)
                        if not swap:
                            original = rows
                        elif rows != original:
                            diff = replay.compare(original, rows)
                            if not confirmable(key, rows, diff):
                                raise ValueError(f"{key}: changing view changed the trace: {diff}")
                            print(f"{key}: server difference {diff}", file=sys.stderr, flush=True)
                            retry = pair
                replay.request(inbox, ["quit"])
                replay.wait_for(server, reader, timeout=30)
            except (RuntimeError, TimeoutError) as error:
                raise RuntimeError(f"{error} {log.read_text()[-3000:]}") from error
            finally:
                if server.poll() is None:
                    server.kill()
                    server.wait()
        if retry:
            fresh_pair(cmd[:-1], retry, home)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--smoke", action="store_true", help="compare two eight-tick runs per room")
    cli.add_argument("rooms", nargs="*", help="limit output and smoke test, e.g. P02 P19")
    args = cli.parse_args()
    try:
        index = registry(documents())
        selected = list(dict.fromkeys(args.rooms or index))
        result = {key: index[key] for key in selected}
        if args.smoke:
            smoke(index, selected)
        print(json.dumps(result, ensure_ascii=False))
    except (KeyError, IndexError, TypeError, ValueError, OSError, RuntimeError, subprocess.TimeoutExpired) as error:
        cli.error(str(error))


if __name__ == "__main__":
    main()

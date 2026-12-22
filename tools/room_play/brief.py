"""Plan a post-selection technical handoff. Paths are repository-relative."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools import work_roles
from tools.room_play import replay

ROOMS = Path("production/rooms/play")
HOST = Path("production/game/room_play")
LIB = HOST / "library"
VIEWS = HOST / "views"
BELL = {LIB / "bell.gd", LIB / "bell_art.gd"}
WATERSIDE = VIEWS / "waterside.gd"
ROLES = ("engineer", "enemy", "integration", "system_review")


def documents():
    rooms = {}
    for path in sorted((ROOT / ROOMS).glob("*.json")):
        room = json.loads(path.read_bytes())
        if room["id"] != path.stem:
            raise ValueError(f"room ID mismatch: {path}")
        rooms[room["id"]] = room
    if not rooms:
        raise ValueError("no playable rooms")
    return rooms


def enemy_parts(room):
    for row in room.get("enemies", []):
        if row.get("variant") == "fixed_dive":
            yield LIB / "fixed_dive.gd"
        if row.get("variant") == "interruptible":
            yield LIB / "interruptible_sentry.gd"
        if row.get("skin") == "finch":
            yield LIB / "finch.gd"
        if row.get("skin") == "bell":
            yield from BELL


def components(room):
    """Optional slots only. Common code (including shared validation) falls back to all."""
    paths = set(enemy_parts(room))
    paths.add(ROOMS / (room["id"] + ".json"))
    if "gun" in room:
        paths.add(LIB / "sidearm_pickup.gd")
    if "shortcut" in room:
        paths.add(LIB / "forest_shortcut.gd")
    if room["view"] == "canal":
        # The guide chick uses the shared brush even without an adult sentry.
        paths.update(BELL, [WATERSIDE])
    if room["view"] == "terraces":
        paths.add(VIEWS / "plumes.gd")
    if any(row.get("skin") == "straw" for row in room.get("devices", [])):
        paths.add(LIB / "straw_screen.gd")
    return paths


def checked(path):
    file = ROOT / path
    source = any(path.is_relative_to(base) for base in (ROOMS, "production/game", "production/config/world_elements"))
    if (not source or file.resolve() != file or
            path.suffix not in {".json", ".gd", ".tscn", ".tres"} or not file.is_file()):
        raise ValueError(f"expected a local production source: {path}")
    return path


def packet(role, changed, rooms, cases, extra=(), expand=False):
    if role not in ROLES or not changed:
        raise ValueError("specify a technical role and changed files after selection")
    files = set(map(checked, changed))
    slots = {key: components(room) for key, room in rooms.items()}
    impact, shared = {}, []
    for path in sorted(files):
        users = [key for key in rooms if path in slots[key]]
        if not users:
            shared.append(str(path))
        impact[str(path)] = users or list(rooms)
    affected = set(rooms) if expand else set().union(*impact.values())
    if role in ("enemy", "engineer") and (WATERSIDE in files or files & BELL):
        files.update(BELL)
        if any(WATERSIDE in slots[key] for key in affected):
            files.add(WATERSIDE)
    files.update(map(checked, extra))
    reuse = {}
    for key in sorted(affected):
        document = ROOMS / (key + ".json")
        files.add(document)
        choices = slots[key] - {document}
        if rooms[key].get("devices"):
            choices.add(LIB / "devices.gd")
        if rooms[key].get("enemies"):
            choices.add(LIB / "encounters.gd")
        reuse[key] = sorted(str(path.relative_to(HOST)) for path in choices)
        if role == "enemy":
            files.add(LIB / "encounters.gd")
            files.update(enemy_parts(rooms[key]))
        elif role == "engineer" and rooms[key].get("devices"):
            files.update([LIB / "setup.gd", LIB / "devices.gd"])
        elif role == "system_review":
            files.add(HOST / "session.gd")
    route = work_roles.route(role)
    read = route["read"] + sorted(map(str, files))
    fingerprint = sha256()
    for name in read:
        fingerprint.update(name.encode() + b"\0" + sha256((ROOT / name).read_bytes()).digest())

    # Use every receipt for each consumer, including failures and controls.
    selected, covered = [], set()
    for name, case in cases.items():
        touched = {case.args[0]} if name != "chain" else {row["room"] for row in case.rows}
        if touched & affected:
            selected.append(name)
            if name != "chain":
                covered.update(touched)
    if selected and len(selected) == len(cases):
        selected = ["all"]
    command = "python3 tools/room_play/replay.py --server --confirm -q " + " ".join(selected)
    return dict(role=role, skill=route["skill"], read=read, sha256=fingerprint.hexdigest(),
                impact=impact, shared_or_unknown=shared, rooms=sorted(affected), reuse=reuse,
                replay=command if selected else None,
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
    return dict(selected=count(inputs), full=count(full))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("role", choices=ROLES)
    cli.add_argument("--changed", action="append", type=Path, required=True)
    cli.add_argument("--include", action="append", type=Path, default=[], help="additional read-only source")
    cli.add_argument("--all", action="store_true", help="expand room and replay coverage")
    cli.add_argument("--measure", action="store_true", help="print input sizes instead of the handoff")
    args = cli.parse_args()
    try:
        plan = packet(args.role, args.changed, documents(), replay.references(), args.include, args.all)
        print(json.dumps(measure(plan) if args.measure else plan, ensure_ascii=False))
    except (KeyError, OSError, ValueError) as error:
        cli.error(str(error))


if __name__ == "__main__":
    main()

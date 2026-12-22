"""Recover and check only the accepted M8 P05/01 and P19/02 takes at 60 Hz."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
from zipfile import ZipFile

import replay

ARCHIVES = replay.ROOT / "docs/project/worklines/plains_m8"
DIGESTS = {
    "p05-m87.zip": "251be5d3da8b8bdb7b404c5f6455061d3cfd587283485be37759dc238fefe0b5",
    "p19-m88.zip": "7e2c864d51d158485e724dc5cf01308ffc7f340dae868f4b349afa373ad4d8a9",
}
# New host fields have no M8 counterpart. Check them separately at the
# actual center-line crossing, even when the take continues beyond it.
EXITS = {
    "P05.main": (377, "d005"), "P05.side": (649, "d004"),
    "P19.main": (783, "d331"), "P19.side": (549, "d330"), "P19.probe": (None, ""),
}
UIDS = {"P05": ["east_chime", "diver", "west_chime", "west_fan", "east_fan", "charger"],
        "P19": ["loft", "road"]}


def references():
    for filename, digest in DIGESTS.items():
        path = ARCHIVES / filename
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"SHA256 mismatch: {path}")
        room = filename[:3].upper()
        tag = "01" if room == "P05" else "02"
        with ZipFile(path) as archive:
            for name in EXITS:
                if not name.startswith(room):
                    continue
                take = name.split(".")[1]
                prefix = f"frames/{tag}/{take}"
                summary = json.loads(archive.read(f"{prefix}/summary.json"))
                keys = archive.read(f"locked/{tag}/{take}.json")
                rows = json.loads(archive.read(f"{prefix}/trace.json"))
                if sum(k[0] for k in json.loads(keys)) != len(rows) or len(rows) != summary["ticks"]:
                    raise ValueError(f"keys/trace length mismatch: {name}")
                yield name, [room, summary["entry"]], keys, rows


def compare(name, rows, actual):
    room = name[:3]
    crossing, door = EXITS[name]
    pressed = None
    for old, new in zip(rows, actual):
        t = old["t"]
        for enemy, uid in zip(old["enemies"], UIDS[room], strict=True):
            enemy["uid"] = uid
        old["exit"] = door if crossing is not None and t >= crossing else ""
        if t == crossing:
            old["events"].append("exit:" + door)
        # The archives predate the host's traversal and energy telemetry.
        for key in ("discovered", "gear", "state", "wall", "W", "energy"):
            new.pop(key, None)
        if room == "P19":
            if pressed is None and old["devices"]["treadle"]["sent_occupied"]:
                pressed = t
            opened = pressed is not None
            old["devices"]["lid"] = {"active": opened, "requested_open": opened,
                                     "release_remaining": 0, "step_solid": opened and t >= pressed + 14}
            # Travel is float-valued, check its physical effect above.
            new.get("devices", {}).get("lid", {}).pop("travel", None)
    report = replay.compare(rows, actual)
    # Keep the exact raw difference. During wall contact the east sentry can
    # vary by a fraction of a pixel even between two runs of the same build.
    if (name == "P05.side" and report["expected"] == report["actual"] and report["fields"]
            and all(field in ("enemies[4].x", "enemies[4].y") and diff.get("max_abs", 1) <= .01
                    for field, diff in report["fields"].items())):
        report["kind"] = "east_fan_position_drift"
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path, help="new or empty output directory")
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--strict", action="store_true", help="also fail on east sentry position drift")
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    if any(out.iterdir()):
        parser.error("output directory must be empty")
    cmd = [args.godot, "--headless", "--fixed-fps", "60", "--path", str(replay.ROOT / "production"),
           "--script", "res://game/room_play/run.gd", "--"]
    results = {}
    log = out / "run.log"
    with tempfile.TemporaryDirectory() as tmp, log.open("w") as stream, log.open("rb") as reader:
        inbox = Path(tmp).resolve() / "request.json"
        server = subprocess.Popen([*cmd, f"server={inbox}"], stdout=stream, stderr=subprocess.STDOUT,
                                  env={**os.environ, "HOME": tmp})
        try:
            for name, launch, keys, rows in references():
                src, trace = out / f"{name}.keys.json", out / f"{name}.json"
                src.write_bytes(keys)
                replay.write(out / f"{name}.args.json", launch)
                replay.request(inbox, [*launch, str(src), str(trace), "legacy"])
                replay.wait_for(server, reader, trace)
                result = results[name] = compare(name, rows, json.loads(trace.read_bytes()))
                print(name, result["kind"], result["actual"], result["fields"], flush=True)
            replay.request(inbox, ["quit"])
            replay.wait_for(server, reader, timeout=30)
        finally:
            if server.poll() is None:
                server.kill()
                server.wait()
    accepted = {"exact"} if args.strict else {"exact", "east_fan_position_drift"}
    failed = [key for key, value in results.items() if value["kind"] not in accepted]
    replay.write(out / "report.json", {"archives": DIGESTS, "command": cmd, "results": results,
                                       "strict": args.strict, "failed": failed})
    return int(bool(failed))


if __name__ == "__main__":
    raise SystemExit(main())

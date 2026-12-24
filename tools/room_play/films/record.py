"""Replay and capture one continuous JPEG sequence per room and view."""
import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
GAME = ROOT / "production"
VIEWS = ("toggle", "formal", "geometry")


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def sources(room):
    # The stage uses WorldGameHost, independent of the opening rooms' visit renderer.
    files = [GAME/"project.godot", HERE / f"{room}.json"]
    for folder in ("game", "rooms", "scripts", "config", "resources", "assets", "shaders"):
        for path in (GAME/folder).rglob("*"):
            if not path.is_file() or path.suffix == ".uid":
                continue
            if "room_play" in path.parts and path.name not in ("run.gd", "replay.gd") and "stage" not in path.parts:
                continue
            if "play" in path.relative_to(GAME).parts[:2] and folder == "rooms":
                continue
            files.append(path)
    return {str(p.relative_to(ROOT)): digest(p) for p in sorted(files)}


def write(path, obj):
    path.write_text(json.dumps(obj, indent=2, ensure_ascii=False) + "\n")


def read(path):
    return json.loads(path.read_bytes())


def record(base, room, view):
    case = read(HERE / f"{room}.json")
    start = case["first"]
    folder = base / f"{room}-{view}"
    folder.mkdir()
    for name in ("raw", "home"):
        (folder/name).mkdir()
    write(folder/"keys.json", case["keys"])
    env = dict(os.environ, HOME=str(folder/"home"))
    for k in ("XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME", "GUNMAN_DATA_HOME"):
        env.pop(k, None)
    command = ["godot", "--path", str(GAME), "--fixed-fps", "60", "--display-driver", "x11",
               "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--disable-vsync",
               "--resolution", "960x540", "--script", "res://game/room_play/run.gd", "--",
               room.upper(), case["entry"], str(folder/"keys.json"), str(folder/"trace.json"),
               "capture", f"frames={folder}/raw", "step=2", f"from={start}"]
    if view == "toggle":
        command.append("toggle=" + ",".join(map(str, case["toggle"])))
    elif view == "geometry":
        command.append("view=geometry")
    print(folder, flush=True)
    write(folder/"command.json", command)
    with (folder/"godot.log").open("wb") as log:
        job = subprocess.run(command, stdout=log, stderr=subprocess.STDOUT, env=env)
    write(folder/"exit.json", job.returncode)
    job.check_returncode()
    if "ERROR:" in (folder/"godot.log").read_text():
        raise ValueError(folder)
    n = sum(k[0] for k in case["keys"])
    frames = {f"{i//2:05}.jpg" for i in range(start,n,2)}
    if len(read(folder/"trace.json")) != n or {p.name for p in (folder/"raw").iterdir()} != frames:
        raise ValueError(f"Incomplete trace or images in {folder}")
    write(folder/"hashes.json", {str(p.relative_to(folder)): digest(p)
                                for p in sorted([*folder.glob("*.*"), *(folder/"raw").glob("*.jpg")])})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("room", choices=("p06", "p07"))
    args = parser.parse_args()
    base = args.out.resolve()
    base.mkdir()
    room = args.room
    start = sources(room)
    write(base/"source.json", start)
    write(base/"version.json", dict(script=digest(Path(__file__)),
          base=subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
          godot=subprocess.check_output(["godot", "--version"], text=True).strip()))
    for view in VIEWS:
        record(base, room, view)
        if sources(room) != start:
            raise ValueError("Source drift")
    write(base/"complete.json", True)


if __name__ == "__main__":
    main()

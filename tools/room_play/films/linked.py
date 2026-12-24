"""Capture a single, uninterrupted three-room touch route under X11."""
import argparse
import os
from pathlib import Path
import subprocess

from record import GAME, HERE, ROOT, digest, write, read


def sources():
    files = [GAME/"project.godot", HERE/"linked.gd"]
    for name in ("plains_touch_driver","plains_route_driver","plains_p06","plains_p07","room_play_world"):
        files.append(GAME/"tests"/f"{name}.gd")
    for folder in ("game","resources","scripts","assets","config","rooms","scenes","terrain47","shaders"):
        files.extend(p for p in (GAME/folder).rglob("*") if p.is_file() and p.suffix != ".uid")
    unused = {GAME/"game/room_play/views/dawn"/name for name in ("waking.gd","canal.gd","terraces.gd","cistern.gd")}
    return {str(p.relative_to(ROOT)):digest(p) for p in sorted(files) if p not in unused}


def capture(base):
    base.mkdir()
    raw, home = base/"raw", base/"home"
    raw.mkdir()
    home.mkdir()
    env = dict(os.environ, HOME=str(home), LIBGL_ALWAYS_SOFTWARE="1", LP_NUM_THREADS="2")
    for key in ("XDG_DATA_HOME","XDG_CONFIG_HOME","XDG_CACHE_HOME","GUNMAN_DATA_HOME"):
        env.pop(key, None)
    before = sources()
    write(base/"source.json",before)
    command = ["godot","--path",str(GAME),"--fixed-fps","60","--display-driver","x11",
               "--rendering-driver","opengl3","--audio-driver","Dummy","--disable-vsync",
               "--resolution","960x540","--script",str(HERE/"linked.gd"),"--",str(base)]
    write(base/"version.json",dict(command=command,driver=digest(Path(__file__)),
          base=subprocess.check_output(["git","rev-parse","HEAD"],cwd=ROOT,text=True).strip(),
          godot=subprocess.check_output(["godot","--version"],text=True).strip(),
          source_sha256=digest(base/"source.json")))
    with (base/"godot.log").open("wb") as log:
        job = subprocess.run(command,env=env,stdout=log,stderr=subprocess.STDOUT)
    write(base/"exit.json",job.returncode)
    after = sources()
    drift = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
    write(base/"drift.json",drift)
    job.check_returncode()
    output = (base/"godot.log").read_text()
    if drift or "ERROR:" in output or "LINKED CAPTURE failures=0" not in output:
        raise ValueError((drift,output[-600:]))
    count = len(read(base/"trace.json")["rows"])
    if count%2 or {p.name for p in raw.iterdir()} != {f"{i:05}.jpg" for i in range(count//2)}:
        raise ValueError("Incomplete sequence")
    write(base/"hashes.json",{str(p.relative_to(base)):digest(p) for p in sorted([*raw.iterdir(),*base.glob("*.*")])})
    write(base/"complete.json",True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination",type=Path)
    capture(parser.parse_args().destination.resolve())

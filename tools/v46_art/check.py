"""Validate the independent visual lab, optionally render review frames with a display."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from room_review.production_sources import ROOT, World, read_json
from room_review.world_graph import require


def validate():
    world = World()
    data = read_json(HERE / "field.json")
    require({k: v[0] for k,v in data["regions"].items()} ==
            {r["id"]: r["name"] for r in world.data["regions"]}, "region drift")
    require(set(data["plains"]) == {k for k,r in world.rooms.items() if r["region"] == "P"},
            "plains room drift")
    study = read_json(HERE / "study.json")
    require(study["room"] in data["plains"], "unknown study")
    files = set()
    for line in (HERE / "sources.sha256").read_text().splitlines():
        expected, name = line.split()
        path = HERE / name
        require(hashlib.sha256(path.read_bytes()).hexdigest() == expected, f"art changed {name}")
        files.add(path.stem)
    require(files == set(study["images"]) | {"mill","station","canal"}, "missing art")
    ids = {p["id"] for p in study["layers"]}
    require(len(ids) == len(study["layers"]) and ids >= set(study["feet"]), "layer IDs")
    for layer in study["layers"]:
        w,h = study["images"][layer["texture"]]
        x,y,a,b = layer.get("region",[0,0,w,h])
        require(0 <= x < x+a <= w and 0 <= y < y+b <= h, "atlas bounds")
        require(0 <= layer["depth"] <= 1 and min(layer["rect"][2:]) > 0, "plane size or depth")
        if layer["id"] in ("courier","weevil","shore","carrier"):
            require(layer["depth"] == 1, "play plane must track collision")
    last = -1
    for x,right,y,owner in study["ledges"]:
        require(last < x < right <= study["view"][0] and owner in ids, "ledge overlap")
        last = right
    print("Art sources OK",len(files),"regions",len(data["regions"]),"rooms",len(data["plains"]))


def run(capture):
    validate()
    cmd = ["bash","tools/godot.sh","--path","production","--audio-driver","Dummy"]
    if not capture:
        cmd += ["--headless"]
    cmd += ["--script",str(HERE/"study.gd"),"--",str(HERE)]
    if capture:
        capture.mkdir(parents=True, exist_ok=True)
        cmd.append(str(capture.resolve()))
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=90)
    out = p.stdout + p.stderr
    print(out.strip())
    if p.returncode or "V46 ART failures=0" not in out or "ERROR:" in out:
        raise SystemExit(1)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--capture", type=Path)
    run(parser.parse_args().capture)

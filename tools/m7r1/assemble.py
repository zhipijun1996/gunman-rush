#!/usr/bin/env python3
"""Stage the fixed P11 interface and a new candidate in a private runtime lab."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import runpy
import shutil
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BUILD = ROOT / "build/m7-r1"
COMMON = HERE.parent / "m7"
MARK = ".m7r1-staged"
ROOM = Path("rooms/world/P11.json")
sys.dont_write_bytecode = True
shared = runpy.run_path(str(COMMON / "assemble.py"))
HOST = shared["HOST"]
SOURCE = shared["SOURCE"]


def neutral_document():
    # Only fixed world interfaces are imported. In particular the start is
    # derived from a door and no authored entity reaches the new builder.
    source = json.loads((SOURCE / ROOM).read_text())
    doc = {k: source[k] for k in ("schema", "room_id", "save_layout_version", "bounds", "exits", "camera")}
    root = source["root"]
    props = {k: root["properties"][k] for k in ("region_id", "terrain_material")}
    props["start_point"] = doc["exits"]["d013"]["spawn"].copy()
    doc["root"] = dict(definition_id=root["definition_id"], definition_version=root["definition_version"], properties=props)
    doc.update(entities={}, actions=[], sites={}, scenery={})
    return doc


def stage(lab, module):
    doc = neutral_document()
    fixed = {k: doc[k] for k in ("schema", "room_id", "save_layout_version", "bounds", "exits", "camera")}
    contract = json.dumps(fixed, sort_keys=True)
    runpy.run_path(str(module))["apply"](doc)
    if json.dumps({k: doc[k] for k in fixed}, sort_keys=True) != contract:
        raise ValueError("Changed P11 world contract")
    chest = doc["entities"].get("lee_coins", {})
    if (chest.get("definition_id") != "interaction.coin_chest"
            or chest["properties"].get("cache_id") != "scatter22_P11"
            or chest["properties"].get("amount", 0) != 0):
        raise ValueError("Missing original lee_coins / scatter22_P11 currency source")
    shared["link_source"](lab, [HOST, ROOM])
    shutil.copytree(COMMON / "host", lab / "m7")
    extension = module.with_name("P11_scene.gd")
    if extension.exists():
        shutil.copyfile(extension, lab / "m7" / extension.name)
    (lab / ROOM).write_text(json.dumps(doc, ensure_ascii=False, allow_nan=False, indent=2) + "\n")
    anchor = "\t_install_plains(active)\n"
    original = (SOURCE / HOST).read_text()
    if original.count(anchor) != 1:
        raise ValueError("Production host hook moved")
    inject = '\tif id == "P11" and active.interior_id.is_empty():\n\t\tpreload("res://m7/gray.gd").mount(active)\n'
    (lab / HOST).write_text(original.replace(anchor, anchor + inject))
    digest = hashlib.sha256()
    for file in [lab / HOST, lab / ROOM, *sorted((lab / "m7").glob("*.gd"))]:
        digest.update(file.read_bytes())
    return digest.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lab", default="lab")
    args = parser.parse_args()
    if not re.fullmatch("[a-zA-Z0-9_-]+", args.lab):
        parser.error("Use a simple lab name")
    BUILD.mkdir(parents=True, exist_ok=True)
    dest = BUILD / args.lab
    if dest.is_symlink() or (dest.exists() and not (dest / MARK).is_file()):
        parser.error(f"Refusing to replace unrelated directory {dest}")
    with tempfile.TemporaryDirectory(dir=BUILD) as tmp:
        lab = Path(tmp)
        version = stage(lab, HERE / "rooms/P11.py")
        (lab / MARK).write_text(version + "\n")
        if dest.exists():
            shutil.rmtree(dest)
        lab.rename(dest)
    print(dest.relative_to(ROOT), "P11", version)


if __name__ == "__main__":
    main()

"""Name Web packs by content so cached assets cannot mix two main builds."""
import hashlib
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
revision = (root / "version.txt").read_text().strip()
for folder in (root, root / "review/play"):
    pack = folder / "index.pck"
    checksum = hashlib.sha256(pack.read_bytes()).hexdigest()
    name = f"index.{checksum[:16]}.pck"
    page = folder / "index.html"
    html = page.read_text()
    if html.count('"index.pck"') != 1 or html.count("const GODOT_CONFIG = {") != 1:
        raise ValueError("Unexpected Godot Web shell")
    if ("jumpReview" in html) != (folder != root):
        raise ValueError("Review controls must be exclusive to the review export")
    html = html.replace('"index.pck"', json.dumps(name))
    html = html.replace("const GODOT_CONFIG = {", 'const GODOT_CONFIG = {"mainPack":"' + name + '",')
    page.write_text(html)
    pack.rename(folder / name)
    info = {"source_commit": revision, "pack": name, "sha256": checksum,
            "size": (folder / name).stat().st_size, "review": folder != root}
    (folder / "build-info.json").write_text(json.dumps(info, indent=2) + "\n")

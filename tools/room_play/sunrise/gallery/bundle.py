"""Common layout for a static site and a local, optionally room-only archive."""
import copy
import hashlib
import json
import re

from page import render


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def hash_bytes(content):
    return hashlib.sha256(content).hexdigest()


def checksum_list(hashes):
    return "".join(f"{sha}  {name}\n" for name, sha in sorted(hashes.items())).encode()


def index_files(data):
    return {
        "manifest.json": (json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode(),
        "index.html": render(data).encode(),
    }


def media(data):
    """Unique filenames, relative to index.html. No files from arbitrary source paths."""
    require(data["schema"] == 2 and data["rooms"], "阅览包格式不符")
    result = set()
    for room in data["rooms"]:
        rid = room["id"]
        require(re.fullmatch(r"P(?:0[1-9]|1\d|2[012])", rid), "房号不符")
        if len(data["rooms"]) > 1:
            result.add(rid + ".webp")
        for key, suffix, tag in (("maps", ".png", "room"), ("samples", ".jpg", "view")):
            for i, image in enumerate(room[key], 1):
                base = f"{rid}-{tag}-{i:02d}"
                ext = "-hd.webp" if image.get("encoding") else suffix
                require(image["file"] == base + ext and image["preview"] == base + ".webp", "图片引用不符")
                result.update((image["file"], image["preview"]))
        for part in room["clips"]:
            movie = part["file"]
            require(re.fullmatch(r"film-[a-f0-9]{16}\.mp4", movie)
                    and movie == "film-" + data["films"][movie]["sha256"][:16] + ".mp4", "影片引用不符")
            result.add(movie)
    return result


def subset(data, selected):
    if not selected:
        return data
    result = copy.deepcopy(data)
    rooms = [r for r in result["rooms"] if r["id"] in selected]
    require({r["id"] for r in rooms} == set(selected), "该阅览包未收录指定房间")
    result["rooms"] = rooms
    if len(rooms) < len(data["rooms"]):
        result["preview"] = True
    films = {part["file"] for r in rooms for part in r["clips"]}
    result["films"] = {k: v for k, v in result["films"].items() if k in films}
    items = [item for r in rooms for k in ("maps", "samples", "clips") for item in r[k]]
    indices = sorted({s["take"] for s in items})
    result["takes"] = [result["takes"][i] for i in indices]
    for item in items:
        item["take"] = indices.index(item["take"])
    selected_files = media(result)
    result["previews"] = {k: v for k, v in result["previews"].items() if k in selected_files}
    return result

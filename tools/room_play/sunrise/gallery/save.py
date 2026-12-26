"""Stream a verified site or selected rooms into a local, unmodified-media ZIP."""
import argparse
import hashlib
import json
import re
import shutil
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import quote, urlsplit
from urllib.request import urlopen
from zipfile import ZIP_STORED, ZipFile

from bundle import checksum_list, hash_bytes, index_files, media, require, subset

CHUNK = 1024 * 1024


def reader(source):
    """Only read named members of the supplied site. No project or capture access."""
    url = urlsplit(source)
    if url.scheme in ("http", "https"):
        require(url.hostname and not url.username and not url.password and not url.query and not url.fragment,
                "请给出无身份信息、无参数的目录地址")
        path = url.path.removesuffix("/index.html").rstrip("/") + "/"
        base = url._replace(path=quote(path, safe="/%")).geturl()
        return lambda name: urlopen(base + name, timeout=60)
    root = Path(source).resolve()
    require(root.is_dir(), "未找到本地站点目录")

    def local(name):
        path = root / name
        require(path.is_file() and not path.is_symlink(), f"{name} 不是普通文件")
        return path.open("rb")

    return local


def read_small(open_file, name):
    with open_file(name) as src:
        data = src.read(4 * CHUNK)
        require(len(data) < 4 * CHUNK, "清单大小异常")
        return data


def inventory(open_file, rooms, pin):
    seal = read_small(open_file, "checks.sha256")
    require(not pin or hash_bytes(seal) == pin, "摘要清单与指定版本不符")
    hashes = {}
    for line in seal.decode().splitlines():
        sha, name = line.split("  ", 1)
        require(re.fullmatch(r"[0-9a-f]{64}", sha) and name not in hashes, "摘要清单格式错误")
        hashes[name] = sha
    raw = read_small(open_file, "manifest.json")
    require(hash_bytes(raw) == hashes["manifest.json"], "版本清单未通过核验")
    source = json.loads(raw)
    require(media(source) | {"index.html", "manifest.json"} == hashes.keys(), "来源包文件不符")
    require(hash_bytes(index_files(source)["index.html"]) == hashes["index.html"],
            "网页与本地模板版本不同，请用同版 gallery")
    data = subset(source, rooms)
    selected = media(data)
    sizes = dict(data["previews"])
    sizes.update({name: item["bytes"] for name, item in data["films"].items()})
    sizes.update({pic["file"]: pic["bytes"] for room in data["rooms"] for pic in room["maps"] + room["samples"]})
    require(sizes.keys() == selected and all(type(v) is int and v > 0 for v in sizes.values()), "媒体大小清单不符")
    files = {name: hashes[name] for name in selected}
    generated = index_files(data)
    generated["checks.sha256"] = checksum_list(files | {k: hash_bytes(v) for k, v in generated.items()})
    return data, files, sizes, generated


def stream(src, archive, filename, expected, size):
    digest = hashlib.sha256()
    total = 0
    with archive.open(filename, "w", force_zip64=size >= 2**31) as target:
        while block := src.read(CHUNK):
            total += len(block)
            require(total <= size, f"{filename} 超出预计大小")
            digest.update(block)
            target.write(block)
    require(total == size and digest.hexdigest() == expected, f"{filename} 不完整或版本不符")


def save(source, out, rooms, pin=None, size_only=False):
    open_file = reader(source)
    data, hashes, sizes, generated = inventory(open_file, rooms, pin)
    # Stored ZIP layout: 30 byte local and 46 byte central header per entry, then EOCD.
    lengths = sizes | {k: len(v) for k, v in generated.items()}
    estimate = 22 + sum(v + 76 + 2 * len(k.encode()) for k, v in lengths.items())
    result = dict(rooms=[r["id"] for r in data["rooms"]], films=len(data["films"]),
                  zip_estimate=estimate, checks=hash_bytes(generated["checks.sha256"]))
    if size_only:
        return result
    require(not out.exists() and not out.is_symlink() and out.suffix.lower() == ".zip", "需要新 ZIP 文件名")
    if urlsplit(source).scheme not in ("http", "https"):
        require(not out.resolve().is_relative_to(Path(source).resolve()), "离线包请存放在站点之外")
    out.parent.mkdir(parents=True, exist_ok=True)
    require(shutil.disk_usage(out.parent).free >= estimate, "本地空间不足")
    with TemporaryDirectory(prefix=".gallery-", dir=out.parent) as tmp:
        path = Path(tmp) / "download.zip"
        with ZipFile(path, "x", ZIP_STORED) as archive:
            for name in sorted(hashes):
                with open_file(name) as src:
                    stream(src, archive, name, hashes[name], sizes[name])
            for name, payload in generated.items():
                archive.writestr(name, payload)
        with ZipFile(path) as archive:
            require(archive.testzip() is None, "离线包自检失败")
        result["zip_bytes"] = path.stat().st_size
        require(not out.exists() and not out.is_symlink(), "文件已存在")
        path.rename(out)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", help="本地站点目录或已知的站点地址")
    parser.add_argument("out", type=Path)
    parser.add_argument("--room", action="append", default=[], help="只保存这一房，可多次指定")
    parser.add_argument("--checks", help="校验 checks.sha256 自身的 SHA-256")
    parser.add_argument("--size", action="store_true", help="只取清单估算，不下载媒体")
    args = parser.parse_args()
    print(json.dumps(save(args.source, args.out, args.room, args.checks, args.size), ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, IndexError) as exc:
        sys.exit(f"未通过 · {exc}")

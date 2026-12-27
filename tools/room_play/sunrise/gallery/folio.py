"""Assemble, estimate or check a portable static gallery, without publishing."""
import argparse
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops

from bundle import checksum_list, hash_bytes, index_files, media
from takes import ORDER, NEW, ROOMS, check_map, checks, collect, digest, insist, load, probe


def webp(source, edge):
    with Image.open(source) as image, io.BytesIO() as output:
        image.thumbnail((edge, edge), Image.Resampling.LANCZOS)
        image.convert("RGB").save(output, "WEBP", quality=84 if edge > 300 else 74, method=3)
        return output.getvalue()


def high_res(pic, source, lossless, quality):
    """Optional delivery copy. Never scale the source or relabel a derivative as an original."""
    with Image.open(source) as original, io.BytesIO() as stream:
        original.save(stream, "WEBP", quality=80 if lossless else quality, method=4,
                      lossless=lossless, exact=True)
        if stream.tell() >= pic["bytes"]:
            return None
        stream.seek(0)
        with Image.open(stream) as decoded:
            insist(decoded.size == original.size, "高清副本尺寸发生变化")
            if lossless:
                delta = ImageChops.difference(decoded.convert("RGBA"), original.convert("RGBA"))
                insist(all(maximum == 0 for _, maximum in delta.getextrema()), "无损副本像素不符")
        payload = stream.getvalue()
        pic.update(source_sha256=pic["sha256"], source_bytes=pic["bytes"],
                   file=source_name(pic), encoding="lossless" if lossless else f"q{quality}",
                   bytes=len(payload), sha256=hash_bytes(payload))
        return payload


def source_name(pic):
    return Path(pic["file"]).stem + "-hd.webp"


def layout(plan, partial, photos, quality):
    """Hold only derived copies and text in memory. All originals stay in place."""
    data, originals = collect(plan, partial)
    extra, encoded = {}, {}
    hashes = {name: item["sha256"] for name, item in data["films"].items()}
    for name, film in data["films"].items():
        probe(originals[name], film)
    for room in data["rooms"]:
        if len(data["rooms"]) > 1:
            extra[room["id"] + ".webp"] = webp(originals[room["maps"][0]["file"]], 256)
        for field, edge in (("maps", 1200), ("samples", 780)):
            for pic in room[field]:
                name = pic["file"]
                extra[pic["preview"]] = webp(originals[name], edge)
                if photos == "hq" or (photos == "lossless" and field == "maps"):
                    payload = high_res(pic, originals[name], photos == "lossless", quality)
                    if payload is not None:
                        originals.pop(name)
                        encoded[pic["file"]] = payload
                hashes[pic["file"]] = pic["sha256"]
    data["previews"] = {name: len(value) for name, value in extra.items()}
    extra.update(encoded)
    extra.update(index_files(data))
    hashes.update({name: hash_bytes(value) for name, value in extra.items()})
    insist(hashes.keys() == media(data) | {"index.html", "manifest.json"}, "输出清单不完整")
    extra["checks.sha256"] = checksum_list(hashes)
    return data, originals, extra


def estimate(data, files, extra, destination, limit):
    directory = destination.parent
    while not directory.exists():
        directory = directory.parent
    unit = os.statvfs(directory).f_frsize or 4096
    free = shutil.disk_usage(directory).free
    sizes = {name: f.stat().st_size for name, f in files.items()}
    original = sum(sizes.values())
    sizes.update({k: len(v) for k, v in extra.items()})
    # Logical payload is exact. Block rounding excludes directory metadata and sparse files.
    blocks = sum(((size + unit - 1) // unit) * unit for size in sizes.values())
    total = sum(sizes.values())
    pictures = [pic for r in data["rooms"] for key in ("maps", "samples") for pic in r[key]]
    return dict(rooms=len(data["rooms"]), films=len(data["films"]), files=len(sizes),
                mp4_bytes=sum(movie["bytes"] for movie in data["films"].values()),
                map_bytes=sum(p["bytes"] for r in data["rooms"] for p in r["maps"]),
                sample_bytes=sum(p["bytes"] for r in data["rooms"] for p in r["samples"]),
                reencoded=sum("encoding" in p for p in pictures),
                budget_remaining=limit-blocks if limit is not None else None,
                original_bytes=original, derived_bytes=total-original, bytes=total,
                allocated_estimate=blocks, available=free, fits=free >= blocks and (limit is None or limit >= blocks))


def assemble(plan, out, partial, size_only, photos="original", quality=95, limit=None):
    data, files, extra = layout(plan, partial, photos, quality)
    budget = estimate(data, files, extra, out, limit)
    if size_only:
        return budget
    if limit is not None:
        insist(budget["budget_remaining"] >= 0, f"超过预算 {-budget['budget_remaining']} 字节")
    insist(budget["fits"], f"目标盘空间不足，估计占用 {budget['allocated_estimate']} 字节，剩余 {budget['available']}")
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".folio-", dir=out.parent) as folder:
        stage = Path(folder) / "site"
        stage.mkdir()
        for name, src in files.items():
            shutil.copyfile(src, stage / name)
        for name, value in extra.items():
            (stage / name).write_bytes(value)
        result = verify(stage)
        insist(result["bytes"] == budget["bytes"], "组装后大小不符")
        insist(not out.exists() and not out.is_symlink(), "目标目录已存在")
        stage.rename(out)
    return result


def verify(out):
    insist(out.is_dir() and not out.is_symlink(), "需要普通目录")
    actual = {path.name for path in out.iterdir()}
    insist(all((out / k).is_file() and not (out / k).is_symlink() for k in actual), "包内只可含普通文件")
    files = checks(out, "checks.sha256")
    insist(actual == files.keys() | {"checks.sha256"}, "目录有额外内容")
    data = load(out / "manifest.json")
    insist(media(data) | {"index.html", "manifest.json"} == files.keys(), "文件与清单不一致")
    for name, value in index_files(data).items():
        insist((out / name).read_bytes() == value, f"{name} 与源码或清单不一致")
        insist(not re.search(rb'(?:file|https?|res)://|(?:src|href)="/', value), f"{name} 含外部或本地地址")
    html = (out / "index.html").read_text()
    ids = [r["id"] for r in data["rooms"]]
    insist(ids == [rid for rid in ORDER if not data["preview"] or rid in ids], "缺房或排序错误")
    for rid, room in zip(ids, data["rooms"]):
        insist(room["name"] == ROOMS[rid]["name"] and room["new"] == (rid in NEW)
               and room["maps"] and (data["preview"] or room["samples"] and room["clips"]), f"{rid} 房间信息不完整")
        for pic in room["maps"] + room["samples"]:
            insist(files[pic["file"]] == pic["sha256"] and (out / pic["file"]).stat().st_size == pic["bytes"]
                   and 0 <= pic["take"] < len(data["takes"]), f"{rid} 图片清单不一致")
            if pic.get("encoding"):
                with Image.open(out / pic["file"]) as image:
                    insist(image.format == "WEBP" and list(image.size) == pic["size"], "高清副本尺寸不符")
                    image.load()
            if pic in room["maps"]:
                check_map(rid, *pic["size"], room["bounds"])
        for part in room["clips"]:
            movie = data["films"][part["file"]]
            insist(movie["from_tick"] <= part["tick"] < part["end"] <= movie["until_tick"]
                   and (part["tick"] - movie["from_tick"] + 1) // 2 == part["frame"] < movie["frames"]
                   and (not part["side"] or not part["tick"] and part["side"] in ROOMS[rid]["sides"].values())
                   and 0 <= part["take"] < len(data["takes"]), f"{rid} 影片定位错误")
    for name, movie in data["films"].items():
        insist(files[name] == movie["sha256"], "原片摘要不符")
        probe(out / name, movie)
    for name in media(data):
        insist(name in html, f"网页缺少入口 {name}")
        if name in data["previews"]:
            insist(data["previews"][name] == (out / name).stat().st_size, f"{name} 缩图大小错误")
            with Image.open(out / name) as image:
                insist(image.format == "WEBP", f"{name} 预览格式错误")
                image.load()
    return dict(state="预览" if data["preview"] else "待审核", source=data["source"]["sha256"],
                rooms=len(ids), films=len(data["films"]), entries=sum(len(r["clips"]) for r in data["rooms"]),
                bytes=sum(f.stat().st_size for f in out.iterdir()), checks=digest(out / "checks.sha256"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plan", type=Path, nargs="?")
    parser.add_argument("out", type=Path)
    operation = parser.add_mutually_exclusive_group()
    operation.add_argument("--check", action="store_true", help="只核验已有包")
    operation.add_argument("--size", action="store_true", help="按选片估算目标盘占用，不写出文件")
    parser.add_argument("--preview", action="store_true", help="允许少于 22 房或者缺动态")
    parser.add_argument("--photos", choices=("original", "lossless", "hq"), default="original",
                        help="默认原件。lossless 对整图尝试无损 WebP，hq 对整图和样帧尝试同尺寸高品质 WebP")
    parser.add_argument("--quality", type=int, default=95, help="hq 的 WebP 品质，默认 95")
    parser.add_argument("--budget-mib", type=int, help="按块估算后的站点容量上限")
    args = parser.parse_args()
    insist(90 <= args.quality <= 100 and (args.budget_mib is None or args.budget_mib > 0), "需正预算与 90 至 100 的品质值")
    out = args.out.absolute()
    if args.check:
        insist(not args.plan and not args.preview, "只需 --check OUT")
        result = verify(out)
    else:
        insist(args.plan and (args.size or not out.exists() and not out.is_symlink()), "需要 PLAN.json 和全新输出目录")
        result = assemble(args.plan.resolve(), out, args.preview, args.size, args.photos, args.quality,
                          args.budget_mib * 1024**2 if args.budget_mib else None)
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, IndexError, subprocess.SubprocessError) as exc:
        sys.exit(f"未通过 · {exc}")

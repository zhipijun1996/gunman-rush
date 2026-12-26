"""Compare full-size delivered pictures with sealed captures. Write evidence separately."""
import argparse
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

from folio import verify
from takes import collect, insist, load


def metrics(original, copy):
    def psnr(rms):
        return round(20 * math.log10(255 / rms), 3) if rms else None

    difference = ImageChops.difference(original, copy)
    rgb = ImageStat.Stat(difference)
    y = ImageChops.difference(original.convert("L"), copy.convert("L"))
    return dict(exact=not difference.getbbox(),
                rgb_psnr=psnr(math.sqrt(sum(r*r for r in rgb.rms) / 3)),
                luma_psnr=psnr(ImageStat.Stat(y).rms[0]), largest_luma_delta=y.getextrema()[1])


def pair(a, b, target):
    proof = Image.new("RGB", (2 * a.width + 8, a.height), "#101f25")
    proof.paste(a)
    proof.paste(b, (a.width + 8, 0))
    proof.save(target)


def player_box(scene, bounds, size):
    x, y, w, h = bounds
    width, height = size
    px = round((scene["x"] - x) / w * width)
    py = round((scene["y"] - y) / h * height)
    return [max(0, min(width - 300, px - 150)), max(0, min(height - 200, py - 120)),
            min(300, width), min(200, height)]


def compare(plan, site, output, regions):
    verify(site)
    data = load(site / "manifest.json")
    source, paths = collect(plan, data["preview"])
    insist(all(source[k] == data[k] for k in ("source", "takes", "films")), "不是同一组输入")
    insist(not output.resolve().is_relative_to(site.resolve()), "证据不能写入站点")
    output.mkdir(parents=True)
    results = {}
    for room, target in zip(source["rooms"], data["rooms"], strict=True):
        insist(room["id"] == target["id"] and room["clips"] == target["clips"], "选片不一致")
        for key in ("maps", "samples"):
            for shot, item in zip(room[key], target[key], strict=True):
                expected = item.get("source_sha256", item["sha256"])
                insist(shot["sha256"] == expected and shot["tick"] == item["tick"]
                       and shot["take"] == item["take"], "图片来源或步号不符")
                path = paths[shot["file"]]
                base = Path(shot["file"]).stem
                with Image.open(path) as raw, Image.open(site / item["file"]) as saved:
                    insist(raw.size == saved.size == tuple(shot["size"]), f"{base} 尺寸不符")
                    a, b = raw.convert("RGB"), saved.convert("RGB")
                quality = metrics(a, b)
                if not item.get("encoding") or item["encoding"] == "lossless":
                    insist(quality["exact"], f"{base} 与无损承诺不符")
                areas = list(regions.get(base, []))
                if key == "maps":
                    scene = load(path.parent / "live/trace.json")[shot["tick"]]
                    areas.insert(0, player_box(scene, room["bounds"], a.size))
                    for width in (296, 360):
                        size = (width, round(width * a.height / a.width))
                        pair(a.resize(size, Image.Resampling.LANCZOS), b.resize(size, Image.Resampling.LANCZOS),
                             output / f"{base}-fit-{width}.png")
                stats = []
                for i, area in enumerate(areas):
                    x, y, w, h = area
                    insist(0 <= x < x + w <= a.width and 0 <= y < y + h <= a.height, f"{base} 取样越界")
                    crop = (x, y, x+w, y+h)
                    left, right = a.crop(crop), b.crop(crop)
                    pair(left, right, output / f"{base}-crop-{i}.png")
                    stats.append(dict(area=area, **metrics(left, right)))
                results[base] = dict(size=a.size, tick=item["tick"], original_bytes=shot["bytes"],
                                     delivered_bytes=item["bytes"], regions=stats, **quality)
    insist(set(regions) <= results.keys(), "指定的对照图不存在")
    (output / "metrics.json").write_text(json.dumps(results, indent=2) + "\n")
    luma = [r["luma_psnr"] for r in results.values() if not r["exact"] and r["luma_psnr"]]
    return dict(images=len(results), min_luma_psnr=min(luma, default=None),
                exact=sum(item["exact"] for item in results.values()))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plan", type=Path)
    parser.add_argument("site", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--regions", type=Path)
    args = parser.parse_args()
    print(json.dumps(compare(args.plan, args.site, args.output, load(args.regions) if args.regions else {})))


if __name__ == "__main__":
    try:
        main()
    except (OSError, KeyError, ValueError, IndexError, TypeError) as exc:
        sys.exit(f"未通过 · {exc}")

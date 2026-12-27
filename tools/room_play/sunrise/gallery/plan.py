"""Draft editable selections from the completed journey manifest and actual takes."""
import argparse
import json
import os
import re
import sys
from collections import defaultdict
from pathlib import Path

from takes import ROOMS, allowed_frame, batch_proof, insist, load, match_batch, read_take

# Map-less companion films may deliberately cover more than one room.
COMPANIONS = {
    "ridge07": (["P06", "P07", "P08"], "坡口与镇口"),
    "back21": (["P21", "P08"], "开通后往返"),
    "under04": (["P04"], "桥下"),
    "counter": (["P11"], "守岸"),
    "climb10": (["P10", "P22"], "登塔"),
    "back09": (["P09"], "回程"),
    "q13": (["P13"], "回访"),
    "q15": (["P15"], "回访"),
    "high12": (["P12"], "高处"),
    "reverse": (["P05", "P04", "P03"], "回程"),
}


def spread(ticks, count, preferred=None):
    """Pick centers of equal groups, preserving chronology and a featured frame."""
    count = min(count, len(ticks))
    selected = [ticks[(2 * i + 1) * len(ticks) // (2 * count)] for i in range(count)]
    if count and preferred in ticks and preferred not in selected:
        index = min(range(count), key=lambda i: abs(selected[i] - preferred))
        selected[index] = preferred
    return sorted(selected)


def assign_frames(candidates, count):
    # Reserve one opportunity per supplemental take, then fill from the primary.
    result = defaultdict(list)
    for room, groups in candidates.items():
        remaining = count
        for i, (key, ticks) in enumerate(groups):
            reserved = min(len(groups) - i - 1, max(0, remaining - 1))
            selected = spread(ticks, remaining - reserved, 652 if key == "q04" and room == "P04" else None)
            result[key].extend(selected)
            remaining -= len(selected)
    return result


def draft(batch, master, output, only, count, partial):
    proof = batch_proof(batch, partial)
    insist(partial or proof, "未找到整批采集封存，单条使用 --preview")
    jobs = load(master)
    insist(isinstance(jobs, list) and jobs, "需要采集主档数组")
    plan, candidates, groups = {}, {}, defaultdict(list)
    primary, additions = [], []
    if proof:
        plan["batch"] = proof["seal"]
    for job in jobs:
        key = job["key"]
        if only and key not in only:
            continue
        insist(re.fullmatch(r"[A-Za-z0-9_-]+", key) and key not in candidates, "重复或无效的采集编号")
        root = batch / key
        report, rows, meta, source = read_take(root)
        match_batch(root, proof, source, meta)
        insist(plan.setdefault("source", source["sha256"]) == source["sha256"], f"{key} 不同版")
        rooms = sorted({m["room"] for m in report["maps"] if m["room"] in ROOMS})
        caption = ""
        if not rooms:
            default = [room for room in report["route"] if room in ROOMS]
            rooms, caption = COMPANIONS.get(key, (list(dict.fromkeys(default)), ""))
            rooms = [room for room in rooms if room in report["route"]]
        insist(rooms, f"{key} 没有目标房")
        entry = {"dir": os.path.relpath(root, output.parent), "rooms": rooms}
        if caption:
            entry["caption"] = caption
        maps = [m["tick"] for m in report["maps"] if m["room"] in rooms]
        entry["maps"] = maps
        entry["clips"] = [movie["from_tick"] for movie in report["clips"]]
        if key == "counter" and entry["clips"]:
            entry["feature"] = True
        (primary if maps else additions).append((key, entry))
        shots = defaultdict(list)
        for sample in report["samples"]:
            if sample["room"] in ROOMS and allowed_frame(rows[sample["tick"]]):
                shots[sample["room"]].append(sample["tick"])
        candidates[key] = dict(route=report["route"], maps=maps, samples=shots, clips=entry["clips"])
    insist(candidates and (not only or set(only) == candidates.keys()), "主档缺少指定采集编号")
    ordered = primary + additions
    available = {rid for _, item in primary for rid in item["rooms"]}
    for key, entry in ordered:
        entry["rooms"] = [rid for rid in entry["rooms"] if rid in available]
        for rid in entry["rooms"]:
            ticks = candidates[key]["samples"].get(rid)
            if ticks:
                groups[rid].append((key, sorted(ticks)))
    choices = assign_frames(groups, count)
    plan["takes"] = []
    for key, entry in ordered:
        entry["samples"] = sorted(choices[key])
        if entry["rooms"] and (entry["maps"] or entry["samples"] or entry["clips"]):
            plan["takes"].append(entry)
    insist(plan["takes"], "没有整图可用")
    return plan, candidates


def write_new(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("x", encoding="utf-8") as stream:
        json.dump(value, stream, indent=2, ensure_ascii=False)
        stream.write("\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batch", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--master", type=Path, help="默认读取批次 plan.json")
    parser.add_argument("--only", help="只收指定 key，逗号分隔，需含整图")
    parser.add_argument("--frames", type=int, choices=(4, 5, 6), default=5)
    parser.add_argument("--candidates", type=Path, help="另存可选物理步列表")
    parser.add_argument("--preview", action="store_true", help="允许仅单条已封存的预览批次")
    args = parser.parse_args()
    batch = args.batch.resolve()
    output = args.output.resolve()
    targets = [output] + ([args.candidates.resolve()] if args.candidates else [])
    insist(len(set(targets)) == len(targets) and all(not p.exists() and not p.is_relative_to(batch) for p in targets),
           "使用采集目录之外的全新选片路径")
    plan, candidates = draft(batch, args.master or batch / "plan.json", output,
                             args.only.split(",") if args.only else [], args.frames, args.preview)
    write_new(output, plan)
    if args.candidates:
        write_new(args.candidates, candidates)
    print(json.dumps({"takes": len(plan["takes"]), "source": plan["source"]}))


if __name__ == "__main__":
    try:
        main()
    except (OSError, KeyError, TypeError, ValueError, IndexError) as exc:
        sys.exit(f"未通过 · {exc}")

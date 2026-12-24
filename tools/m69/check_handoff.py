"""Read-only V45 handoff check. Candidate differences always require human review."""
import argparse
import json
from pathlib import Path
import re
import unicodedata

import source

DATA = Path(__file__).resolve().parent / "data"
SAMPLE = DATA / "handoff.json"
BASE = ("world_id", "content_version", "bundle_sha256", "source_model_sha256")
DUTIES = ("kind", "hard", "soft")
PROPOSAL_TEXT = ("problem", "unchanged_option", "before", "after",
                 "outside_impact", "save_impact", "verification", "decision")
IDENTIFIER = re.compile(r"[A-Z](?:_IN)?[0-9]{2}|d[0-9]{3}", re.ASCII | re.I)


def require(ok, message):
    if not ok:
        raise ValueError(message)


def unique_object(pairs):
    obj = {}
    for key, value in pairs:
        require(key not in obj, f"JSON 重复字段 {key!r}")
        obj[key] = value
    return obj


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_object)


def fields(obj, expected, where):
    require(isinstance(obj, dict), f"{where} 应为对象")
    diff = obj.keys() ^ set(expected)
    require(not diff, f"{where} 缺少或多出字段 {sorted(diff)!r}")


def nonblank(value):
    return isinstance(value, str) and bool(value.strip())


def unique_strings(values, where):
    require(isinstance(values, list) and all(map(nonblank, values)), f"{where} 应为非空字符串组成的数组")
    require(len(set(values)) == len(values), f"{where} 有重复项")
    return set(values)


def by_room(rows, expected, where):
    require(isinstance(rows, list), f"{where} 应为数组")
    result = {}
    for n, row in enumerate(rows):
        key = row.get("id") if isinstance(row, dict) else None
        require(nonblank(key) and key in expected, f"{where}[{n}] 未知房号 {key!r}")
        require(key not in result, f"{where} 重复房号 {key}")
        result[key] = row
    require(result.keys() == expected.keys(), f"{where} 缺房 {sorted(expected.keys() - result.keys())}")
    return result


def check_room(row, names, ports):
    key = row["id"]
    fields(row, ("id", "work_name", "place_name", *DUTIES, "ports"), key)
    require(row["work_name"] == names[key], f"{key} work_name 与锁包不符")
    place = row["place_name"]
    require(place is None or (nonblank(place) and not IDENTIFIER.search(unicodedata.normalize("NFKC", place))),
            f"{key} place_name 应为地点称呼或 null")
    diff = unique_strings(row["ports"], key + ".ports") ^ ports
    require(not diff, f"{key} ports 与锁包不符 {sorted(diff)}")
    require(row["kind"] in ("关键", "体验", "开放"), f"{key} kind 无效")
    unique_strings(row["hard"], key + ".hard")
    soft = row["soft"]
    require(soft == "" or (nonblank(soft) and len(soft.splitlines()) == 1 and row["kind"] != "开放"),
            f"{key} soft 应为一条意图或空串，开放房必须为空串")
    for duty in [*row["hard"], soft]:
        text = unicodedata.normalize("NFKC", duty)
        require(not IDENTIFIER.search(text) and not any(name in text for name in names.values()),
                f"{key} hard/soft 混入房门 ID 或工作名")


def check_proposal(item, label, names, doors, receivers):
    fields(item, ("affected_rooms", "affected_doors", *PROPOSAL_TEXT), label)
    rooms = unique_strings(item["affected_rooms"], label + ".affected_rooms")
    links = unique_strings(item["affected_doors"], label + ".affected_doors")
    require(rooms & names.keys() and rooms <= names.keys() | receivers, f"{label} affected_rooms 超出范围或缺本区房")
    for link in links:
        require(link in doors, f"{label} 未知门 {link}")
        require(doors[link] <= rooms, f"{label} affected_rooms 缺 {link} 端点 {sorted(doors[link] - rooms)}")
    for field in PROPOSAL_TEXT:
        require(nonblank(item[field]), f"{label}.{field} 应为非空描述")
    require(item["before"].strip() != item["after"].strip(), f"{label} before 和 after 相同")


def validate(doc, atlas, lock, cards, *, builtin):
    fields(doc, ("format", "base", "region", "rooms", "external", "proposals"), "handoff")
    require(doc["format"] == "world-design-handoff/1" and doc["region"] == "P", "format 或 region 错误")
    fields(doc["base"], BASE, "base")
    for key in BASE:
        require(doc["base"][key] == lock[key], f"base.{key} 与锁包不符")

    names = {r["id"]: r["name"] for r in atlas["rooms"]}
    receivers = {r["id"] for r in atlas["external"]}
    doors = {d["id"]: {d["a"], d["b"]} for d in atlas["doors"]}
    external = {i for i, ends in doors.items() if ends & receivers}
    diff = unique_strings(doc["external"], "external") ^ external
    require(not diff, f"external 与锁包不符 {sorted(diff)}")

    reference = by_room(cards, names, "rooms.json")
    rooms = by_room(doc["rooms"], names, "handoff.rooms")
    review = []
    for key, row in rooms.items():
        check_room(row, names, {i for i, ends in doors.items() if key in ends})
        changed = [field for field in DUTIES if row[field] != reference[key][field]]
        if row["place_name"] is not None:
            changed.append("place_name")
        if changed:
            review.append(f"{key} {'/'.join(changed)}")

    require(isinstance(doc["proposals"], list), "proposals 应为数组")
    for n, proposal in enumerate(doc["proposals"]):
        label = f"proposals[{n}]"
        check_proposal(proposal, label, names, doors, receivers)
        review.append(f"{label} {' '.join(proposal['affected_rooms'])}")
    require(not builtin or not review, f"内置样例与当前卡片或无改图基线不同：{', '.join(review)}")
    return review


def main():
    parser = argparse.ArgumentParser(description="只读核验 V45 平原附表，省略路径时核对内置样例与当前卡片。")
    parser.add_argument("path", type=Path, nargs="?", default=SAMPLE)
    path = parser.parse_args().path
    try:
        builtin = path.resolve() == SAMPLE
        changes = validate(read_json(path), source.load(), read_json(source.WORLD / "current.lock.json"),
                           read_json(DATA / "rooms.json"), builtin=builtin)
    except (OSError, ValueError, KeyError, RecursionError) as error:
        parser.exit(1, f"附表核验失败 {path} — {error}\n")
    print("V45 风铃平原附表结构通过，已核对 22 房、23 内接、7 外接。")
    if builtin:
        print("内置样例与当前卡片同步。")
    elif changes:
        print("以下差异需人工复核")
        for change in changes:
            print(f"- {change}")
    else:
        print("候选与当前卡片一致，无改图提案。")
    print("仅核对结构和锁包引用。职责依据、提案坐标与影响仍须人工确认，未导入或发布。")


if __name__ == "__main__":
    main()

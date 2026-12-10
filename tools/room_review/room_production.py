#!/usr/bin/env python3
"""《失序之钟》正式房的查询、接续、试玩及交付入口。"""
import argparse
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import sys

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from room_review.production_catalog import Catalog
from room_review.production_context import RECORDS, context, evaluate, read_record, routes, usage
from room_review import production_review, trace_overlay
from room_review.production_sources import ROOT, World, process, read_json, snapshot


def output(value):
    print(json.dumps(value, ensure_ascii=False, indent=2))


def check(world=None, catalog=None, record_dir=RECORDS):
    world = world or World()
    catalog = catalog or Catalog(world, snapshot("--bound"))
    counts = catalog.check()
    stats = usage(world, catalog, [])
    kinds = {kind for route in routes().values() for kind in route["required"]}
    for path in sorted(record_dir.glob("*.json")):
        if path.stem not in world.rooms:
            raise ValueError(f"未知房号记录：{path}")
        _, record = read_record(path.stem, record_dir)
        if record["stage"] not in routes() or set(record.get("accepted_stages", [])) - {*routes(), "delivery"}:
            raise ValueError(f"记录阶段未知：{path}")
        if set(record.get("checks", {})) - kinds:
            raise ValueError(f"记录证据类别未知：{path}")
        for stage in record.get("accepted_stages", []):
            problems = [r for r in evaluate(world, path.stem, record, stage) if r["status"] not in ("通过", "不适用")]
            if problems:
                raise ValueError(f"{path.stem}/{stage} 的接受声明被拒绝：{json.dumps(problems, ensure_ascii=False)}")
        for ref in record.get("selected", []):
            catalog.detail(ref)
    return counts | {"authored": stats["authored_room_count"], "profile": world.lock["content_version"]}


def prepare_slot(world, room, run_dir, save):
    if world.bindings["rooms"].get(room, {}).get("status") != "authored":
        raise ValueError(f"{room} 缺少正式 authored 房源")
    project = ROOT / "production"
    name = next(line.split('"')[1] for line in (project / "project.godot").read_text().splitlines()
                if line.startswith("config/name="))
    run_dir.mkdir(parents=True, exist_ok=True)
    save_authority = project / "game/platform/persistence/playable_world_save.gd"
    slot = re.search(r'const SLOT_PATH := "user://([^"/]+)"', save_authority.read_text())[1]
    target = run_dir / "godot" / "app_userdata" / name / slot
    if room != "P01" and save is None and not target.is_file():
        raise ValueError(f"{room} 需使用从其真实来向取得的正式存档 --save；也可从 P01 自然走到该房")
    if save is None and target.is_file() and read_json(target)["payload"].get("room") != room:
        raise ValueError(f"目录中的档位于其他房间。按实际当前房号继续，或换独立试玩目录。")
    if save:
        payload = read_json(save)["payload"]
        if payload["room"] != room:
            raise ValueError(f"存档位于 {payload['room']}，请求入场 {room}")
        if target.exists():
            raise ValueError("目标试玩目录已有存档。请传入新路径，或省略 --save 继续原试玩。")
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(save, target)
    return read_json(target)["payload"] if target.is_file() else {}


def play(world, room, run_dir, save):
    prepare_slot(world, room, run_dir, save)
    process(["bash", "tools/godot.sh", "--path", str(ROOT / "production")],
            env={**os.environ, "GUNMAN_DATA_HOME": str(run_dir.resolve())})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subs = parser.add_subparsers(dest="command", required=True)
    for action in ("catalog", "search"):
        p = subs.add_parser(action)
        p.add_argument("--kind", choices=("object", "enemy"))
        p.add_argument("--region")
        p.add_argument("--json", action="store_true")
        if action == "search":
            p.add_argument("terms", nargs="*", help="多个条件取交集")
            p.add_argument("--ability", help="锁包的能力事件 ID，如 H")
    detail = subs.add_parser("detail")
    detail.add_argument("key", help="ID 或 ID@字段=模式，亦可用世界物种 ID")
    detail.add_argument("--read-contract", action="store_true", help="读取选中项及必要依赖的正式正文")
    ctx = subs.add_parser("context")
    ctx.add_argument("room")
    ctx.add_argument("--stage", required=True, choices=tuple(routes()))
    ctx.add_argument("--intent", required=True)
    stats = subs.add_parser("usage")
    stats.add_argument("rooms", nargs="*")
    overlay = subs.add_parser("overlay", help="将同版本实走身位叠到全房碰撞剖面")
    overlay.add_argument("room")
    overlay.add_argument("--trace", type=Path, action="append", required=True)
    overlay.add_argument("--output", type=Path, required=True)
    overlay.add_argument("--bound", action="store_true", help="使用已绑定的正式房源")
    gate = subs.add_parser("check")
    gate.add_argument("room", nargs="?")
    gate.add_argument("--stage", choices=(*routes(), "delivery"))
    gate.add_argument("--record-dir", type=Path, default=RECORDS)
    start = subs.add_parser("play")
    start.add_argument("room")
    start.add_argument("--run-dir", type=Path, required=True)
    start.add_argument("--save", type=Path)
    review = subs.add_parser("review")
    review_steps = review.add_subparsers(dest="step", required=True)
    for action in ("prepare", "play", "seal", "reveal"):
        stage = review_steps.add_parser(action)
        stage.add_argument("--run-dir", type=Path, required=True)
        if action == "prepare":
            stage.add_argument("room")
            stage.add_argument("--save", type=Path)
        if action == "seal":
            stage.add_argument("observation", type=Path)
    args = parser.parse_args()
    try:
        world = World()
        if args.command == "overlay":
            path = world.document_path(args.room)
            if not args.bound:
                _, record = read_record(args.room)
                trial = (record or {}).get("trial", {}).get("room_document")
                if trial:
                    path = ROOT / trial
            if not path or not path.resolve().is_relative_to(ROOT) or not path.is_file():
                raise ValueError("当前房源不存在")
            if args.output.suffix.lower() != ".svg":
                raise ValueError("剖面导出需要 .svg 文件名")
            output(trace_overlay.write_overlay(path, args.trace, args.output))
            return
        if args.command == "review":
            if args.step == "prepare":
                output(production_review.prepare(world, args.room, args.run_dir, args.save, prepare_slot))
            elif args.step == "play":
                packet = production_review.verify_packet(world, args.run_dir)
                play(world, packet["room"], args.run_dir, None)
            elif args.step == "seal":
                output(production_review.seal(world, args.run_dir, args.observation))
            else:
                receipt = production_review.sealed(world, args.run_dir)
                room = receipt["room"]
                catalog = Catalog(world, snapshot(room))
                result = context(world, catalog, room, "compare", "核对封存首遇与作者目标")
                output({"first_seal": receipt, "reveal": result})
            return
        if args.command == "play":
            play(world, args.room, args.run_dir, args.save)
            return
        if args.command == "check":
            if bool(args.room) != bool(args.stage):
                raise ValueError("按房验收时同时提供 ROOM 和 --stage")
            if args.room:
                if args.room not in world.rooms:
                    raise ValueError(f"未知房号：{args.room}")
                results = evaluate(world, args.room, read_record(args.room, args.record_dir)[1], args.stage)
                output({"room": args.room, "stage": args.stage, "checks": results})
                if any(row["status"] not in ("通过", "不适用") for row in results):
                    raise SystemExit(1)
            else:
                output(check(world, record_dir=args.record_dir))
            return

        if args.command == "context" and args.stage == "art":
            if args.room not in world.rooms:
                raise ValueError(f"未知房号：{args.room}")
            output(context(world, None, args.room, args.stage, args.intent))
            return

        target = ["--catalog"]
        if args.command == "usage":
            for room in args.rooms:
                if world.bindings["rooms"].get(room, {}).get("status") != "authored":
                    raise ValueError(f"使用量仅统计正式 authored 绑定：{room}")
            target = args.rooms or ["--bound"]
        elif args.command == "context":
            if args.room not in world.rooms:
                raise ValueError(f"未知房号：{args.room}")
            if world.document_path(args.room):
                target = [args.room]
        catalog = Catalog(world, snapshot(*target))
        if args.command in ("catalog", "search"):
            ability = getattr(args, "ability", None)
            if ability and ability not in world.abilities:
                raise ValueError(f"未知能力：{ability}；可选 {', '.join(sorted(world.abilities))}")
            rows = catalog.search(args.kind, args.region, getattr(args, "terms", None), ability)
            scope = {"total": len(catalog.search()), "kind_total": len(catalog.search(args.kind)),
                     "returned": len(rows), "identities": len({row["id"] for row in rows}), "kind": args.kind,
                     "region": args.region, "remainder": "切换筛选或运行 catalog 显示全库；用 detail 展开"}
            if args.json:
                output(scope | {"entries": rows})
            else:
                print(json.dumps(scope, ensure_ascii=False))
                for row in rows:
                    key = row["id"] + ("@" + row["mode"] if row["mode"] else "")
                    print(f"{key} {row['name']} · {row['effect']} → {row['judgment']} · {row['conditions']} "
                          f"· {row['implementation']} · {row['design']} · {row['verification']}")
        elif args.command == "detail":
            details = catalog.detail(args.key)
            if args.read_contract:
                output({"entries": details, "contracts": catalog.contract_texts(details)})
            else:
                output(details)
        elif args.command == "usage":
            output(usage(world, catalog, args.rooms))
        else:
            output(context(world, catalog, args.room, args.stage, args.intent))
    except (ValueError, OSError, KeyError, subprocess.SubprocessError) as error:
        parser.exit(1, f"room_production: {error}\n")


if __name__ == "__main__":
    main()

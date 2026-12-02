"""Prepare player-facing inputs and freeze observations before author-side reveal."""
from datetime import datetime, timezone
import json

from room_review.production_sources import ROOT, digest, process, read_json

INPUT = "first-input.json"
OBSERVATION = "first-observation.md"
SEAL = "first-seal.json"
RUNTIME = ["production", "config/toolchain.json", "tools/godot.sh", "tools/godot_identity.py"]


def build_identity():
    changes = process(["git", "status", "--porcelain", "--", *RUNTIME], capture_output=True).stdout.strip()
    if changes:
        raise ValueError("试玩需要固定构建。请先提交目标运行源码，或使用干净的独立检出。")
    return {
        "commit": process(["git", "rev-parse", "HEAD"], capture_output=True).stdout.strip(),
        "production_tree": process(["git", "rev-parse", "HEAD:production"], capture_output=True).stdout.strip(),
        "toolchain_sha256": digest(ROOT / "config/toolchain.json"),
    }


def write_new_json(path, value):
    with path.open("x", encoding="utf-8") as handle:
        json.dump(value, handle, ensure_ascii=False, indent=2)
        handle.write("\n")


def prepare(world, room, directory, save, prepare_slot):
    if save is None and room != "P01":
        raise ValueError("非 P01 首遇需要真实来向的正式存档 --save")
    build = build_identity()
    directory.mkdir(parents=True, exist_ok=False)
    payload = prepare_slot(world, room, directory, save)
    flags = payload.get("flags", [])
    packet = {
        "room": room,
        "build": build,
        "world_version": world.lock["content_version"],
        "entry": payload.get("entry") or "标题新游戏",
        "starting_state": {
            "abilities": [name for flag, name in world.abilities.items() if flag in flags],
            "weapon": "已拾取枪械，进入游戏后以 HUD 为准" if "gun" in flags else "起步未拾枪",
            "hp": payload.get("hp"),
        },
        "start": "若从标题新建档，选择「新游戏」。使用独立已有档时，选择「继续游戏」。",
        "controls": "A/D 移动，Space 跳，W 互动；获得相应装备后可鼠标瞄准、左键射击。Esc 可暂停。其他已学操作可用游戏内说明复习。",
        "task": "从正常镜头探索，记录看到什么、怎样行动、反馈与调整。区分实机操作、运动审看和静图，注明工具限制与未覆盖范围。",
    }
    write_new_json(directory / INPUT, packet)
    return packet


def verify_packet(world, directory):
    packet = read_json(directory / INPUT)
    current = build_identity()
    for key in ("production_tree", "toolchain_sha256"):
        if packet["build"][key] != current[key]:
            raise ValueError("试玩包对应的运行输入已变；从固定版本获取记录后再揭示")
    if packet["world_version"] != world.lock["content_version"]:
        raise ValueError("试玩包的世界版本已变")
    return packet


def seal(world, directory, observation):
    packet = verify_packet(world, directory)
    source = observation.read_bytes()
    if observation.suffix.lower() != ".md" or not source.lstrip().startswith(b"#"):
        raise ValueError("请提供带标题的首遇原始 Markdown 报告")
    target = directory / OBSERVATION
    if (directory / SEAL).exists():
        raise ValueError("首遇已经封存；重试玩请创建新独立目录")
    if target.exists():
        if target.read_bytes() != source:
            raise ValueError("目录中已有不同首遇原件；保留原件并使用新目录")
    else:
        with target.open("xb") as handle:
            handle.write(source)
    receipt = {
        "room": packet["room"],
        "build": packet["build"],
        "packet_sha256": digest(directory / INPUT),
        "observation_sha256": digest(target),
        "sealed_at": datetime.now(timezone.utc).isoformat(),
    }
    write_new_json(directory / SEAL, receipt)
    return receipt


def sealed(world, directory):
    if not (directory / SEAL).is_file():
        raise ValueError("首遇尚未封存；先用 review seal 保存独立审核者的原始记录")
    packet = verify_packet(world, directory)
    receipt = read_json(directory / SEAL)
    if (receipt["room"] != packet["room"] or receipt["build"] != packet["build"]
            or receipt["packet_sha256"] != digest(directory / INPUT)
            or receipt["observation_sha256"] != digest(directory / OBSERVATION)):
        raise ValueError("首遇原件或首遇输入与封存收据不符")
    return receipt

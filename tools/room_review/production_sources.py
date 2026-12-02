"""Read the current production contract and its actual Godot decoder."""
import hashlib
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / "production"
IMPORT = PROJECT / "config/imported_world"
ELEMENTS = PROJECT / "config/world_elements"
WORKLINE = ROOT / "docs/project/worklines/room_rebuild"
METHOD = ROOT / "docs/bible/room_authoring.md"


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def rel(path):
    return path.relative_to(ROOT).as_posix()


def resource(path):
    if not path.startswith("res://"):
        raise ValueError(f"不是 Godot 资源路径：{path}")
    result = PROJECT / path.removeprefix("res://")
    if not result.resolve().is_relative_to(PROJECT) or not result.is_file():
        raise ValueError(f"资源缺失：{path}")
    return result


def process(args, **kwargs):
    return subprocess.run(args, cwd=ROOT, check=True, text=True, **kwargs)


def snapshot(*args):
    script = ROOT / "tools/room_review/production_snapshot.gd"
    result = subprocess.run(
        ["bash", "tools/godot.sh", "--headless", "--path", str(PROJECT),
         "--script", str(script), "--", *args],
        cwd=ROOT, text=True, capture_output=True, timeout=90,
    )
    marker = "ROOM_PRODUCTION_SNAPSHOT "
    for line in result.stdout.splitlines():
        if line.startswith(marker) and not result.returncode and "SCRIPT ERROR" not in result.stderr:
            return json.loads(line.removeprefix(marker))
    raise ValueError(f"Godot 读取失败。先装锁定引擎并导入 production。\n{result.stderr[-3000:]}")


class World:
    def __init__(self):
        self.lock = read_json(IMPORT / "current.lock.json")
        self.path = IMPORT / self.lock["content_path"]
        if digest(self.path) != self.lock["bundle_sha256"]:
            raise ValueError(f"锁包内容哈希不匹配：{rel(self.path)}")
        package = read_json(self.path)
        if package["content_version"] != self.lock["content_version"]:
            raise ValueError("内容锁版本和包身份不一致")
        self.data = package["data"]
        self.rooms = {r["id"]: r for r in self.data["rooms"]}
        self.bindings = read_json(IMPORT / "bindings.json")
        self.abilities = {a["event"]: a["name"] for a in self.data["abilities"]}

    def document_path(self, room):
        binding = self.bindings["rooms"].get(room)
        return resource(binding["document_path"]) if binding else None

    def document(self, room):
        path = self.document_path(room)
        return read_json(path) if path else None

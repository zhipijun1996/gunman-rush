#!/usr/bin/env python3
"""Isolated single-threaded export for the M5 phone review."""
import gzip
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SOURCE = ROOT / "production"
BUILD = ROOT / "build/m5"
LOGS = BUILD / "web-logs"
DIST = BUILD / "web-dist"
DATA = Path(os.environ.get("GUNMAN_DATA_HOME", ROOT / "build/art0/user")).resolve()
ENTRY = "tests/m5/entry.tscn"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def substitute(path, old, new):
    text = path.read_text()
    if text.count(old) != 1:
        raise RuntimeError(f"Expected single {old!r} in {path}")
    path.write_text(text.replace(old, new))


def prepare(project):
    lock = json.loads((SOURCE / "config/imported_world/current.lock.json").read_text())

    def ignore(src, files):
        folder = Path(src).relative_to(SOURCE).as_posix()
        if folder == "tests":
            return set(files) - {"m5", "plains_start_input.gd", "plains_start_input.gd.uid"}
        if folder == "tests/m5":
            return set(files) - {"entry.gd", "entry.gd.uid", "entry.tscn"}
        if folder == "config/imported_world/releases":
            return set(files) - {lock["bundle_sha256"]}
        if folder == "rooms/plains/audio":
            return {f for f in files if f.startswith("_sound_probe.")}
        return {f for f in files if f.startswith(".") and f != ".gdignore"}

    shutil.copytree(SOURCE, project, ignore=ignore)
    substitute(project / "project.godot", 'run/main_scene="res://game/application/world_shell.tscn"',
               f'run/main_scene="res://{ENTRY}"')
    script = project / "tests/m5/entry.gd"
    substitute(script, 'push_error("Could not prepare the review room")',
               'JavaScriptBridge.eval("window.roomFailed()")')
    substitute(script, 'host.active.touch_controls.set_enabled(true)',
               'host.active.touch_controls.set_enabled(true)\n\tJavaScriptBridge.eval("window.roomReady()")')
    preset = project / "export_presets.cfg"
    filters = [line for line in preset.read_text().splitlines()
               if line.startswith(("export_filter=", "include_filter=", "exclude_filter="))]
    filters = "\n".join(filters).replace('exclude_filter="tests/*,', 'exclude_filter="')
    preset.write_text(f'''[preset.0]
name="Web"
platform="Web"
runnable=true
{filters}

[preset.0.options]
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=true
html/canvas_resize_policy=0
progressive_web_app/enabled=false
''')
    shutil.copyfile(preset, LOGS / "export_presets.cfg")


def export(project, out):
    for stage, args in (("import", ["--import"]),
                        ("export", ["--export-release", "Web", str(out / "game.html")])):
        log = LOGS / (stage + ".log")
        with log.open("w") as stream:
            cmd = ["bash", "tools/godot.sh", "--headless", "--path", str(project), *args]
            res = subprocess.run(cmd, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                                 env=dict(os.environ, GUNMAN_DATA_HOME=str(DATA)))
        if res.returncode or "ERROR:" in log.read_text():
            raise RuntimeError(f"{stage} failed, see {log}")
        print(stage, "ok", flush=True)


def probe(out):
    script = out / "probe.gd"
    shutil.copyfile(HERE / "web_probe.gd.in", script)
    for room in ("P06", "P07"):
        log = LOGS / (room + ".log")
        with log.open("w") as stream:
            cmd = ["bash", "tools/godot.sh", "--headless", "--main-pack", str(out / "game.pck"),
                   "--script", str(script), "--fixed-fps", "60", "--quit-after", "900", "--", room]
            res = subprocess.run(cmd, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                                 env=dict(os.environ, GUNMAN_DATA_HOME=str(out / "probe-data")))
        if res.returncode or "ERROR:" in log.read_text() or f"M5 PACK OK {room}" not in log.read_text():
            raise RuntimeError(f"{room} failed, see {log}")
        print(room, "ok", flush=True)


def compress(path, dest):
    parts = []
    check = hashlib.sha256()
    with path.open("rb") as stream:
        while data := stream.read(16_000_000):
            content = gzip.compress(data, compresslevel=6, mtime=0)
            sha = hashlib.sha256(content).hexdigest()
            filename = f"{path.suffix[1:]}-{len(parts):02d}-{sha[:16]}.bin"
            file = dest / filename
            file.write_bytes(content)
            parts.append(dict(name=filename, size=file.stat().st_size, sha256=sha))
            check.update(gzip.decompress(file.read_bytes()))
    if check.hexdigest() != digest(path):
        raise RuntimeError(f"Failed roundtrip for {path}")
    return dict(size=path.stat().st_size, sha256=check.hexdigest(), parts=parts,
                compressed=sum(item["size"] for item in parts))


def pack(out, dest, template, config):
    dest.mkdir()
    if "const GODOT_THREADS_ENABLED = false;" not in (out / "game.html").read_text():
        raise RuntimeError("Expected non-threaded release")
    with zipfile.ZipFile(template) as archive:
        for suffix in ("wasm", "js", "audio.worklet.js", "audio.position.worklet.js"):
            resource = out / ("game." + suffix)
            if hashlib.sha256(archive.read("godot." + suffix)).hexdigest() != digest(resource):
                raise RuntimeError(f"Resource does not match template: {suffix}")
            if suffix != "wasm":
                shutil.copyfile(resource, dest / resource.name)
    shutil.copyfile(out / "meadows.png", dest / "meadows.png")
    files = dict(loader="game.js", wasm=compress(out / "game.wasm", dest), pck=compress(out / "game.pck", dest))
    html = (HERE / "web.html").read_text().replace("__M5_FILES__", json.dumps(files, separators=(",", ":")))
    (dest / "index.html").write_text(html)
    info = dict(entry="res://" + ENTRY, rooms=["P06","P07"], threads=False, godot=config["version_exact"],
                template_sha256=digest(template), index_sha256=digest(dest / "index.html"), files=files)
    (dest / "build-info.json").write_text(json.dumps(info, indent=2) + "\n")
    sizes = [item.stat().st_size for item in dest.iterdir()]
    if max(sizes) >= 24_000_000:
        raise RuntimeError("A file exceeds the static hosting limit")
    print(f"Files: {len(sizes)}, bytes: {sum(sizes)}, largest: {max(sizes)}, PCK: {files['pck']['sha256']}")


def get_template():
    config = json.loads((ROOT / "config/toolchain.json").read_text())["godot"]
    spec = config["templates"]
    template = DATA / "godot/export_templates" / spec["version"] / "web_nothreads_release.zip"
    if digest(template) != spec["files"][template.name]:
        raise RuntimeError("Web template does not match config/toolchain.json")
    return template, config


def main():
    LOGS.mkdir(parents=True, exist_ok=True)
    template, config = get_template()
    with tempfile.TemporaryDirectory(dir=BUILD, prefix="web-stage-") as folder:
        temp = Path(folder)
        project = temp / "project"
        out = temp / "out"
        out.mkdir()
        prepare(project)
        source = {p.relative_to(project).as_posix(): digest(p)
                  for p in sorted(project.rglob("*")) if p.is_file()}
        (LOGS / "source.json").write_text(json.dumps(source, indent=2) + "\n")
        print("Snapshot prepared", digest(LOGS / "source.json"), flush=True)
        shutil.copyfile(project / "rooms/plains/dawn/meadows.png", out / "meadows.png")
        export(project, out)
        shutil.rmtree(project)
        probe(out)
        dest = temp / "dist"
        pack(out, dest, template, config)
        if DIST.exists():
            DIST.rename(temp / "previous")
        dest.rename(DIST)


if __name__ == "__main__":
    main()

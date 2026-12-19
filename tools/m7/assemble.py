#!/usr/bin/env python3
"""Stage the runtime-only lab. Requires the existing production Godot imports."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import runpy
import shutil
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SOURCE = ROOT / 'production'
BUILD = ROOT / 'build/m7'
ROOMS = ('P08', 'P12', 'P11', 'P10')
HOST = Path('rooms/world/world_game_host.gd')
MARK = '.m7-staged'


def link_source(lab, files):
    # Link siblings only. No writes through links, no reimport, no shared editor state.
    def visit(folder):
        for item in (SOURCE / folder).iterdir():
            rel = item.relative_to(SOURCE)
            if rel in files or rel in (Path('.godot'), Path('.gdignore')):
                continue
            if any(rel in f.parents for f in files):
                (lab / rel).mkdir()
                visit(rel)
            else:
                (lab / rel).symlink_to(item)
    visit(Path())
    cache = lab / '.godot'
    cache.mkdir()
    (cache / 'imported').symlink_to(SOURCE / '.godot/imported')
    for name in ['global_script_class_cache.cfg', 'uid_cache.bin']:
        shutil.copyfile(SOURCE / '.godot' / name, cache / name)


def write_room(lab, rel, room, partial):
    doc = json.loads((SOURCE / rel).read_text())
    module = HERE / 'rooms' / f'{room}.py'
    if module.exists():
        runpy.run_path(str(module))['apply'](doc)
    elif not partial:
        raise SystemExit(f'Missing {module}. Use --partial only for development')
    else:
        print(f'{room} no patch, inspecting original geometry')
    if doc['schema'] != 3 or doc['room_id'] != room:
        raise ValueError(f'{room} schema or identity changed')
    for key in ('wall', 'pieces', 'backdrop', 'midground', 'illustrated_rest_station'):
        doc.get('scenery', {}).pop(key, None)
    (lab / rel).write_text(json.dumps(doc, indent=2, ensure_ascii=False, allow_nan=False) + '\n')
    extension = module.with_name(f'{room}_scene.gd')
    if extension.exists():
        shutil.copyfile(extension, lab / 'm7' / extension.name)


def stage(lab, selected, partial):
    files = {room: Path(f'rooms/world/{room}.json') for room in selected}
    link_source(lab, [HOST, *files.values()])
    shutil.copytree(HERE / 'host', lab / 'm7')
    for room, rel in files.items():
        write_room(lab, rel, room, partial)
    original = (SOURCE / HOST).read_text()
    anchor = '\t_install_plains(active)\n'
    if original.count(anchor) != 1:
        raise ValueError('Production host hook moved')
    inject = f'\tif id in {json.dumps(selected)} and active.interior_id.is_empty():\n'
    inject += '\t\tpreload("res://m7/gray.gd").mount(active)\n'
    (lab / HOST).write_text(original.replace(anchor, anchor + inject))
    digest = hashlib.sha256()
    for rel in [HOST, *files.values(), *sorted((lab / 'm7').glob('*.gd'))]:
        digest.update((lab / rel).read_bytes())
    return digest.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('rooms', nargs='*')
    parser.add_argument('--lab', default='lab')
    parser.add_argument('--partial', action='store_true')
    args = parser.parse_args()
    selected = args.rooms or ROOMS
    if not set(selected) <= set(ROOMS) or not re.fullmatch('[a-zA-Z0-9_-]+', args.lab):
        parser.error(f'Use room ids {ROOMS} and a simple lab directory name')
    BUILD.mkdir(parents=True, exist_ok=True)
    target = BUILD / args.lab
    if target.is_symlink() or (target.exists() and not (target / MARK).is_file()):
        parser.error(f'Refusing to replace unrelated directory {target}')
    sys.dont_write_bytecode = True
    with tempfile.TemporaryDirectory(dir=BUILD) as tmp:
        lab = Path(tmp)
        version = stage(lab, selected, args.partial)
        (lab / MARK).write_text(version + '\n')
        if target.exists():
            shutil.rmtree(target)
        lab.rename(target)
    print(target.relative_to(ROOT), *selected, version)


if __name__ == '__main__':
    main()

"""Seal independent screen-first readings of one draft. Advisory only.

The coordinator gives each isolated reader only the checked media, then the same
brief.md once both first readings are sealed. Receipts check revisions and order,
not filesystem access or reviewer identity. Keep the original screen.json.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re

from dispatch import digest, encode, local, require, single_writer, string
from work_isolate import digest as digest_bytes, read, serialize


SIDES = ('room', 'region')
INPUTS = ('media.json', 'author/pitch.md', 'author/room.md', 'author/room.json',
          'author/room.svg', 'response.txt', 'intent.md', 'desk.manifest.json', 'brief.md')
MEDIA = {'map.png', 'run.mp4', 'explore.mp4'}
FIRST = {side: f'{side}-first.md' for side in SIDES}
FINAL = {side: f'{side}.json' for side in SIDES}


def assign(room, region, author):
    actors = dict(room=room, region=region, author=author)
    require(all(isinstance(v, str) and re.fullmatch('[a-z0-9_]+', v) for v in actors.values())
            and len(set(actors.values())) == 3, '作者和两位总监须各自独立')
    return actors


def parse(raw):
    # Validate and hash the very same bytes, even if the working file is replaced.
    def unique(pairs):
        require(len(dict(pairs)) == len(pairs), 'JSON 键重复')
        return dict(pairs)
    value = json.loads(raw.decode('utf-8'), object_pairs_hook=unique)
    require(isinstance(value, dict), '需要 JSON 对象')
    return value


def snapshot(base, root, actors):
    files = {}
    early = ('author/pitch.md', 'response.txt')
    skip = all(not (root / name).exists() and not (root / name).is_symlink() for name in early)
    for name in INPUTS:
        if name in early and skip:
            continue
        data = read(root / name)
        require(data.strip(), f'缺少非空材料 {name}')
        files[name] = digest_bytes(data)
        if name == 'media.json':
            media = parse(data)
            require(MEDIA <= set(media) <= MEDIA | {'return.mp4', 'detour.mp4'}
                    and all(isinstance(v, str) and re.fullmatch('[0-9a-f]{64}', v)
                            for v in media.values()), '需要规定媒体及小写 SHA-256')
    return dict(base=base, actors=assign(**actors), files=files), media


def check_media(folder, media):
    folder = Path(folder)
    require(folder.is_absolute() and folder.resolve() == folder and folder.is_dir(),
            '需要媒体所在的绝对目录')
    for name, expected in media.items():
        path = folder / name
        require(not path.is_symlink() and path.is_file() and path.stat().st_size, f'缺少媒体 {name}')
        with path.open('rb') as stream:
            require(hashlib.file_digest(stream, 'sha256').hexdigest() == expected,
                    f'媒体与封存摘要不符 {name}')


def write_new(path, data):
    with path.open('xb') as stream:
        stream.write(serialize(data))


def receipt(root, name):
    return root / (name + '.seal.json')


def reading(root, name, actor, stage, signing=False):
    target = receipt(root, name)
    if signing:
        require(not target.exists(), '该稿已封存')
    raw = read(root / name)
    if name.endswith('.md'):
        note = string(raw.decode('utf-8'), '初读').strip()
    else:
        note = parse(raw)
        require(set(note) == {'player', 'evidence', 'risk'}, '须交 player、evidence 和 risk')
        for key, value in note.items():
            note[key] = string(value, key).strip()
    seal = dict(stage=stage, name=name, actor=actor, sha256=digest_bytes(raw))
    if signing:
        write_new(target, seal)
    require(read(target) == serialize(seal), '封存意见或回执已变')
    return note, seal['sha256']


def run(base, command, *, actors=None, side=None, actor=None, folder=None):
    require(base.startswith('build/'), '仅用 build 下的独立工作目录')
    lock = local(base + '/screen.json')
    root = lock.parent
    with single_writer(lock):
        if command == 'prepare':
            require(not lock.exists() and all(not (root / name).exists() and
                    not receipt(root, name).exists() for name in (*FIRST.values(), *FINAL.values())),
                    '另开独立目录，不能复用初读或评议')
            meta, _ = snapshot(base, root, actors)
            write_new(lock, dict(meta=meta, signature=digest(meta)))
        record = read(lock)
        people = parse(record)['meta']['actors']
        meta, media = snapshot(base, root, people)
        stage = digest(meta)
        require(record == serialize(dict(meta=meta, signature=stage)), '登记、媒体摘要或材料已变')
        result = dict(batch=stage, selected=False, approved=False)
        if command == 'prepare':
            return result
        if command == 'check-media':
            check_media(folder, media)
            return dict(result, checked=sorted(media))
        require(command in ('first', 'seal', 'verify'), '未知操作')
        if command != 'verify':
            require(side in SIDES and actor == people[side], '评议者与登记不符')
        if command == 'first':
            require(not (root / FINAL[side]).exists(), '须先独立初读')
            _, sha = reading(root, FIRST[side], actor, stage, True)
            return dict(result, first={side: sha})

        require(all(receipt(root, name).is_file() for name in FIRST.values()), '两份初读尚未齐全')
        first, hashes = {}, {}
        for key, name in FIRST.items():
            first[key], hashes[key] = reading(root, name, people[key], stage)
        stage = digest(dict(batch=stage, first=hashes))
        if command == 'seal':
            _, sha = reading(root, FINAL[side], actor, stage, True)
            return dict(result, sealed={side: sha})

        require(all(receipt(root, name).is_file() for name in FINAL.values()), '两份独立意见尚未齐全')
        reports, sealed = {}, {}
        for key, name in FINAL.items():
            reports[key], sealed[key] = reading(root, name, people[key], stage)
        require(reports['room'] != reports['region'], '两份评议完全相同，请检查交付')
        return dict(result, first=first, reports=reports, sealed=sealed)


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('base')
    sub = cli.add_subparsers(dest='command', required=True)
    prep = sub.add_parser('prepare')
    for key in (*SIDES, 'author'):
        prep.add_argument(key)
    for command in ('first', 'seal'):
        action = sub.add_parser(command)
        action.add_argument('side', choices=SIDES)
        action.add_argument('actor')
    sub.add_parser('verify')
    sub.add_parser('check-media').add_argument('folder')
    args = vars(cli.parse_args())
    try:
        if args['command'] == 'prepare':
            args['actors'] = assign(*(args.pop(k) for k in (*SIDES, 'author')))
        print(encode(run(**args)))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        cli.error(str(exc))

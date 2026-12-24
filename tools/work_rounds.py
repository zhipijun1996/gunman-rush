"""Seal two independent readings of one or three anonymous candidates. Advisory only.

Give each director just the PNGs first. After both still receipts, add the
MP4s and rules.json and run motion before handing out the new material.
Keep the original registrations and receipts. They check order and revisions,
not access, identity, playback or the substance of a director's judgment.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import secrets

from dispatch import digest, encode, local, require, single_writer, string
from work_isolate import digest as digest_bytes, read, serialize
from work_screen import SIDES, parse, receipt, write_new


IDS = ('01', '02', '03')
ROUNDS = ('still', 'motion')
STILLS = {i + '.png' for i in IDS}
EXTRA = {i + '.mp4' for i in IDS} | {'rules.json'}


def media(folder, motion, ids=IDS):
    directory = Path(folder)
    require(directory.is_absolute() and directory.resolve() == directory and directory.is_dir(),
            '需要媒体所在的绝对目录')
    names = {i + '.png' for i in ids}
    if motion:
        names |= {i + '.mp4' for i in ids} | {'rules.json'}
    require({p.name for p in directory.iterdir()} == names, '本轮媒体目录有多余或缺失的文件')
    files = {}
    for name in sorted(names):
        path = directory / name
        if name == 'rules.json':
            raw = read(path)
            rules = parse(raw)
            require(len(rules) <= 1 and rules.keys() <= set(ids), '至多一案可注明新规则')
            for fact in rules.values():
                require(len(string(fact, '新规则').splitlines()) == 1, '新规则须为单行事实')
            files[name] = digest_bytes(raw)
        else:
            require(not path.is_symlink() and path.is_file() and path.stat().st_nlink == 1
                    and path.stat().st_size, f'需要独立非空媒体 {name}')
            with path.open('rb') as stream:
                files[name] = hashlib.file_digest(stream, 'sha256').hexdigest()
    return files


def fresh(root, phase):
    for side in SIDES:
        name = f'{side}-{phase}.json'
        for path in (root / name, receipt(root, name)):
            require(not path.exists() and not path.is_symlink(), f'不能提前提交或复用 {phase} 意见')


def reading(root, phase, side, actor, stage, signing=False, ids=IDS):
    name = f'{side}-{phase}.json'
    target = receipt(root, name)
    if signing:
        require(not target.exists(), '该意见已封存')
    else:
        require(target.is_file(), f'{phase} 两份意见尚未齐全')
    raw = read(root / name)
    seal = dict(stage=stage, name=name, actor=actor, sha256=digest_bytes(raw))
    if not signing:
        require(read(target) == serialize(seal), '意见或回执已变')
    note = parse(raw)
    if 'probe' in note:
        probes = note['probe']
        require(phase == 'still' and isinstance(probes, dict) and probes.keys() <= set(ids),
                '只在静评提交按编号整理的实走疑问')
        for value in probes.values():
            string(value, '实走疑问')
    require(set(note) - {'probe'} == {*ids, 'pick', 'why'} and note['pick'] in (*ids, 'none'),
            '须按本批编号交意见、pick（编号或 none）及 why')
    for key in (*ids, 'why'):
        string(note[key], key).encode('utf-8')
    if signing:
        write_new(target, seal)
    return note, seal['sha256']


def run(base, command, *, room=None, region=None, phase=None, side=None, actor=None, folder=None):
    require(base.startswith('build/'), '仅用 build 下的独立工作目录')
    require(command in ('prepare', 'probes', 'motion', 'seal', 'verify'), '未知操作')
    registration = local(base + '/rounds.json')
    root = registration.parent
    transition = root / 'motion.json'
    with single_writer(registration):
        issue = read(root / 'issue.json')
        assignment = parse(issue)
        require(assignment, '需要非空派工对象')
        json.dumps(assignment, allow_nan=False)
        ids = IDS
        if assignment.get('mode') == 'single':
            require(all(re.fullmatch('[0-9a-f]{64}', assignment.get(k, ''))
                        for k in ('draft','build')), '单案须关联封稿和实装摘要')
            ids = ('01',)
        if command == 'prepare':
            require(not registration.exists(), '须另开独立批次')
            fresh(root, 'still')
            actors = dict(room=room, region=region)
            nonce = secrets.token_hex(16)
            first_folder = str(folder)
        else:
            saved = parse(read(registration))['meta']
            actors, nonce, first_folder = saved['actors'], saved['nonce'], saved['folder']
        require(isinstance(actors, dict) and actors.keys() == set(SIDES)
                and all(isinstance(v, str) and re.fullmatch('[a-z0-9_-]+', v) for v in actors.values())
                and actors['room'] != actors['region'], '须登记两位独立总监')
        require(isinstance(nonce, str) and re.fullmatch('[0-9a-f]{32}', nonce), '批次编号异常')
        if command == 'seal':
            require(phase in ROUNDS and side in SIDES and actors[side] == actor, '轮次或评议者与登记不符')
        still = command in ('prepare', 'probes') or command == 'seal' and phase == 'still'
        if still:
            require(not transition.exists() and not transition.is_symlink(), '静图轮已结束')
            fresh(root, 'motion')
            folder = first_folder
        elif command == 'seal':
            folder = parse(read(transition))['folder']
        files = media(folder, not still, ids)
        meta = dict(base=base, nonce=nonce, actors=actors, issue=digest_bytes(issue),
                    folder=first_folder, images={i+'.png': files[i+'.png'] for i in ids})
        batch = digest(meta)
        record = dict(meta=meta, batch=batch)
        if command == 'prepare':
            write_new(registration, record)
        require(read(registration) == serialize(record), '登记、派工或静图已变')
        result = dict(batch=batch, selected=False, approved=False)
        if command == 'prepare':
            return result

        stage = batch
        for key in ROUNDS:
            if command == 'seal' and phase == key:
                _, sha = reading(root, key, side, actor, stage, True, ids)
                return dict(result, phase=key, sealed={side: sha})
            notes, hashes = {}, {}
            for who in SIDES:
                notes[who], hashes[who] = reading(root, key, who, actors[who], stage, ids=ids)
            if key == 'still':
                if command == 'probes':
                    # Strip choices, rationales and identities. Do not expose reactions
                    # to the other reader, even once both static reviews are ready.
                    return {i: sorted({n['probe'][i] for n in notes.values()
                                       if i in n.get('probe', {})}) for i in ids}
                link = dict(batch=batch, still=hashes, folder=str(folder), media=files)
                if command == 'motion':
                    fresh(root, 'motion')
                    write_new(transition, link)
                require(read(transition) == serialize(link), '动图登记、初读或媒体已变')
                stage = digest(link)
                if command == 'motion':
                    return dict(result, motion=stage)
            if command == 'verify':
                result[key] = notes
        return result


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('base')
    sub = cli.add_subparsers(dest='command', required=True)
    prep = sub.add_parser('prepare')
    for name in (*SIDES, 'folder'):
        prep.add_argument(name)
    seal = sub.add_parser('seal')
    seal.add_argument('phase', choices=ROUNDS)
    seal.add_argument('side', choices=SIDES)
    seal.add_argument('actor')
    sub.add_parser('probes')
    for command in ('motion', 'verify'):
        sub.add_parser(command).add_argument('folder')
    try:
        print(encode(run(**vars(cli.parse_args()))))
    except (ValueError, OSError, KeyError, TypeError, RuntimeError) as exc:
        cli.error(str(exc))

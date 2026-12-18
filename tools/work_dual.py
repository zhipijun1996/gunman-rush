"""Seal two advisory readings of the same four anonymous drafts. Never select a draft."""
import argparse
import json
import re

from dispatch import digest, encode, hashes, load, local, require, single_writer, string
from work_isolate import deliver, digest as digest_bytes, materials, read, serialize
from work_roles import route
import work_spatial as spatial


ROLES = {'room': 'director', 'region': 'region_director'}
CODES = {'01', '02', '03', '04'}


def assign(room, region, authors):
    people = [room, region, *authors]
    require(len(people) == 6 and len(set(people)) == 6
            and all(re.fullmatch(r'[a-z0-9_]+', p) for p in people),
            '须登记四位独立作者和两位不同总监')
    return dict(room=room, region=region, authors=authors)


def check_readings(notes):
    require(isinstance(notes, dict) and set(notes) == CODES, '须逐案评议')
    require(len({string(v, '逐案评议').strip() for v in notes.values()}) == 4, '逐案评议不能重复')


def check_report(report):
    require(isinstance(report, dict) and set(report) == {'readings','preference','reason','risk'},
            '请交逐案意见、倾向、依据与待验风险')
    check_readings(report['readings'])
    for key in ('preference','reason','risk'):
        string(report[key], key)


def sources(base):
    # Verify each issued packet independently. Strip the individual lenses before comparison.
    shared = []
    for i in range(4):
        files, _ = materials(f'{base}/jobs/{i}.json')
        brief = json.loads(files['brief.json'])
        shared.append({k:v for k,v in brief.items() if k not in ('游戏能力','可选问题')})
    require(all(m == shared[0] for m in shared), '四份共同事实不符')
    manifest = load(local(f'{base}/jobs.manifest.json'))
    paths = [f'{base}/{name}.json' for name in ('contract','plan')]
    if '共同事实' in shared[0]:
        paths.append(f'{base}/public.json')
    require(manifest.get('inputs') == hashes(paths), '需同批发散输入与合同')
    return shared[0], hashes([f'{base}/jobs.manifest.json', f'{base}/intent.md', f'{base}/first.json'])


def snapshot(base, actors):
    packet = spatial.run(spatial.parser().parse_args([base+'/group','focus','director']))
    group = load(local(base+'/group/group.json'))
    require(group['round'] == 'revealed' and set(packet['候选']) == CODES, '仅供已初读的四案')
    first = load(local(base+'/first.json'))
    check_readings(first)
    require(json.loads(group['observation']) == first, '须使用同版初读记录')
    common, source = sources(base)
    for key in ('首访','空间与动作','硬职责','条件说明','进程','房间意图'):
        require(packet.get(key) == common.get(key), f'投递与封存不符 {key}')
    for key in ('区域自然','共同事实','可变跳','游戏身份','落脚面','说明','目标'):
        if key in common:
            packet[key] = common[key]
    outputs = {}
    for side, role in ROLES.items():
        task = dict(packet, 只读入口=route(role)['read'])
        task['问题'] = ('独立判断整间房的游玩、空间、挑战及其反例。' if side=='room' else
                      '独立判断各案在区域旅程里的作用、呼应和重复风险。')
        files, _ = deliver(role, task, {})
        outputs[side] = files
    batch = load(local(base+'/group/spatial.json'))['batch']
    return dict(batch=batch, actors=actors, first=digest(first), source=source,
                packets={side:{name: digest_bytes(data) for name,data in files.items()}
                         for side, files in outputs.items()}), outputs


def write_new(path, data):
    with path.open('xb') as stream:
        stream.write(data)


def run(base, command, *, actors=None, side=None, actor=None):
    require(base.startswith('build/'), '仅用 build 下的独立工作目录')
    lock = local(base+'/dual.json')
    root = lock.parent
    with single_writer(lock):
        if command == 'prepare':
            require(actors is not None and not lock.exists() and
                    all(not (root/key).exists() for key in ROLES), '另开独立目录，不能复用双评')
            assign(**actors)
            meta, packets = snapshot(base, actors)
            for key, files in packets.items():
                folder = root/key
                folder.mkdir(mode=0o700)
                for name, data in files.items():
                    write_new(folder/name, data)
            write_new(lock, serialize(dict(meta=meta, signature=digest(meta))))
        state = load(lock)
        meta = state['meta']
        require(state['signature'] == digest(meta), '双评登记已变')
        assign(**meta['actors'])
        fresh, packets = snapshot(base, meta['actors'])
        require(fresh == meta, '初读、派工依据或图文已变化')
        require(command in ('prepare','verify','seal'), '未知操作')
        if command == 'seal':
            require(side in ROLES and actor == meta['actors'][side], '评议者与登记不符')
        if command == 'verify':
            require(all((root/f'{k}.seal.json').is_file() for k in ROLES), '两份独立意见尚未齐全')
        seals, reports = {}, set()
        for key, files in packets.items():
            folder = root/key
            require(not folder.is_symlink() and {p.name for p in folder.iterdir()} == files.keys()
                    and all(read(folder/name)==data for name,data in files.items()), '投递材料有变')
            if command != 'verify' and not (command == 'seal' and key == side):
                continue
            note = local(f'{base}/{key}.json')
            receipt = local(f'{base}/{key}.seal.json')
            expected = meta['actors'][key]
            signing = command == 'seal' and side == key
            report = load(note)
            check_report(report)
            reports.add(digest(report))
            seal = dict(stage=state['signature'], side=key, actor=expected, sha256=digest_bytes(read(note)))
            if signing:
                require(actor == expected and not receipt.exists(), '身份错误或该意见已封存')
                write_new(receipt, serialize(seal))
            require(load(receipt) == seal, '封存意见已变')
            seals[key] = seal['sha256']
        if command == 'verify':
            require(len(reports) == 2, '两份评议完全相同，请检查交付')
        return dict(batch=meta['batch'], sealed=seals, selected=False)


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('base')
    sub = cli.add_subparsers(dest='command', required=True)
    prep = sub.add_parser('prepare')
    prep.add_argument('room')
    prep.add_argument('region')
    prep.add_argument('authors', nargs=4)
    seal = sub.add_parser('seal')
    seal.add_argument('side', choices=ROLES)
    seal.add_argument('actor')
    sub.add_parser('verify')
    args = cli.parse_args()
    try:
        kwargs = {}
        if args.command == 'prepare':
            kwargs['actors'] = assign(args.room, args.region, args.authors)
        if args.command == 'seal':
            kwargs.update(side=args.side, actor=args.actor)
        print(encode(run(args.base, args.command, **kwargs)))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        cli.error(str(exc))

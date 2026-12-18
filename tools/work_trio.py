"""Optional two library authors and one free exploration. Keep identities off review screens."""
import argparse
from dispatch import hashes, local, require, save, single_writer, load
from work_study import packet
from work_isolate import digest, serialize, read
from work_lenses import screened_text
from work_synthesis import screen_room_text
import json

AUTHORS = ('red', 'blue', 'green')


def jobs(base, room):
    files, sources = packet(base, room)
    common = json.loads(files['brief.json'])
    focus = read(local(base + '/focus.txt')).decode().strip()
    if focus:
        common['体验条件'] = screened_text(focus, 80)
        screen_room_text(room, focus)
    sources.update(hashes([base + '/intent.md']))
    sources[base + '/focus.txt'] = digest(read(local(base + '/focus.txt')))
    require(read(local(base + '/intent.md')).strip(), '需先规划区域旅程')
    common['交付'] = '本次是独立动态实验。先自主构思整房，交无署名的几何与实体数据。由统一工具绘制整图和动态。无需 SVG、创作说明或自评。'
    common['目标'] = ('由你自由构思整间房。让实际镜头下的空间、探索与挑战值得玩。'
                    '从不同来向亲自推演，什么让你想继续往前，哪里值得停留或离开直达路线？'
                    '大胆推翻弱方案，地形、威胁和行动一起设计。留白也可以有价值。')
    for name in AUTHORS:
        access = ('主动探索原创机会。允许试做新的环境、生物、机关或交互，也可以用现有规则创造新体验。'
                  '新增规则只交能观察的触发与结果，是否采用看游玩本身。' if name == 'green'
                  else '仅用现有成熟资源及首访能力创作，充分探索空间与玩法的可能。')
        yield name, {**files, 'brief.json': serialize(dict(common, 创作权限=access))}, sources


def run(base, room, prepare=False):
    require(base.startswith('build/'), '需要独立工作目录')
    lock = local(base + '/issue.json')
    with single_writer(lock):
        desk = lock.parent / 'packets'
        if prepare:
            require(not desk.exists() and not lock.exists(), '不可复用派工目录')
        data = dict(room=room, fork_turns='none', packets={})
        for name, files, sources in jobs(base, room):
            folder = desk / name
            if prepare:
                folder.mkdir(mode=0o700, parents=True)
                for key, raw in files.items():
                    (folder / key).write_bytes(raw)
            require(not folder.is_symlink() and set(f.name for f in folder.iterdir()) == set(files)
                    and all(read(folder / k) == v for k, v in files.items()), '派工件改变')
            data['packets'][name] = {k: digest(v) for k, v in files.items()}
            data['sources'] = sources
        require({f.name for f in desk.iterdir()} == set(AUTHORS), '出现额外投递')
        if prepare:
            save(lock, data)
        require(load(lock) == data, '派工来源已变')
        return data


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('base')
    cli.add_argument('room')
    cli.add_argument('action', choices=['prepare', 'verify'])
    args = cli.parse_args()
    run(args.base, args.room, args.action == 'prepare')
    print('OK', args.action)

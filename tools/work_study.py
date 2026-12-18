"""Prepare a single open play study from world facts and existing component behavior."""
import argparse

from dispatch import hashes, load, local, require, save, single_writer
from work_ideation import ideation
from work_isolate import deliver, digest
from work_lenses import GAMEPLAY, motion_facts, screened_text
from work_pair import CATALOG
from work_synthesis import screen_room_text


def packet(base, room):
    paths = [base + '/' + f for f in ('contract.json', 'public.json', 'climate.txt')]
    contract = load(local(paths[0]))
    plan, brief, _ = ideation(room, contract)
    require(plan.get('open') and plan['primary'] == 'play' and plan['mode'] == 'solo'
            and not plan.get('duties') and not plan['brief'] and not contract.get('history'),
            '基础实验仅限无预设职责的开放玩法单稿')
    values = load(local(paths[1]))
    require(set(values) == {'共同事实'}, '只收共同事实')
    climate = screened_text(local(paths[2]).read_text().strip(), 120)
    facts = screened_text(values['共同事实'], 300)
    library = load(local(CATALOG))
    behaviors = [screened_text(r['fact'], 140) for r in library]
    screen_room_text(room, climate, facts, *behaviors)
    brief.update(motion_facts(), 区域自然=climate, 共同事实=facts, 游戏能力=GAMEPLAY,
                 成熟事实=behaviors,
                 目标='这一次只用已有的成熟怪物、机关和首访角色能力。由你安排整间房，打磨空间、探索、威胁与挑战。'
                 '先看见各个来向的玩家会被哪里吸引，亲手会做什么。可以留白。用环境和动作让人自己看懂。'
                 '材料为可用事实，无需全用，具体组合仍要实测。本次不发明新规则。')
    return deliver('ideation', brief, hashes([*paths, CATALOG, *[r['source'] for r in library]]))


def run(base, room, issue=False):
    require(base.startswith('build/'), '只用独立工作目录')
    lock = local(base + '/desk.manifest.json')
    with single_writer(lock):
        files, sources = packet(base, room)
        folder = lock.parent / 'desk'
        record = dict(room=room, sources=sources, fork_turns='none',
                      files={k: digest(v) for k,v in files.items()})
        if issue:
            require(not lock.exists() and not folder.exists(), '另开全新投递目录')
            folder.mkdir(mode=0o700)
            for k, v in files.items():
                (folder/k).write_bytes(v)
            save(lock, record)
        require(load(lock) == record and not folder.is_symlink()
                and {p.name for p in folder.iterdir()} == set(files)
                and all(local(f'{base}/desk/{k}').read_bytes() == v for k,v in files.items()),
                '投递、指引或专业资料已变化')
        return record


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('base')
    cli.add_argument('room')
    cli.add_argument('action', choices=['prepare', 'verify'])
    args = cli.parse_args()
    run(args.base, args.room, args.action == 'prepare')
    print('OK', args.action)

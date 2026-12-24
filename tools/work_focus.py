"""Single commission. Reuse the anonymous projection, seal before engineering."""
import argparse
import secrets
from dispatch import local, require, load, single_writer
from work_concepts import CRAFT_VERSION, projections
from work_isolate import digest, read
from work_screen import write_new

ASSIGN = ('从玩家镜头推演最省事的自然走法，删掉压力后行动有何变化，'
          '哪里玩家会误以为能通行。只交工程师能据以实现的空间和行为，勿写自评。')


def run(base, room, action, seed=None):
    require(base.startswith('build/'), '须独立工作目录')
    lock = local(base + '/focus.issue.json')
    root = lock.parent
    folder = root / 'packet'
    with single_writer(lock):
        craft_version = CRAFT_VERSION
        if action == 'prepare':
            require(not lock.exists() and not folder.exists(), '请换新目录')
            if seed is None:
                seed = secrets.token_hex(12)
        else:
            issued = load(lock)
            seed = issued['seed']
            craft_version = issued.get('craft_version', 1)
        seats = projections(base, room, seed, craft_version=craft_version)
        _, files, sources = next(p for p in seats if p[0] == 'c')
        issue = dict(room=room, seed=seed, sources=sources, fork_turns='none',
                     message=ASSIGN, packet={k:digest(v) for k,v in files.items()})
        if craft_version != 1:
            issue['craft_version'] = craft_version
        if action == 'prepare':
            folder.mkdir(mode=0o700)
            for k,v in files.items():
                (folder / k).write_bytes(v)
            write_new(lock, issue)
        require(load(lock) == issue and not folder.is_symlink()
                and set(p.name for p in folder.iterdir()) == set(files)
                and all(read(folder / k) == v for k,v in files.items()), '委托或匿名包有变动')
        if action in ('freeze', 'handoff'):
            draft = read(root / 'draft.md')
            require(draft.strip(), '先交整房主稿')
            seal = dict(issue=digest(read(lock)), draft=digest(draft))
            target = root / 'focus.seal.json'
            if action == 'freeze':
                write_new(target, seal)
            require(load(target) == seal, '封稿有变动')
    return [str(folder)] if action == 'prepare' else [str(root / 'draft.md')]


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base')
    parser.add_argument('room')
    parser.add_argument('action', choices=['prepare','freeze','handoff'])
    parser.add_argument('--seed', type=int)
    print(*run(**vars(parser.parse_args())))

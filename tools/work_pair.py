"""Two open play drafts, with a single optional difference in available evidence."""
import argparse
import secrets

from dispatch import encode, hashes, load, local, require, save, single_writer
from work_ideation import ideation, write_packets
from work_isolate import ENTRIES, materials, run as isolate, serialize
from work_lenses import GAMEPLAY, motion_facts, screened_text
from work_synthesis import screen_room_text

CATALOG = 'tools/m8/data/repertoire.json'
GOAL = ('创作一间以游玩为重的中型房。用你的想象力把它做成一个值得亲手探索的地方。'
        '重点打磨实际视野下整段旅程的连贯、威胁和挑战。让人有机会察觉危险、主动应对并改变局势。'
        '已有行为和新创意均可自由取舍。具体组合与新规则需另验。')


def project(base, room):
    require(base.startswith('build/'), '仅在 build 下开新批次')
    rows = load(local(CATALOG))
    require(isinstance(rows, list) and rows and all(isinstance(row, dict)
            and set(row) == {'source', 'fact'} for row in rows), '须提供可核实的成熟事实')
    paths = [f'{base}/{name}' for name in ('contract.json', 'public.json', 'climate.txt', 'intent.md')]
    inputs = hashes([*paths, CATALOG, *[r['source'] for r in rows]])
    contract, public = [load(local(path)) for path in paths[:2]]
    require(isinstance(public, dict) and set(public) == {'共同事实'}, '须提供匿名共同事实')
    mission, common, _ = ideation(room, contract)
    require(mission.get('open') and not mission.get('duties') and not mission['brief']
            and mission['primary'] == 'play' and mission['mode'] == 'duo'
            and not contract.get('history'), '只适用于空职责的开放玩法双案')
    climate = screened_text(local(paths[2]).read_text().strip(), 120)
    facts = screened_text(public['共同事实'], 300)
    evidence = [screened_text(row['fact'], 140) for row in rows]
    require(len(set(evidence)) == len(evidence), '成熟事实有重复')
    screen_room_text(room, climate, facts, *evidence)
    common.update(motion_facts(), 区域自然=climate, 共同事实=facts, 游戏能力=GAMEPLAY, 目标=GOAL)
    return common, evidence, inputs


def issue(base, room):
    manifest = local(base + '/jobs.manifest.json')
    with single_writer(manifest):
        root = manifest.parent / 'jobs'
        require(not manifest.exists() and not root.exists(), '另开新目录投递')
        common, evidence, inputs = project(base, room)
        row = secrets.randbelow(2)
        write_packets(root, room, common, [dict(成熟事实=evidence) if i == row else {} for i in range(2)])
        issued = hashes([f'{base}/jobs/{i}.json' for i in range(2)])
        require(hashes(inputs) == inputs, '投递期间依据有变')
        save(manifest, dict(issued, pair=1, inputs=inputs))
    return dict(room=room, packets=2)


def verify(base):
    """Rebuild the common contract and check that only one desk got the exact catalog."""
    group = load(local(base + '/group/group.json'))
    common, evidence, inputs = project(base, group['room'])
    manifest = base + '/jobs.manifest.json'
    record = load(local(manifest))
    require(record.get('pair') == 1 and record['inputs'] == inputs, '双案依据与批次不符')
    message = dict(common, 只读入口=ENTRIES)
    expected = sorted([serialize(message), serialize(dict(message, 成熟事实=evidence))])
    jobs = [f'{base}/jobs/{i}.json' for i in range(2)]
    actual = sorted(materials(job)[0]['brief.json'] for job in jobs)
    require(actual == expected, '公共条件须一致且恰有一份收到同版成熟事实')

    # Recheck the copies actually issued, including their frozen role instructions.
    receipts = {}
    for path in local(manifest).parent.glob('*.manifest.json'):
        if path.name in ('jobs.manifest.json', 'initial.manifest.json'):
            continue
        record = load(path)
        for job in jobs:
            if job in record.get('sources', {}):
                require(job not in receipts, '重复的作者投递')
                folder = base + '/' + path.name.removesuffix('.manifest.json')
                receipts[job] = isolate('verify', job, folder)['manifest']
    require(set(receipts) == set(jobs), '须复核两份实际投递清单')
    return common, hashes([manifest, base + '/first.json', base + '/intent.md', *receipts.values()])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base')
    parser.add_argument('room')
    args = parser.parse_args()
    try:
        print(encode(issue(args.base, args.room)))
    except (OSError, KeyError, TypeError, ValueError) as error:
        parser.error(str(error))

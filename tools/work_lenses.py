"""Prepare four private first-pass messages with the same anonymous visit contract."""
import argparse

from dispatch import encode, load, local, require, single_writer
from work_ideation import ideation, write_packets


# Production sources under production/game/. Only the values below go to the authors.
SUPPLEMENTS = (
    {},
    # enemies/behaviors/{enemy_patrol_ai,enemy_attack_behavior}.gd
    dict(可选知识='生物能在一定范围内巡逻，遇阻折返。攻击可以有预兆、出手和恢复阶段。',
         可选问题='玩家看懂对方的意图后，会想尝试什么？'),
    # world/mechanisms/hazards/{hazard_area,hazard_exposure,environment_shelter}.gd
    dict(可选知识='环境危险可以持续生效，也能周期性预警和生效。局部防护能暂时隔绝特定来源的伤害。',
         可选问题='玩家能怎样试探环境，改变自己面临的风险？'),
    # rewards/drops/world_resource_pickup.gd
    dict(可选知识='资源能在靠近且视线畅通时拾取。领取结果可以永久记录，回访时保留。',
         可选问题='什么发现值得玩家亲自去确认？回来时它还有什么意义？'),
)


def prepare(root, room, contract):
    program, common, _ = ideation(room, contract)
    require(program['count'] == len(SUPPLEMENTS), '当前合同需要四案才可使用此入口')
    common.pop('可用系统', None)
    common['目标'] = '实际游玩体验和挑战优先。可自由提出新机制。'
    return write_packets(root, room, common, SUPPLEMENTS)


def run(args):
    require(args.folder.startswith('build/'), '草稿工作区须放在 build/')
    manifest = local(args.folder + '/group.json')
    with single_writer(manifest):
        root = manifest.parent
        require(not any(root.iterdir()), '每轮选择使用独立空目录')
        return prepare(root, args.room, load(local(args.contract)))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder')
    parser.add_argument('room')
    parser.add_argument('contract')
    try:
        print(encode(run(parser.parse_args())))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        parser.error(str(exc))

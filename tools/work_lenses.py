"""Prepare four private first-pass messages with the same anonymous visit contract."""
import argparse
import re

from work_synthesis import anonymous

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


def motion_facts():
    """Keep the dispatch note outside anonymous_facts and all sealed review folders."""
    # JumpAbility.update_hold precedes PlayerMotor.step. Ground to apex in the
    # 60 Hz touch trace, first held jump without firing: 22 ticks, 150.375 units.
    return dict(可变跳='地面起跳后，长按在前 0.13 秒内持续补充上升速度，每步再计重力。'
                '松开会截断上升，最早在起跳后 0.10 秒生效。'
                '一次 60 Hz 无反冲实测中，长按至顶，角色中心经 22 个物理步升高约 150 个世界单位。'
                '此为实测示例，可达极限需另验。')


def revised_questions(questions):
    """Only send the separately screened, open question intended for this author."""
    require(isinstance(questions, dict) and set(questions) == set('0123'), '须逐包给出问题，可留空')
    for i, source in enumerate(SUPPLEMENTS):
        label = questions[str(i)]
        require(isinstance(label, str) and len(label) <= 120 and
                (not label or (label.endswith('？') and label.count('？') == 1 and
                 not re.search(r'[\r\n/\\]|[A-Za-z]\d+|\d|旧稿|上轮|总监|其他组|此前方案', label))),
                '只给一句经脱敏核对的开放问题')
        anonymous(label)
        part = {k: v for k, v in source.items() if k != '可选问题'}
        if label:
            part['可选问题'] = label
        yield part


def prepare(root, room, contract, questions=None):
    program, common, _ = ideation(room, contract)
    require(program['count'] == len(SUPPLEMENTS), '当前合同需要四案才可使用此入口')
    common.pop('可用系统', None)
    common.update(motion_facts())
    common['目标'] = ('实际游玩体验和挑战优先。可自由提出新机制。'
                    '先设想普通玩家会遇到的局面、压力与反制，以及他为什么愿意主动尝试，再依此决定空间和画面。')
    supplements = SUPPLEMENTS
    if questions is not None:
        supplements = tuple(revised_questions(questions))
    return write_packets(root, room, common, supplements)


def run(args):
    require(args.folder.startswith('build/'), '草稿工作区须放在 build/')
    manifest = local(args.folder + '/group.json')
    with single_writer(manifest):
        root = manifest.parent
        require(not any(root.iterdir()), '每轮选择使用独立空目录')
        questions = load(local(args.questions)) if getattr(args, 'questions', None) else None
        return prepare(root, args.room, load(local(args.contract)), questions)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--questions', help='重新起稿时由总监提供的匿名开放问题 JSON')
    parser.add_argument('--motion-only', action='store_true', help='仅输出匿名动作事实，随挑战顾问派发消息附送')
    for name in ('folder', 'room', 'contract'):
        parser.add_argument(name, nargs='?')
    args = parser.parse_args()
    if args.motion_only and (args.folder is not None or args.questions):
        parser.error('--motion-only 单独使用')
    if not args.motion_only and args.contract is None:
        parser.error('请提供 folder room contract')
    try:
        print(encode(motion_facts() if args.motion_only else run(args)))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        parser.error(str(exc))

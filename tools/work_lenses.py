"""Prepare four private first-pass messages with the same anonymous visit contract."""
import argparse
import re

from work_synthesis import anonymous, screen_room_text

from dispatch import encode, hashes, load, local, require, save, single_writer
from work_ideation import ideation, write_packets


# Verified against production/game/{player,combat/weapons,enemies/behaviors,
# world/components,world/mechanisms/hazards,rewards/drops}. Behaviour families,
# not promises that a particular interaction has already been implemented.
GAMEPLAY = {
    '玩家': '可以移动、控制跳高、瞄准射击。射击既能伤敌又产生反向位移。地面可连续开火，有冷却。'
          '首访空中射击次数见基础运动，落地补充。受伤会损失生命，基础反冲没有无敌保护。',
    '生物': '地面及空中生物可以巡逻、感知、追击、冲撞、跃扑或远射。攻击可有预兆、出手和收势。'
          '伤害来自具体接触部位或攻击。可受击、短暂停顿、被击杀，取决于行为和状态。',
    '环境': '实体能阻挡通行，单向面能从下穿过。危险可持续、移动或周期出现，也能有局部遮护。'
          '踩踏、命中或穿越可触发变化。可改变支撑、破坏物体、切换通路或留下状态。',
    '探索': '边界可以连接其他空间。可利用视线、隐藏通道、近路和能力差异组织探索。'
          '资源可拾取，领取或解锁结果可跨访问保留。',
}
# One unguided control. All four get identical game knowledge.
SUPPLEMENTS = (
    {},
    dict(可选问题='从沿途的局面变化出发，玩家原来奏效的做法何时需要调整，他怎样重新取得主动？'),
    dict(可选问题='从整房空间出发，沿途看见和到达的地方怎样互相影响，让玩家改变对方向和机会的判断？'),
    dict(可选问题='从系统之间的关系出发，玩家怎样在不同处境下发现、利用甚至改变它们彼此的作用？'),
)
TWO_PLUS_TWO = SUPPLEMENTS[:2] + (
    dict(可选问题='大胆设想，随时可放弃。什么会让玩家对眼前同一片空间产生全新的理解？'),
    dict(可选问题='大胆设想，随时可放弃。玩家介入一件原本正在发生的事，可能改变什么？'),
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
    for i in range(len(SUPPLEMENTS)):
        label = questions[str(i)]
        require(isinstance(label, str) and len(label) <= 120 and
                (not label or (label.endswith('？') and label.count('？') == 1 and
                 not re.search(r'[\r\n/\\]|[A-Za-z]\d+|\d|旧稿|上轮|总监|其他组|此前方案|风铃平原', label))),
                '只给一句经脱敏核对的开放问题')
        anonymous(label)
        part = {}
        if label:
            part['可选问题'] = label
        yield part


def prepare(root, room, contract, questions=None, *, two_plus_two=False):
    program, common, _ = ideation(room, contract)
    require(program['count'] == len(SUPPLEMENTS), '当前合同需要四案才可使用此入口')
    if two_plus_two:
        require(program.get('open') and not program['brief'], '两常规两探索仅用于开放四案')
        require(questions is None, '两常规两探索与重写问题单独使用')
    common.pop('可用系统', None)
    common.update(motion_facts())
    common['游戏能力'] = GAMEPLAY
    common['目标'] = ('实际游玩体验和挑战优先。创作一整段让人想亲自玩的旅程。跟着普通玩家从进房走到出口，'
                    '让沿途的行动、压力与反制形成有变化的节奏。空间、玩法和关系由你创造。'
                    '可选问题仅供启发，游戏能力按需使用，可创造新机制，具体联动待验证。')
    supplements = TWO_PLUS_TWO if two_plus_two else SUPPLEMENTS
    if questions is not None:
        supplements = tuple(revised_questions(questions))
        screen_room_text(room, *questions.values())
    return write_packets(root, room, common, supplements)


def run(args):
    require(args.folder.startswith('build/'), '草稿工作区须放在 build/')
    manifest = local(args.folder + '.manifest.json')
    root = local(args.folder + '/group.json').parent
    with single_writer(manifest):
        require(not manifest.exists(), '已有同名派工清单，请另选新目录')
        root.mkdir(parents=True, exist_ok=True)
        require(not any(root.iterdir()), '每轮选择使用独立空目录')
        questions = load(local(args.questions)) if getattr(args, 'questions', None) else None
        result = prepare(root, args.room, load(local(args.contract)), questions,
                         two_plus_two=getattr(args, 'two_plus_two', False))
        save(manifest, hashes([f'{args.folder}/{i}.json' for i in range(result['packets'])]))
        return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--questions', help='重新起稿时由总监提供的匿名开放问题 JSON')
    mode.add_argument('--two-plus-two', action='store_true', help='开放四案采用两常规、两大胆探索的可选启发')
    mode.add_argument('--motion-only', action='store_true', help='仅输出匿名动作事实，随挑战顾问派发消息附送')
    for name in ('folder', 'room', 'contract'):
        parser.add_argument(name, nargs='?')
    args = parser.parse_args()
    if args.motion_only and args.folder is not None:
        parser.error('--motion-only 单独使用')
    if not args.motion_only and args.contract is None:
        parser.error('请提供 folder room contract')
    try:
        print(encode(motion_facts() if args.motion_only else run(args)))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        parser.error(str(exc))

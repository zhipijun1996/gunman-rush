"""Prepare four private first-pass messages with the same anonymous visit contract."""
import argparse
import re
import unicodedata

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


# Individual observations, drawn from the same controls and geometry as above.
OBSERVATIONS = {
    'free': '',
    'space': '视野以世界单位计。角色中心到落脚面之间还有半个碰撞体的高度。',
    'action': '瞄准方向与反冲方向相反。开火有冷却，空中可开火的次数和冷却时间分别计算。',
    'world': '环境的状态可在房内改变。永久变动和跨房保留需要单独核实。',
}


def screened_text(value, limit):
    require(isinstance(value, str) and 0 < len(value) <= limit and value == value.strip()
            and value.isprintable() and any(c.isalpha() for c in value), '请使用简短的单行匿名文本')
    normalized = unicodedata.normalize('NFKC', value)
    anonymous(normalized)
    require(not re.search(r'(?i)[/\\]|[a-z]\d+|旧案|旧稿|上轮|总监|其他组|此前方案|'
                          r'区域提案|作者|分组|派工|切入点|free|space|action|world|focus|lanes?|variety',
                          normalized), '请移除来源、分组和身份信息')
    return value


def varied_packets(room, common, plan, facts):
    require(isinstance(plan, dict) and set(plan) == {'climate', 'lanes'}
            and isinstance(plan['lanes'], list) and len(plan['lanes']) == 4,
            '需给出匿名气候和四份独立输入')
    common['区域自然'] = screened_text(plan['climate'], 240)
    shared = [common['区域自然']]
    if facts is not None:
        require(isinstance(facts, dict) and set(facts) == {'共同事实'}, '公共材料仅接受共同事实')
        common['共同事实'] = screened_text(facts['共同事实'], 600)
        shared.append(common['共同事实'])
    require(not any(re.search(r'[？?]', line) for line in shared), '共同材料只收事实陈述')
    questions = {}
    for i, lane in enumerate(plan['lanes']):
        require(isinstance(lane, dict) and set(lane) == {'focus', 'question'}
                and isinstance(lane['focus'], str) and lane['focus'] in OBSERVATIONS,
                '每份输入只接受已知 focus 和可留空的 question')
        label = lane['question']
        if label != '':
            screened_text(label, 120)
            require(not re.search(r'[。！？!?；;]', label[:-1]), '只给一句开放问题')
        questions[str(i)] = label

    parts = list(revised_questions(questions))
    screen_room_text(room, *shared, *questions.values())
    for lane, part in zip(plan['lanes'], parts, strict=True):
        fact = OBSERVATIONS[lane['focus']]
        if fact:
            part['游戏能力'] = fact
    common['说明'] += '瞄准射击可伤敌，开火产生反冲。反冲期间仍可能受伤。可用的奖励有收集要素和金币。'
    common['目标'] = ('自由构思一整间房。跟着玩家在普通视野中从入口连续玩到出口，'
                    '让人有理由主动探索，也有值得亲手尝试的挑战。')
    return parts


def prepare(root, room, contract, questions=None, *, two_plus_two=False, variety=None, facts=None):
    program, common, _ = ideation(room, contract)
    require(program['count'] == len(SUPPLEMENTS), '当前合同需要四案才可使用此入口')
    if two_plus_two:
        require(program.get('open') and not program['brief'], '两常规两探索仅用于开放四案')
        require(questions is None, '两常规两探索与重写问题单独使用')
    common.pop('可用系统', None)
    common.update(motion_facts())
    require(facts is None or variety is not None, '--facts 仅与 --variety 配用')
    if variety is not None:
        require(program.get('open') and not program['brief'], '独立输入仅用于开放四案')
        require(not two_plus_two and questions is None, '独立输入与旧问题模式互斥')
        parts = varied_packets(room, common, variety, facts)
        return write_packets(root, room, common, parts)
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
        variety = getattr(args, 'variety', None)
        facts = getattr(args, 'facts', None)
        require(facts is None or variety is not None, '--facts 仅与 --variety 配用')
        inputs = {}
        plan = public = None
        if variety is not None:
            paths = [args.contract, variety]
            if facts is not None:
                require(local(facts) == local(args.contract).with_name('public.json'),
                        '共同事实须为合同同级 public.json')
                paths.append(facts)
            inputs = hashes(paths)
            plan = load(local(variety))
            require(isinstance(plan, dict), '独立输入须为 JSON 对象')
            if facts is not None:
                public = load(local(facts))
                require(isinstance(public, dict), '共同事实须为 JSON 对象')
        result = prepare(root, args.room, load(local(args.contract)), questions,
                         two_plus_two=getattr(args, 'two_plus_two', False), variety=plan, facts=public)
        issued = hashes([f'{args.folder}/{i}.json' for i in range(result['packets'])])
        if inputs:
            require(hashes(inputs) == inputs, '投递期间输入有变动')
            issued['inputs'] = inputs
        save(manifest, issued)
        return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--questions', help='重新起稿时由总监提供的匿名开放问题 JSON')
    mode.add_argument('--two-plus-two', action='store_true', help='开放四案采用两常规、两大胆探索的可选启发')
    mode.add_argument('--motion-only', action='store_true', help='仅输出匿名动作事实，随挑战顾问派发消息附送')
    mode.add_argument('--variety', help='开放四案的匿名气候与各自可选的知识和问题 JSON')
    parser.add_argument('--facts', help='配合 --variety 指定合同同级的 public.json')
    for name in ('folder', 'room', 'contract'):
        parser.add_argument(name, nargs='?')
    args = parser.parse_args()
    if args.facts is not None and args.variety is None:
        parser.error('--facts 仅与 --variety 配用')
    if args.motion_only and args.folder is not None:
        parser.error('--motion-only 单独使用')
    if not args.motion_only and args.contract is None:
        parser.error('请提供 folder room contract')
    try:
        print(encode(motion_facts() if args.motion_only else run(args)))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        parser.error(str(exc))

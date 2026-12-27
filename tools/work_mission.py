"""Translate a typed visit contract to a private staffing plan or a single role's question."""
import argparse

from dispatch import encode, load, local, require, string
from m69 import brief as plains
from work_duty import room_duties
from work_roles import route


ABILITIES = {'W': '爬墙', 'H': '钩索', 'D': '二段跳', 'Q': '反冲无敌'}
HISTORY = {
    'recoil': '已接触用反冲改变空中方向',
    'timing': '已接触观察节奏后穿越',
    'patrol': '已接触巡逻和冲锋的威胁',
    'optional': '已接触离开主路寻找回报',
    'shortcut': '已接触从另一侧打开近路',
    'return': '已接触获得能力后折返',
}
MODES = {'solo': 1, 'duo': 2, 'studio': 4}
# Only attached by an explicit visit contract. Keep the original open briefs usable.
RETURN_VISITS = {
    'from_factory': ('P14', '从右侧齿轮工城回到熟悉的开阔草原，主要用沿途景象让人感到这种变化，路上遇到一些怪物。'),
    'homeward': ('P13', '从右侧回到草原，左行是回家的老路，向下是继续探索的路。用整房景物让人认得方向，路上遇到一些怪物。'),
    'to_caverns': ('P15', '从上方草原走向下方蕈灯地穴，让沿途的景象勾起继续深入的期待，遇见一些怪物，回望仍认得归路。'),
}
EXPERIENCES = {
    **{key: text for key, (_, text) in RETURN_VISITS.items()},
    'company': '从哪头进来，即使不搭乘也要在穿越时看懂风铃平原生灵带来的危险，利用高低空间主动应对，愿意靠近的人能凭一枪把戒备变成借力，认出何时能站稳、分开后它去了哪里，真正随它走过一段再择机跃离，亲手拿到一枚可错过的金币。',
    'seek': '让玩家在探索整间房时，通过观察和简单的挑战有所收获。',
    'fork': '让玩家在探索整间房时，凭观察发现两条走法不同的路。每条路上都有简单的挑战，各通向一份收获。',
}
PACE = {'calm': '舒缓', 'build': '渐紧', 'peak': '高压', 'release': '回落'}
MISSIONS = {
    'landmark': dict(mode='duo', deepen=['composition', 'art'],
                     intent='让玩家记住这里，并凭印象认路',
                     art_review='移动中最先认出的是什么？换个方向还认得吗？',
                     gameplay_review='回到这里时，玩家能借熟悉的特征判断去向吗？',
                     director='这处记忆在区域里有何独特作用？'),
    'connector': dict(mode='solo', deepen=['level'],
                      intent='让来去自然，顺畅衔接前后的节奏',
                      art_review='转场时出口和落脚处能否及时进入视野？',
                      gameplay_review='往返中哪里会误走或被迫停顿？',
                      director='从相邻经历走来，这段停留的长短合适吗？'),
    'play': dict(mode='duo', deepen=['level', 'challenge', 'encounter'],
                 intent='让各条路线沿途都有值得琢磨的局部玩法，亮点之外也好玩',
                 art_review='连续行动时能及时读出下一处选择及其后果吗？',
                 gameplay_review='分路实走时，哪些段落有意思，哪些只剩赶路或重复？',
                 director='各段乐趣如何呼应，局部亮点是否掩盖了其余路段的空白？'),
    'explore': dict(mode='studio', deepen=['level', 'composition', 'challenge'],
                    intent='让分支各有发现又能彼此串联，走到每个尽头都有收获',
                    art_review='分岔和重逢处有哪些能辨认方向的视觉线索？',
                    gameplay_review='逐路走到底发现了什么，折返后还能接上原来的探索吗？',
                    director='各片空间能独立成立又让人理解它们的联系吗？'),
    'feature': dict(mode='studio', deepen=['level', 'art', 'composition'],
                    intent='给玩家一段在别处难以替代的体验',
                    art_review='最特殊的瞬间在实际镜头里是否清楚？',
                    gameplay_review='玩家能亲自感受这处独特之处，并理解自己的行动结果吗？',
                    director='拿掉最显眼的设计，整个区域会失去什么？'),
    'service': dict(mode='solo', deepen=['level', 'story'],
                    intent='让玩家容易理解并使用这里提供的功能，再从容离开',
                    art_review='需要使用的地方是否一眼能找到，状态变化是否看得清？',
                    gameplay_review='找到、使用、再离开时，哪里会困惑或多走冤枉路？',
                    director='这项功能在此时此地是否方便，反复使用会不会拖慢行程？'),
}
DEFAULT_REVIEW = dict(art_review='实际视野中，形体层次和行动线索是否清楚？',
                      gameplay_review='首访与回访时，玩家实际做出了哪些选择？',
                      director='这段体验对所在区域有何价值？')
QUESTIONS = {
    'level': '往返实走时，空间和行动怎样共同支持这段经历？',
    'composition': '整房和近处各有什么造型值得保留？试着重组平台、空隙与危险，沿角色视野比较构图和动作的得失。',
    'art': '如何用视觉关系传达这段经历并保护行动线索？',
    'story': '这里的用途和使用后的变化，怎样让玩家自然理解？',
    'challenge': '哪些地方值得玩家做判断，哪些地方应该留出喘息？',
    'encounter': '若有动态行为，玩家能如何察觉、应对并重新尝试？',
    'enemy': '试作取舍时，什么值得玩家观察？看懂后能主动利用什么？尝试后的反馈与直觉哪里相合或相悖？',
    'engineer': '哪一处假设最需要用真实身体、相机与输入先行验证？',
}


REGIONAL_QUESTIONS = {
    'level': '玩家在这里看见或听见什么才想离开近路？到达和折返时，对这片地方的认识怎样变化？',
    'composition': '移动中哪里让人认出这片地方？哪些轮廓会让人以为能过去或能碰，靠近时会怎样？',
    'art': '哪些当地的形态或动势会让人想靠近？怎样让能互动的东西和景物各自读得清？',
    'story': '玩家凭什么猜到此处原来的用途？亲自试过后，什么会让人想再去别处看看？',
    'challenge': '哪些环境变化值得停步观察或试探？玩家据此改变走法会发现什么？',
    'encounter': '当地的动静如何预示接触的后果？哪些行为能引出新的走法，哪些只会妨碍探索？',
    'enemy': '这种生物在当地做什么？换个来向或地形，玩家还能认出并借用它的习性吗？',
    'engineer': '跟随镜头里，哪些接触预期可能与实际结果不符？如何实测行动前后的线索和反馈？',
    'art_review': '遮去地名，画面哪里能辨出区域？哪一刻最容易把景物当成交互物，或漏掉真正的互动机会？',
    'gameplay_review': '哪条线索让人想偏离直路？实际接触的结果与事前判断有何出入，回来时还想尝试什么？',
    'quality': '放下最醒目的地标，哪里仍值得探过去？哪里只剩装饰、误导或无回报的绕行？',
    'director': '哪些亲手做出的选择让这里有别于别处？从首遇和实走看，哪些期待得到了回应，哪些假设应当放弃？',
}


def plan(contract, *, room=None):
    """Validate the shared fields here. prepare additionally checks real ports and reachability."""
    required = {'entry', 'goal', 'abilities'}
    optional = {'history', 'stage', 'mission', 'experience'}
    require(isinstance(contract, dict) and required <= contract.keys() <= required | optional,
            '只接受 entry、goal、abilities 以及可选 history、stage、mission、experience')
    for field in ('entry', 'goal'):
        string(contract[field], field)
    for field, valid in [('abilities', ABILITIES), ('history', HISTORY)]:
        values = contract.get(field, [])
        require(isinstance(values, list) and all(isinstance(v, str) and v in valid for v in values)
                and len(values) == len(set(values)), f'{field} 必须是无重复的已知代号列表')
    require(contract.get('stage', '未指定') in ('早期', '中期', '后期', '未指定'), '未知进程')
    result = program(contract.get('mission', {}), room=room)
    if 'experience' in contract:
        key = contract['experience']
        require(isinstance(key, str) and key in EXPERIENCES, '未知的 experience 体验委托')
        if key in RETURN_VISITS:
            require(room == RETURN_VISITS[key][0], '回程委托与房间不匹配')
        result['experience'] = key
        result['brief'] = EXPERIENCES[key]
    return result


def intent(primary, secondary):
    brief = MISSIONS[primary]['intent'] + '。' if primary else ''
    if secondary:
        brief += '可兼顾' + '、'.join(MISSIONS[key]['intent'] for key in secondary) + '。'
    return brief


def plains_intent(result, soft, opened):
    """Preserve staffing without turning private pacing into a creative prompt."""
    if 'experience' in result:
        return EXPERIENCES[result['experience']]
    return '' if opened else soft or intent(result['primary'], result['secondary'])


def program(mission, *, room=None):
    """Staffing and review defaults also apply to older workflows without a visit contract."""
    require(isinstance(mission, dict) and mission.keys() <= {'primary', 'secondary', 'before', 'after', 'mode'},
            'mission 只接受 primary、secondary、before、after、mode')
    primary = mission.get('primary')
    require(not mission or isinstance(primary, str) and primary in MISSIONS, '需要已知的 primary 代号')
    secondary = mission.get('secondary', [])
    require(isinstance(secondary, list) and all(isinstance(v, str) and v in MISSIONS for v in secondary)
            and primary not in secondary and len(set(secondary)) == len(secondary), 'secondary 需要不同的其他使命代号')
    recommended = MISSIONS[primary]['mode'] if primary else 'studio'
    mode = mission.get('mode', recommended)
    require(isinstance(mode, str) and mode in MODES, 'mode 只接受 solo、duo、studio')
    aims = [MISSIONS[k] for k in [primary, *secondary]] if primary else []
    brief = intent(primary, secondary)
    for key, label in [('before', '进入前'), ('after', '离开后')]:
        if key in mission:
            pace = mission[key]
            require(isinstance(pace, str) and pace in PACE, f'{key} 需要已知节奏代号')
            brief += label + '节奏' + PACE[pace] + '。'
    deepen = list(dict.fromkeys(role for aim in aims for role in aim['deepen'])) or ['composition', 'challenge']
    if 'composition' not in deepen:
        deepen.append('composition')
    review = {role: ''.join(a[role] for a in aims) or default for role, default in DEFAULT_REVIEW.items()}
    result = dict(primary=primary, secondary=secondary, before=mission.get('before'), after=mission.get('after'),
                  recommended_mode=recommended, mode=mode, count=MODES[mode], brief=brief,
                  deepen=deepen, review=review,
                  quality='暂时放下最吸睛之处，沿直穿、边路和返程找最弱的一段。它有必要保留吗？怎样复测？')
    if room is not None:
        duties = room_duties(room)
        if room in plains.ROOMS:
            clauses, soft, result['open'] = plains.card(room)
            duties.update(clauses)
            result['brief'] = plains_intent(result, soft, result['open'])
            if brief and brief != result['brief']:
                result['merge_brief'] = brief
        if duties:
            result['duties'] = duties
    return result


def for_role(result, role, *, region=None):
    """Never include other roles, private staffing or dispatch these as blind packets."""
    questions = {**QUESTIONS, **result['review'], 'quality': result['quality']}
    require(role in questions, '请使用受支持的深化或审核角色，首轮与盲审走专用入口')
    packet = dict(只读入口=route(role)['read'], 房间意图=result['brief'], 问题=questions[role])
    if 'duties' in result:
        packet['硬职责'] = result['duties']
    if region:
        identity = dict(region['identity'])
        if result.get('merge_brief') and (role in QUESTIONS or role == 'director'):
            packet['原委托（合流时核对）'] = result['merge_brief']
        # Retain the signed historic region record. Only project its current scope.
        if identity.get('来源') == 'docs/data/creative_direction/windchime_plains.json':
            identity['方向'] = identity['方向'].replace('和共用像素画风', '')
            if role in ('art', 'composition', 'director', 'art_review'):
                packet['画风依据'] = '用户已选 P06《晨潮》返工版，见 docs/bible/dawn_style.md。灰盒只核空间与可读性。'
        packet.update(区域方向=identity, 区域问题=REGIONAL_QUESTIONS[role])
        if role in QUESTIONS or role == 'director':
            packet['总监提议（待验证）'] = region['proposal']
    return packet


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    command = parser.add_subparsers(dest='action', required=True).add_parser('plan')
    command.add_argument('contract', help='与 prepare 共用的仓库相对合同路径')
    command.add_argument('--room', help='从绑定房源与锁包提取不可取消的职责')
    command.add_argument('--role', help='仅输出本角色的只读入口、匿名意图和问题')
    args = parser.parse_args()
    try:
        result = plan(load(local(args.contract)), room=args.room)
        print(encode(result if args.role is None else for_role(result, args.role)))
    except (OSError, KeyError, TypeError, ValueError) as exc:
        parser.error(str(exc))

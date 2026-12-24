"""Build anonymous first-pass packets from typed constraints, never from prose."""
import math

from dispatch import encode, require, save
from m69 import brief as plains
from work_mission import ABILITIES, HISTORY, plan as mission_plan
from work_roles import route
from work_room import World, entry_centers, room_facts

IDENTITY = '固定世界的侧视类银河恶魔城。玩家通过移动、跳跃、反冲和逐步获得的能力探索、战斗、回访。'
# Only reviewed, anonymous atmosphere belongs here. Confirmed local physics
# belong in the hard contract. Never interpolate world or room descriptions.
HABITATS = {
    'P': ('这里是气候温和的草原，长风掠过草木，从近处的草浪一直吹向远处起伏的坡地。'
          '人们在这里生活，与当地生物共享这片开阔地。'
          '仅供把握空间气质，不限定布局或玩法，也不规定风的物理效果。'),
}
LENSES = (
    '自由构思。你决定这间房值得存在的理由和玩家会记住的经历。',
    '从探索出发。玩家如何逐步理解整间房，因发现新的联系而改变原来的判断？',
    '从系统出发。简单规则相遇时，玩家能自己发现什么出乎意料又合乎逻辑的用法？',
    '从动作出发。玩家如何用身体和时机做出有意味的选择，熟练后又会怎样改变走法？',
)
MISSION_LENSES = (
    '自由构思。怎样的经历最能体现房间意图？',
    '从移动和停留出发。沿途哪里值得改变速度、走位或时机，哪里适合一气呵成？',
    '从第一眼的感受出发。离开后会记住什么？',
    '从规则与行动的关系出发。玩家熟悉这里后，能发现怎样的新用法？',
)
SYSTEMS = ('可借用已登记的行为，如感知接近与遮挡、受力和破坏、压力与穿越触发、'
           '追击与引诱、改变通行条件或保留结果。行为可以带来压力、帮助或变化，也可以让玩家安静通过。'
           '按意图取舍，具体联动需验证。也可以提出新规则。')


def numeric(value):
    """Copy only numeric geometry. Never pass metadata through nested fields."""
    if isinstance(value, list):
        return [numeric(n) for n in value]
    require(type(value) in (int, float) and math.isfinite(value), '坐标或物理参数无效')
    return value


def anonymous_facts(facts):
    # Keep geometry and old packet fingerprints independent of newer clarifications.
    return _projection(facts)[0]


def _projection(facts):
    plan, scale = facts['plan'], facts['scale']
    zones, states = {}, {}
    world = World() if facts['room'] in plains.ROOMS else None
    centers = entry_centers(facts, world)

    def zone(key):
        return zones.setdefault(key, f'区{len(zones)+1}')

    def condition(key):
        if key in ABILITIES:
            return key
        return states.setdefault(key, f'条件{len(states)+1}')

    def requirements(row, key='requires'):
        return [condition(v) for v in row.get(key, [])]

    main = zone(plan['default_zone'])
    ports = []
    for i, door in enumerate(plan['doors'], 1):
        side = door.get('side')
        require(side in (None, 'left', 'right', 'bottom', 'top'), '未知接缝方向')
        item = dict(口=i, 分区=zone(door.get('zone', plan['default_zone'])),
                    类型='边界' if door['kind'] == 'physical' else '室内',
                    方向=side, 条件=requirements(door))
        for key in ('opening_world', 'entry_reference_world'):
            if key in door:
                item[key] = numeric(door[key])
        if door['id'] in centers:
            item['入场中心'] = numeric(centers[door['id']])
        for key in ('first_route_requires', 'minimum_abilities'):
            if key in door:
                item[key] = requirements(door, key)
        if door.get('one_way_from'):
            item['单向'] = '出' if door['one_way_from'] == facts['room'] else '入'
        if door.get('unlock_flag'):
            item['解锁'] = condition(door['unlock_flag'])
            if world and door.get('one_way_from'):
                item['初开侧'] = '本侧' if item['单向'] == '出' else '对侧'
                if door['id'] == 'd008':
                    item['初开'] = '主动操作'
                item['解锁后'] = '双向'
        if world and door['id'] in ('d009', 'd010'):
            item['发现'] = '接近或走入时在通行判定前记录。仅影响揭示，双向无实体锁。'
        if door.get('first_open_room'):
            here = door['first_open_room'] == facts['room']
            item['初开侧'] = '本侧' if here else '对侧'
            if here and door.get('first_open_zone'):
                item['初开区'] = zone(door['first_open_zone'])
        ports.append(item)
    links = []
    for link in plan['zone_links']:
        row = dict(从=zone(link['from']), 到=zone(link['to']), 需要=requirements(link))
        if 'reverse_requires' in link:
            row['反向需要'] = requirements(link, 'reverse_requires')
        links.append(row)
    events = [dict(能力=condition(e['event']), 分区=zone(e.get('zone', plan['default_zone'])),
                   条件=requirements(e)) for e in plan['ability_events']]
    motion = {key: numeric(scale['movement'][key]) for key in (
        'ground_speed', 'gravity', 'max_jumps', 'jump_speeds', 'shot_burst_speed',
        'shot_burst_duration', 'max_air_shots')}
    result = dict(边界=numeric(plan['bounds_world']), 主区=main, 接口=ports, 区间通行=links,
                能力事件=events, 能力代号=ABILITIES, 角色=numeric(scale['collision']),
                视野=numeric(scale['view_world']), 基础运动=motion)
    if plan.get('local_events'):
        result['状态变化'] = [dict(结果=condition(e['event']), 分区=zone(e['zone']),
                                  条件=requirements(e), 入场自动=e['automatic_on_entry'] is True,
                                  永久=e['permanent'] is True) for e in plan['local_events']]
    if world:
        result.update({k: numeric(v) for k, v in plains.space(world, facts['room']).items()})
    return result, plains.conditions(facts['room'], states) if world else {}


def validate_visit(hard, start, goal, abilities):
    """Necessary ability checks only. Unknown story flags still require review."""
    entry = hard['接口'][start-1] if start else {'分区': hard['主区']}
    exit_port = hard['接口'][goal-1]
    require(entry.get('单向') != '出' and exit_port.get('单向') != '入', '首访来向与单向条件冲突')
    owned = set(abilities)

    def met(conditions):
        return owned.issuperset(ABILITIES.keys() & set(conditions))

    def permitted(port):
        return all(met(port.get(k, [])) for k in ('条件', 'first_route_requires', 'minimum_abilities'))

    require(permitted(entry), '入场缺少必要能力')
    reached = {entry['分区']}
    while True:
        before = len(reached), len(owned)
        for event in hard['能力事件']:
            if event['分区'] in reached and met(event['条件']):
                owned.add(event['能力'])
        for link in hard['区间通行']:
            if link['从'] in reached and met(link['需要']):
                reached.add(link['到'])
            if link['到'] in reached and '反向需要' in link and met(link['反向需要']):
                reached.add(link['从'])
        if before == (len(reached), len(owned)):
            break
    require(exit_port['分区'] in reached and permitted(exit_port), '首访目标分区或出口所需能力不可达')


def ideation(room, contract):
    mission = mission_plan(contract, room=room)
    facts = room_facts(room)
    ports = [d['id'] for d in facts['plan']['doors']]
    spawn = room == 'P01' and contract['entry'] == 'start'
    require((spawn or contract['entry'] in ports) and contract['goal'] in ports, '首访接口不属于本房')
    require(not spawn or not contract['abilities'], '房内开局尚无额外能力')
    hard, meanings = _projection(facts)
    start = None if spawn else ports.index(contract['entry'])+1
    goal = ports.index(contract['goal'])+1
    validate_visit(hard, start, goal, contract['abilities'])
    guide = route('ideation')
    common = dict(只读入口=guide['read'], 游戏身份=IDENTITY, 进程=contract.get('stage', '未指定'),
                  首访=dict(从口=start or '房内出生', 到口=goal, 已有额外能力=contract['abilities']),
                  此前可能经历=[HISTORY[v] for v in contract.get('history', [])],
                  可用系统=SYSTEMS, 空间与动作=hard,
                  落脚面='默认让可站立、跑动和起跳的承重面水平。非承重轮廓和运动轨迹可倾斜。',
                  说明='坐标向右向下，边界为左、顶、宽、高。基础运动以首访已获能力为限。'
                       '地面反冲只有水平分量，空中可改变方向，落地恢复。匿名条件不能自行取消。',
                  交付='独立探索并推翻弱案。对整房空间和玩法共同负责，自绘一张无字整房 SVG，'
                       '让人能依角色和视野读懂全房尺度、形体、留白与接口。配同名 .md，'
                       '第一段仅交空间关系草图或轮廓说明。独占一行写 --- ，之后讲玩家行为、结果与待证伪假设。'
                       '不署名、不命名、不提创作指令或方向。不做施工数据、灰盒或成品美术。'
                       'SVG 根用 xmlns="http://www.w3.org/2000/svg" 与 viewBox，限数字坐标和 '
                       'g rect circle ellipse line path polygon polyline，fill/stroke 用 #RGB、#RRGGBB 或 none，'
                       '可用 stroke-width、stroke-linecap、stroke-linejoin、stroke-dasharray、opacity。'
                       '不加文字、样式表、标识、注释或外链。')
    if meanings:
        common['条件说明'] = meanings
    habitat = HABITATS.get(facts['plan'].get('region'))
    if habitat:
        common['区域自然'] = habitat
    if '轮廓' in hard:
        common['说明'] += ('轮廓与门段共用房内坐标，按点序闭合。轮廓限定可设计范围，内部碰撞自定。'
                         '入场中心供落脚核对，视野为常规值，战时另核。')
    if '战场预留尺寸' in hard:
        common['说明'] += '战场尺寸与战时镜头参数为规划参考，待实机校准。保留既定首领行为。'
    if 'duties' in mission:
        common['硬职责'] = mission['duties']
        common['说明'] += '硬职责逐项保留，玩法段解释如何兑现和验证。'
        if '轮廓' not in hard:
            common['说明'] += '具体布局、敌人选择和节奏由你设计。'
    lenses = LENSES
    if mission['brief']:
        common['房间意图'] = mission['brief']
    if 'experience' in mission or mission.get('open'):
        # Neither an open brief nor an explicit player experience suggests a mechanism.
        del common['可用系统']
        lenses = (None,) * mission['count']
    elif mission['brief']:
        common['说明'] += '房间意图可质疑。若有更合适的体验，可提出替代意图并说明理由，仍需满足硬条件。'
        if mission['primary']:
            lenses = MISSION_LENSES[:mission['count']]
    return mission, common, lenses


def prepare(root, room, contract):
    _, common, lenses = ideation(room, contract)
    return write_packets(root, room, common, [dict(切入点=lens) if lens else {} for lens in lenses])


def write_packets(root, room, common, supplements):
    for i, extra in enumerate(supplements):
        require(common.keys().isdisjoint(extra), '补充内容不能覆盖共同合同')
        packet = common | extra
        save(root / f'{i}.json', dict(fork_turns='none', message=encode(packet)))
    return dict(room=room, packets=len(supplements))

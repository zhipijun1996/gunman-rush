"""Build anonymous first-pass packets from typed constraints, never from prose."""
import math

from dispatch import encode, require, save
from work_roles import route
from work_room import entry_centers, room_facts

IDENTITY = '固定世界的侧视类银河恶魔城。玩家通过移动、跳跃、反冲和逐步获得的能力探索、战斗、回访。'
LENSES = (
    '自由构思。你决定这间房值得存在的理由和玩家会记住的经历。',
    '从探索出发。玩家如何逐步理解整间房，因发现新的联系而改变原来的判断？',
    '从系统出发。简单规则相遇时，玩家能自己发现什么出乎意料又合乎逻辑的用法？',
    '从动作出发。玩家如何用身体和时机做出有意味的选择，熟练后又会怎样改变走法？',
)
ABILITIES = {'W': '爬墙', 'H': '钩索', 'D': '二段跳', 'Q': '反冲无敌'}
HISTORY = {
    'recoil': '已接触用反冲改变空中方向',
    'timing': '已接触观察节奏后穿越',
    'patrol': '已接触巡逻和冲锋的威胁',
    'optional': '已接触离开主路寻找回报',
    'shortcut': '已接触从另一侧打开近路',
    'return': '已接触获得能力后折返',
}
SYSTEMS = ('可借用已登记的行为，如感知接近与遮挡、受力和破坏、压力与穿越触发、'
           '追击与引诱、改变通行条件或保留结果。自由组合，具体联动需验证。也可以提出新规则。')


def numeric(value):
    """Copy only numeric geometry. Never pass metadata through nested fields."""
    if isinstance(value, list):
        return [numeric(n) for n in value]
    require(type(value) in (int, float) and math.isfinite(value), '坐标或物理参数无效')
    return value


def anonymous_facts(facts):
    plan, scale = facts['plan'], facts['scale']
    zones, states = {}, {}
    centers = entry_centers(facts)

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
    return result


def validate_visit(hard, start, goal, abilities):
    """Necessary ability checks only. Unknown story flags still require review."""
    entry, exit_port = [hard['接口'][i-1] for i in (start, goal)]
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


def prepare(root, room, contract):
    required = {'entry', 'goal', 'abilities'}
    require(isinstance(contract, dict) and required <= contract.keys() <= required | {'history', 'stage'},
            '只接受 entry、goal、abilities 以及可选 history、stage。禁用自由简报和自定义方向')
    facts = room_facts(room)
    ports = [d['id'] for d in facts['plan']['doors']]
    require(contract['entry'] in ports and contract['goal'] in ports, '首访接口不属于本房')
    for field, valid in [('abilities', ABILITIES), ('history', HISTORY)]:
        values = contract.get(field, [])
        require(isinstance(values, list) and all(v in valid for v in values)
                and len(values) == len(set(values)), f'{field} 必须是无重复的已知代号列表')
    stage = contract.get('stage', '未指定')
    require(stage in ('早期', '中期', '后期', '未指定'), '未知进程')
    hard = anonymous_facts(facts)
    start, goal = [ports.index(contract[key])+1 for key in ('entry', 'goal')]
    validate_visit(hard, start, goal, contract['abilities'])
    guide = route('ideation')
    common = dict(只读入口=guide['read'], 游戏身份=IDENTITY, 进程=stage,
                  首访=dict(从口=start, 到口=goal, 已有额外能力=contract['abilities']),
                  此前可能经历=[HISTORY[v] for v in contract.get('history', [])],
                  可用系统=SYSTEMS, 空间与动作=hard,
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
    for i, lens in enumerate(LENSES):
        packet = dict(common, 切入点=lens)
        save(root / f'{i}.json', dict(fork_turns='none', message=encode(packet)))
    return dict(room=room, packets=len(LENSES))

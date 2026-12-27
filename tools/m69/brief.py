"""Only reviewed anonymous duties, optional intent and local constraints reach first-pass authors."""
import hashlib
import json
from pathlib import Path


ROOMS = {f'P{i:02d}' for i in range(1, 23)}
CARDS = Path(__file__).parent / 'data' / 'rooms.json'
# Review the short clauses themselves before replacing this seal. Audit notes,
# proposed art, names and neighboring rooms never participate in the projection.
REVIEWED = {
    'P01': 'd0a7b6a5d96729b9733db4fe135e0cea',
    'P02': 'ac48ed7820e7305eb6c94c1157f65eaf',
    'P03': 'ab98d216e1c5e674ddbcfc7513b30652',
    'P04': '1ef2c3584522d08e10a78e3bc843c32e',
    'P05': 'daeaae1b4e6f4c88e98e15a72c8e3ccc',
    'P06': 'd9cb903d888bbd7c003d56e79d3d2e63',
    'P07': 'afed7af78538862e8e4016e0da5b8a24',
    'P08': '390e4c47a192e9a85924ca4f3647b0d8',
    'P09': '4f63833a5bb2c8aba2faa82c59c3c922',
    'P10': '97e26a35516f74e5c7b0b7fbd70f5a61',
    'P11': 'daeaae1b4e6f4c88e98e15a72c8e3ccc',
    'P12': '5b1fb6a36153f2facb2f9c658622b200',
    'P13': 'daeaae1b4e6f4c88e98e15a72c8e3ccc',
    'P14': 'daeaae1b4e6f4c88e98e15a72c8e3ccc',
    'P15': 'daeaae1b4e6f4c88e98e15a72c8e3ccc',
    'P16': '5b7d2a04fd149c73a0c19ef88ecca490',
    'P17': 'b4727ba860711f254b8747c6d16a2bf0',
    'P18': '80f2447d862d38726e204435fe93311f',
    'P19': 'daeaae1b4e6f4c88e98e15a72c8e3ccc',
    'P20': 'd901cf9f14161db2806b300c41390e72',
    'P21': 'd9397252a72e308ff038bb5759e23f6c',
    'P22': '5307fb64fe3eab950e73000a15d412c3',
}


def clauses(rows):
    selected = {row['id']: [row['kind'], row['hard'], row['soft']] for row in rows}
    if len(rows) != len(ROOMS) or selected.keys() != ROOMS:
        raise ValueError('匿名投放表缺房或重号')
    return selected


def fingerprint(row):
    data = json.dumps(row, ensure_ascii=False, sort_keys=True, separators=(',', ':'))
    return hashlib.sha256(data.encode()).hexdigest()[:32]


def card(room):
    selected = clauses(json.loads(CARDS.read_text(encoding='utf-8')))
    if fingerprint(selected[room]) != REVIEWED[room]:
        raise ValueError('首轮文字已变，须逐项核实匿名性、硬职责与留白')
    kind, hard, soft = selected[room]
    if kind == '开放' and soft:
        raise ValueError('开放房不能预填体验')
    duties = {f'职责{i}': text for i, text in enumerate(hard, 1)}
    if room == 'P09':
        # Current border commission. Preserve destinations, leave the route and reveal open.
        duties.update(东行='右口即将进入齿轮工城。让玩家从整房的环境变化中对前方产生期待。',
                      回镇='左上口回小镇，值得主动探索。由本侧主动开闩后双向通行。')
        soft = '让整片空间都值得走或看，玩家可以自己决定继续向东还是先回镇休息。'
    if room == 'P22':
        # The two shutters of the former arena are not two exterior doors.
        duties.update(封场='战中临时封闭房内战场，不能穿过或绕开。',
                      解除封锁='胜后解除战场封锁，实测可安全回到唯一的外口。')
    return duties, soft, kind == '开放'


def conditions(room, states):
    """Reviewed lock-45 meanings, keyed by the same anonymous ordinals as the ports."""
    external = '需先完成对侧进度。从该口进入时已满足，无需在本房另设解锁。'
    victory = '本房战斗结束并主动确认胜利。'
    discovery = '发现通路的记录，不是实体锁。'
    known = {
        'encounter_P07_clear': victory if room == 'P07' else external,
        'encounter_P21_clear': victory if room == 'P21' else external,
        'town_east_wicket_open': '已从初开侧主动开通，此后双向通行。',
        'forest_slope_return_open': '已从对侧开通，此后双向通行。',
        'discover_p02_low_slope': discovery,
        'discover_p04_old_road_niche': discovery,
        'intro_active_skill': '主动领到新招式。' if room == 'P18' else external,
        'town_arrival': '主动交谈取得出发线索。' if room == 'P08' else '已取得出发线索。',
        'heart_inspected': '已带回调查凭据。' if room == 'P08' else '已取得调查凭据。',
        'read_sign_p08': '主动阅读指路信息后留存记录，可再次阅读。不解锁通路、地图或设施。',
    }
    return {label: known[key] for key, label in states.items() if key in known}


def space(world, room):
    """Numeric additions to anonymous_facts. Keep historical room_facts hashes intact."""
    if world.lock['content_version'] != 'world-room-model-45':
        raise ValueError('锁包版本已变，须重新核实匿名投放')
    authoring = world.rooms[room]['authoring']
    construction = authoring['construction']
    result = {'轮廓': construction['outline_world']}
    if room in ('P21', 'P22'):
        encounter, = [e for e in world.data['encounters'] if e['room'] == room]
        result['战场预留尺寸'] = encounter['arena_contract']['planning_body_world']
    if room == 'P21':
        plan = authoring['single_screen_arena_plan_43']
        origin = construction['local_origin_map']
        scale = construction['scale']
        result['战场左上'] = [round((p - origin[i]) * scale[axis], 6)
                          for i, (axis, p) in enumerate(zip('xy', plan['arena_bounds_map']))]
        result['战时视野'] = plan['camera_view_world']
        result['战时显示尺寸'] = plan['camera_display_size_world']
    return result

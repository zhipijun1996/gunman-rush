"""Public obligations derived from the locked encounter and its bound room.

Only emit fixed vocabulary and anonymous port numbers. Placement, enemy
identities, wave recipes, framing dimensions and authored prose stay private.
"""
from dispatch import require
from work_room import World


def encounter_duties(encounter, site, camera, ports):
    duties = {}
    arena = site.get('arena') or {}
    waves = site.get('waves')
    sealed = (arena.get('entry_gate') and arena.get('exit_gate')
              and arena['entry_gate'] != arena['exit_gate'])
    if sealed:
        duties['封场'] = '进入战斗后封闭同一战场的来路与去路，战中不能穿过或绕开。'
    if waves is not None:
        require(isinstance(waves, list) and waves and all(isinstance(w, list) and w for w in waves),
                '遭遇波次不完整')
        if len(waves) > 1:
            duties['波次'] = '同一战场连续多波，清完一波再起下一波，波间保持封闭。' if sealed else '同场连续多波。'
        if any(len(w) > 1 for w in waves):
            duties['同波压力'] = '同一波多只敌人同时在场、共同施压，分段各打一只不能满足。'
    if encounter['kind'] in ('main_boss', 'optional_boss'):
        duties['首领'] = '由玩家选择是否发起首领挑战。' if encounter['kind'] == 'optional_boss' else '须完成首领战。'
    if any(zone.get('encounter') == encounter['id']
           and zone.get('profile', camera.get('profile')) == 'fixed_arena'
           for zone in camera.get('zones', [])):
        end = '解封' if sealed else '结束'
        duties['战时镜头'] = f'战时固定镜头，同屏看全可战范围、玩家、敌人、预警和落脚点，核对开战与{end}时的切换。'
    if sealed:
        duties['解除封锁'] = '核实全场清完才解除物理封锁，单独实测来路与去路。'
    duties['确认胜利'] = ('清完后需主动确认胜利并写入持久状态，物理解封不算确认。'
                       if waves is not None and sealed else '须由实际战斗胜利写入持久状态，入场不能代替胜利。')
    if ports:
        duties['出口放行'] = '、'.join(f'口{i}' for i in ports) + '须在胜利写入后才放行，分别验证写入前受阻和写入后实际通过。'
    if sealed:
        duties['失败与复访'] = '失败后可从头重试，已胜复访不重开战斗、不重复结算。'
    return duties


def room_duties(room):
    world = World()
    require(room in world.rooms, '未知房号')
    encounters = [row for row in world.data['encounters'] if row['room'] == room]
    if not encounters:
        return {}
    # Without authored sites the locked contract can still prove victory gates,
    # but gives no evidence of sealing, wave structure or camera behaviour.
    document = world.document(room) or {}
    doors = {door['id']: door for door in world.data['doors']}
    openings = world.rooms[room]['authoring']['construction']['doors']
    result = {}
    for number, encounter in enumerate(encounters, 1):
        site = document.get('sites', {}).get(encounter['id'], {})
        ports = [i for i, door in enumerate(openings, 1)
                 if encounter['completion_flag'] in doors[door['id']].get('requires', [])]
        duties = encounter_duties(encounter, site, document.get('camera', {}), ports)
        prefix = f'第{number}场·' if len(encounters) > 1 else ''
        result.update({prefix + key: value for key, value in duties.items()})
    return result

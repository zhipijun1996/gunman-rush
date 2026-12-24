"""Separate creative plans from lab implementation. Neither step selects or approves a room."""
import argparse
import json
import random
import secrets
from dispatch import hashes, local, require, single_writer, load
from work_isolate import digest, serialize, read
from work_study import packet
from work_lenses import screened_text
from work_synthesis import screen_room_text
from work_screen import write_new

SEATS = ('a', 'b', 'c')
CATEGORIES = ('巡逻与感知、近身与远射、受击中断与诱导', '触发、承重、传信、局部通路变化',
              '时序危险、地面特性、环境力与弹道影响', '可移动支撑、可推动物件与爆炸连锁')
FLOW = """# 独立整房构思
只看本包。作品由你主创，另有工程师负责落地。
从不同来向走一遍，按玩家身量想象当下看见什么、想试什么，局势怎样让人改变行动。
想想直走最省事的办法。亮点以外的空间会失去什么？留白也可以有价值。
交一个无署名的整房方案，用自己习惯的空间草图或轮廓加位置说明，写清关键动作和结果。
给工程师保留调整尺寸的余地。若新增规则，单独写一句客观的触发与结果。
"""
CRAFT_V1 = """# 空间与玩法
由你决定构思方法。保持给定边界、接缝、首访能力与落脚面条件。
按真实视野组织探索、挑战和呼吸。哪些去处看得见却一时去不了，哪里有冒险的理由？
让危险有可见的来向，让玩家能作出反应。根据作品需要取舍，避免把问题变成清单。
"""
CRAFT_V2 = """# 空间与玩法
灵感从哪里来由你决定。保留给定边界、接缝、首访能力与落脚面条件。
细化平台前先粗画整房的人物移动路线骨架，文字箭头或简图都行。顺着来路想，玩家看到什么才想动，怎样抵达下一处，绕开或失手后又能从哪里接回去？
让空间和行动一起变化。按需要选用行为，危险给人看清和反应的机会。留白可以让人辨向、回望或喘息。骨架随构思改，不限走法，不另交。
"""
CRAFT = """# 空间与玩法
灵感从哪里来由你决定。保留给定边界、接缝、首访能力与落脚面条件。
细化平台前先粗画整房的人物移动路线骨架，同时推敲场景结构。远看整房，哪些形体和空隙让人认出这个地方？走近看，平台和可能的危险怎样顺着或改变这些形体，合成一幅画面？
顺着来路想，玩家看到什么才想动，怎样抵达下一处，绕开或失手后又能从哪里接回去？遇到危险时能否看清并反应？试着变一下轮廓，看走法怎样变，再用走法反过来改构图。
造型、数量和走法自定，留白也可以有价值。文字箭头或简图都行，草稿随时可改，不另交。
"""
GUIDES = {1: CRAFT_V1, 2: CRAFT_V2, 3: CRAFT}
CRAFT_VERSION = 3
FIRST_VISITS = {'P01': ('start', 'd001'), 'P02': ('d001', 'd002'), 'P03': ('d002', 'd003')}


def discovery(common, facts):
    """Only this commission separates the persistent map record from local visibility."""
    require(not any(word in facts for word in ('永久揭示', '永久显露', '永久可见', '永久显示')),
            '不要把地图记忆写成现场永久揭示，发现规则由接口提供')
    space = common['空间与动作']
    ports = [p for p in space['接口'] if '发现' in p]
    require(len(ports) == 1 and len(ports[0]['条件']) == 1, '复核本房的发现接口')
    key = ports[0]['条件'][0]
    require(any(event['结果'] == key and event['永久'] for event in space['状态变化']),
            '复核发现记录的持续范围')
    common['条件说明'][key] = '地图永久记住此口。现场只短暂可见，离开后恢复遮蔽。'
    ports[0]['发现'] = '接近或走入时在通行判定前记录，双向无实体锁。'


def opening(base, room, *, legacy=False):
    """Project the first visit with both obligations intact. The open solo study stays separate."""
    from work_ideation import ideation
    from work_lenses import motion_facts, GAMEPLAY
    paths = [base + '/' + f for f in ('contract.json', 'public.json', 'climate.txt')]
    contract = load(local(paths[0]))
    private, common, _ = ideation(room, contract)
    require((contract['entry'], contract['goal']) == FIRST_VISITS[room]
            and not contract.get('history') and not contract['abilities']
            and len(private.get('duties', {})) == len(common.get('硬职责', {})) == (1 if room == 'P03' else 2),
            '保持首访能力、接缝和完整的首访职责')
    for key in ('只读入口', '可用系统', '交付', '房间意图'):
        common.pop(key, None)
    facts = screened_text(load(local(paths[1]))['共同事实'], 300)
    climate = screened_text(local(paths[2]).read_text().strip(), 120)
    screen_room_text(room, facts, climate)
    common.update(motion_facts(), 游戏能力=GAMEPLAY, 区域自然=climate, 共同事实=facts)
    if room == 'P01':
        common['目标'] = '让第一次玩的人在真实镜头里自己发现操作和结果。重视起手到离场的完整空间构图。'
    elif room == 'P03':
        space = common['空间与动作']
        require(space['区间通行'] == [{'从': '区1', '到': '区2', '需要': ['W'], '反向需要': []}]
                and len(space['接口']) == 3, '复核主区与回访区的方向条件')
        space['区间通行'][0]['需要'] = ['爬墙']
    elif room == 'P02' and not legacy:
        discovery(common, facts)
    return common, hashes(paths)


def projections(base, room, seed, *, legacy=False, craft_version=CRAFT_VERSION):
    # Both single and multi-author receipts bind the exact anonymous craft text.
    require(type(craft_version) is int and craft_version in GUIDES, '未知构思指引版本')
    craft = GUIDES[craft_version]
    if room in FIRST_VISITS:
        common, sources = opening(base, room, legacy=legacy)
    else:
        files, sources = packet(base, room)
        common = json.loads(files['brief.json'])
        for key in ('交付', '目标', '成熟事实', '只读入口'):
            del common[key]
        for key in ('flow.md', 'SKILL.md'):
            sources.pop(next(s for s, v in sources.items() if v == digest(files[key])))
    common['空间与动作'].pop('能力代号', None)
    common.setdefault('目标', '构思一整房，打磨实际视野下的探索、空间利用和连续挑战。')
    common['玩家补充'] = '基础枪在空中命中并造成伤害可续一枪，仍受冷却与容量限制。'
    focus = read(local(base + '/focus.txt'))
    if room in ('P02', 'P03') and not legacy:
        require(focus.strip(), '本房有指定体验，请区域总监核对后给出一句匿名体验')
    if focus.strip():
        common['体验'] = screened_text(focus.decode().strip(), 80)
        screen_room_text(room, common['体验'])
    # Internal notes and user identity never enter the anonymous packets.
    expectation = base + '/expectation.json'
    refs = []
    if local(expectation).exists():
        from work_market import BOOK, CATALOG, room_refs
        req = json.loads(read(local(expectation)))
        refs = room_refs(room, req, load(local(BOOK)), load(local(CATALOG)))
        require(bool(focus.strip()) == (req['mode'] == 'experience'),
                '有期待时给一句匿名体验，明确自由时留空')
        for ref in refs:
            screen_room_text(room, screened_text(ref['设想'], 220))
        sources.update(hashes([expectation, BOOK, CATALOG]))
    request = base + '/regional.json'
    if local(request).exists():
        from m10.region import current, handoff
        spec = json.loads(read(local(request)))
        require(isinstance(spec, list) and all(isinstance(k, str) for k in spec), '只填选取的区域规则键')
        laws = handoff(*current(), room, spec)
        common['区域规则'] = [screened_text(law, 150) for law in laws]
        screen_room_text(room, *laws)
        sources.update(hashes([request, 'tools/m10/score.json', 'tools/m10/decision.json']))
    sources.update(hashes([base + '/intent.md']))
    sources[base + '/focus.txt'] = digest(focus)
    rng = random.Random(seed)
    for seat in SEATS:
        groups = list(CATEGORIES)
        rng.shuffle(groups)
        item = dict(common, 可用行为范围=groups, 权限=('主动探索原创体验，可以提出新交互，也可用现有规则创造。'
                         if seat == 'c' else '使用已有生物、机关和角色能力，自由组合。'))
        if refs and seat == 'c':
            item['可选创意'] = refs
            item['参考范围'] = '可用、可改、可放下。创意须另行验证。'
        yield seat, {'brief.json':serialize(item), 'flow.md':FLOW.encode(), 'craft.md':craft.encode()}, sources


def run(base, room, action):
    require(base.startswith('build/'), '需要独立工作目录')
    lock = local(base + '/issue.json')
    with single_writer(lock):
        desk = lock.parent / 'packets'
        legacy = False
        craft_version = CRAFT_VERSION
        if action == 'prepare':
            require(not desk.exists() and not lock.exists(), '不可复用派工目录')
            seed = secrets.token_hex(12)
        else:
            issued = load(lock)
            seed = issued['seed']
            craft_version = issued.get('craft_version', 1)
            legacy = room == 'P02' and 'discovery' not in issued
        data = dict(room=room, fork_turns='none', seed=seed, packets={})
        if room == 'P02' and not legacy:
            data['discovery'] = 2
        if craft_version != 1:
            data['craft_version'] = craft_version
        for name, files, sources in projections(base, room, seed, legacy=legacy, craft_version=craft_version):
            folder = desk / name
            if action == 'prepare':
                folder.mkdir(mode=0o700, parents=True)
                for key, raw in files.items():
                    (folder / key).write_bytes(raw)
            require(not folder.is_symlink() and set(f.name for f in folder.iterdir()) == set(files)
                    and all(read(folder / k) == v for k, v in files.items()), '派工件改变')
            data['packets'][name] = {k: digest(v) for k, v in files.items()}
            data['sources'] = sources
        require({f.name for f in desk.iterdir()} == set(SEATS), '出现额外投递')
        if action == 'prepare':
            write_new(lock, data)
        require(load(lock) == data, '派工来源已变')
        if action in ('freeze','handoff'):
            drafts = {}
            for k in SEATS:
                raw = read(lock.parent / 'drafts' / (k + '.md'))
                require(raw.strip(), '三份整房构思未齐')
                drafts[k] = digest(raw)
            batch = dict(issue=digest(read(lock)), drafts=drafts)
            sealed = lock.parent / 'drafts.seal.json'
            if action == 'freeze':
                write_new(sealed, batch)
            require(read(sealed) == serialize(batch), '重开一批，不得覆盖已封存原稿')
            return batch
        return data


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('base')
    cli.add_argument('room')
    cli.add_argument('action', choices=['prepare','verify','freeze','handoff'])
    args = cli.parse_args()
    run(args.base, args.room, args.action)
    print('OK', args.action)

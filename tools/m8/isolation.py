"""Probe author, initial and revealed director delivery. Only synthetic drafts under temporary build/."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from dispatch import ROOT, encode, load, require, save
from m69 import brief
from work_duty import room_duties
from work_isolate import ENTRIES, serialize
from work_mission import ABILITIES
from work_roles import route
from work_room import World, scale_facts


def cli(tool, *args):
    cmd = [sys.executable, f'tools/work_{tool}.py', *map(str, args)]
    return json.loads(subprocess.check_output(cmd, cwd=ROOT))


def scan(text, private=()):
    text = text.replace('http://www.w3.org/2000/svg', '')
    require(not re.search(r'(?i)(?<![a-z])[a-z]\d\d(?![a-z\d])|d\d{3}|风铃|风车|平原|晨潮|鸣铃|风暴|牧风|调律|旧路|'
                          r'https?:|file:|[a-z0-9_-]+\.(?:md|txt|json|png|py)\b|'
                          r'\.\./|docs/|tools/|build/|\.agents/|\]\(|M8\.|PRIVATE', text)
            and not any(token and token in text for token in private), '发现额外指针、私有字段或身份信息')


def delivery(role, msg, private):
    guide = route(role)
    require(msg['只读入口'] == guide['read'], '角色入口不符')
    files = {'brief.json': serialize(msg | {'只读入口': ENTRIES})}
    for key, path in zip(ENTRIES, guide['read'], strict=True):
        files[key] = (ROOT / path).read_bytes()
        require(hashlib.sha256(files[key]).hexdigest() == guide['sha256'][path], '角色入口已变')
    for key, raw in files.items():
        content = raw.decode()
        if key == 'brief.json':
            content = encode({k: v for k, v in msg.items() if k != '只读入口'})
        scan(content, private)
    return files


def reader(base, visit, message):
    queue, group = base / 'queue', base / 'group'
    cli('room_queue', queue, 'init', 'P08', '--kind', 'place', '--count', 4,
        '--brief', message['硬职责']['职责1'])
    shapes = {'圆形': '<circle cx="5" cy="5" r="4"/>',
              '方形': '<rect x="1" y="1" width="8" height="8"/>',
              '菱形': '<polygon points="1,5 5,1 9,5 5,9"/>',
              '三角形': '<polygon points="1,9 5,1 9,9"/>'}
    drafts = []
    for i, (mark, shape) in enumerate(shapes.items()):
        path = base / f'PRIVATE{i}.md'
        (ROOT / path).write_text(f'居中的{mark}。\n---\n{mark}为静态占位图，未提供玩法数据。', encoding='utf-8')
        (ROOT / path.with_suffix('.svg')).write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10">'
            f'{shape}</svg>', encoding='utf-8')
        drafts.append(path)
    cli('spatial', group, 'freeze', 'P08', *drafts, '--counter', '--contract', visit)
    require(cli('room_queue', queue, 'bind', group)['stage'] == 'outline', '未进入初读')
    packet = cli('spatial', group, 'focus', 'director')
    require(packet.keys() == {'只读入口', '问题', '候选', '空间与动作', '首访'}, '初读范围不符')
    start = {k: message['首访'][k] for k in ('从口', '已有额外能力')}
    require(packet['首访'] == start and packet['空间与动作'] == message['空间与动作'], '初读应保留起点、能力与匿名空间')
    outline = ROOT / group / 'outline'
    pairs = {f'{i:02}': dict(outline=(outline / f'{i:02}.md').read_text(),
                            svg=(outline / f'{i:02}.svg').read_text()) for i in range(1, 5)}
    require(packet['候选'] == pairs, '初读附件越界或缺失')
    return packet


def reveal(base, message, initial):
    cli('selection', base / 'group', 'observe', 'PRIVATE初读记录')
    packet = cli('spatial', base / 'group', 'focus', 'director')
    contract = {'空间与动作', '硬职责', '首访', '进程', '条件说明', '房间意图'} & message.keys()
    require(packet.keys() == contract | {'只读入口', '问题', '候选'}, '揭示范围不符')
    for key in contract:
        require(packet[key] == message[key], f'揭示丢失或改变合同 {key}')
    folder = ROOT / base / 'group/details'
    expected = {code: dict(row, details=(folder / f'{code}.md').read_text())
                for code, row in initial['候选'].items()}
    require(packet['候选'] == expected, '揭示与封存附件不一致')
    return packet


def export(folder, files):
    folder.mkdir(parents=True, mode=0o700)
    for name, raw in files.items():
        (folder / name).write_bytes(raw)
    return {name: hashlib.sha256(raw).hexdigest() for name, raw in files.items()}


def check_jobs(folder, visit, room, world, private):
    paths = sorted((ROOT / folder).iterdir())
    require([p.name for p in paths] == [f'{i}.json' for i in range(4)], '首轮附件越界')
    scale = scale_facts()
    source = world.rooms[room]['authoring']['construction']
    ports = [d['id'] for d in source['doors']]
    duties, soft, _ = brief.card(room)
    duties = room_duties(room) | duties
    messages = []
    for path in paths:
        job = load(path)
        require(set(job) == {'fork_turns', 'message'} and job['fork_turns'] == 'none', '首稿夹带上下文')
        msg = json.loads(job['message'])
        require(encode(msg) == job['message'], '原包格式异常或含重复字段')
        delivery('ideation', msg, private)
        facts = msg['空间与动作']
        conditions = set(re.findall(r'条件\d+', encode(facts)))
        require(conditions == set(msg.get('条件说明', {})), f'{room} 条件有缺失或多余')
        require(facts['能力代号'] == ABILITIES and facts['基础运动'] == scale['movement']
                and facts['角色'] == scale['collision'] and facts['视野'] == scale['view_world']
                and facts['轮廓'] == source['outline_world']
                and facts['边界'] == source['bounds_world']
                and [p['opening_world'] for p in facts['接口']] == [d['opening_world'] for d in source['doors']],
                f'{room} 空间或动作丢失')
        require(msg['首访'] == dict(从口='房内出生' if room == 'P01' else ports.index(visit['entry'])+1,
                                   到口=ports.index(visit['goal'])+1, 已有额外能力=visit['abilities'])
                and duties == msg.get('硬职责', {}) and msg.get('房间意图', '') == soft,
                f'{room} 首访或职责变化')
        messages.append(msg)
    return messages


def isolate(base, name, expected):
    folder = base / name
    source = base / ('lenses/2.json' if name == 'author' else 'group')
    flags = [] if name == 'author' else ['--director']
    for action in ('prepare', 'verify'):
        receipt = cli('isolate', action, source, folder, *flags)
        require(load(ROOT / receipt['manifest'])['fork_turns'] == 'none', '交接要求新会话')
    files = {p.name: p.read_bytes() for p in (ROOT / folder).iterdir()}
    require(files == expected, '单人投递与原包不一致')
    return files


def author(base, visit, world, private):
    jobs = base / 'lenses'
    cli('lenses', jobs, 'P05', visit, '--two-plus-two')
    msgs = check_jobs(jobs, load(ROOT / visit), 'P05', world, private)
    require([m.get('可选问题', '').startswith('大胆设想') for m in msgs] == [False, False, True, True]
            and all(m['可变跳'] and set(m['游戏能力']) == {'玩家', '生物', '环境', '探索'} for m in msgs),
            '两常规两探索或能力说明缺失')
    return isolate(base, 'author', delivery('ideation', msgs[2], private))


def replay(base, packet, *, drafts=False):
    """Vary private inputs in memory. Reuse the actual shuffled codes for an exact comparison."""
    from unittest.mock import patch
    import work_selection
    import work_lenses
    import work_spatial

    init, original_open = World.__init__, Path.open

    def guard(path, *args, **kwargs):
        # These paths should be unnecessary even if the previous review was approved.
        name = path.resolve().relative_to(ROOT).as_posix() if path.resolve().is_relative_to(ROOT) else ''
        require(not name.startswith(('tools/m8/', 'docs/project/worklines/', 'docs/project/knowledge/')),
                '匿名入口不应加载区域草案、过往工作线或知识库')
        return original_open(path, *args, **kwargs)

    def marked(world):
        init(world)
        for row in world.rooms.values():
            row.update(name='PRIVATE名称', details=['PRIVATE原稿'], role='PRIVATE旧定位',
                       experience={'old': 'PRIVATE经历'})
            row['authoring'].update(play_intent='PRIVATE旧动机', spatial_relationship='PRIVATE旧解法')

    cards = [dict(row, audit='PRIVATE审计', freedom='PRIVATE背景') for row in load(brief.CARDS)]
    altered = ROOT / base / 'marked.json'
    save(altered, cards)
    with (patch.object(World, '__init__', marked), patch.object(brief, 'CARDS', altered),
          patch.object(Path, 'open', guard)):
        if drafts:
            for room, source, prepare, options in (
                    ('P05', 'lenses', work_lenses.prepare, dict(two_plus_two=True)),
                    ('P08', 'P08', work_selection.prepare, {})):
                out = ROOT / base / ('again-' + source)
                prepare(out, room, load(ROOT / base / f'{room}.json'), **options)
                for path in (ROOT / base / source).iterdir():
                    require((out / path.name).read_bytes() == path.read_bytes(), '私有字段影响首稿')
        args = work_spatial.parser().parse_args([str(base / 'group'), 'focus', 'director'])
        require(work_spatial.run(args) == packet, '私有字段影响总监投递')


def probe(visits, destination=None):
    require({'P05', 'P08'} <= visits.keys() <= brief.ROOMS, '缺两例对照或含异区合同')
    world = World()
    private = {world.rooms[r]['name'] for r in brief.ROOMS}
    private.update(v for row in load(brief.CARDS) for v in (row['audit'], row['freedom']))
    (ROOT / 'build').mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=ROOT / 'build') as temp:
        base = Path(temp).relative_to(ROOT)
        for room, visit in visits.items():
            contract = base / f'{room}.json'
            save(ROOT / contract, visit)
            cli('selection', base / room, 'prepare', room, contract)
            messages = check_jobs(base / room, visit, room, world, private)
            if room == 'P05':
                single = author(base, contract, world, private)
            if room == 'P08':
                first = messages[0]
                packet = reader(base, contract, first)
                withheld = {'静态占位图', '到口', *first['硬职责'].values(), *first['条件说明'].values()}
                initial = isolate(base, 'reader', delivery('director', packet, private | withheld))
        replay(base, packet, drafts=True)
        after = reveal(base, first, packet)
        revealed = isolate(base, 'revealed', delivery('director', after, private))
        replay(base, after)
        result = dict(rooms=len(visits), standard_jobs=4*len(visits), two_plus_two=4,
                      initial_pairs=len(packet['候选']), private_mutation='unchanged')
        if destination:
            destination.mkdir(mode=0o700)
            result['author'] = export(destination / 'author', single)
            result['reader'] = export(destination / 'reader', initial)
            result['revealed'] = export(destination / 'revealed', revealed)
        return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--export', type=Path, help='New private directory, give each fresh session only its own subfolder')
    args = parser.parse_args()
    print(encode(probe(dict(P05=dict(entry='d004', goal='d005', abilities=[]),
                            P08=dict(entry='d007', goal='d016', abilities=[])), args.export)))

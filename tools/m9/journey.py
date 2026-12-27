"""M9 regional review and targeted production handoff. Outputs for scheduling, never first-draft prompts."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
from zipfile import ZipFile
import shutil
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT))
from tools.m69.source import load
from tools.m8.region import read, require

ARCHIVES = ROOT / 'docs/project/worklines/plains_m8'
REVIEWED = 'b7c6f77ba4098ae3f63fa6993e0a06afbeb4a36c687950576b9e8b9e51c40a4d'
M12_REVIEWED = 'c546406e79a5728f855f72f2b9abc9fec8e98eac4e425553d9cc7dba14ec3277'
M12_WEST = '78e4ea95527307b4106f29987fb1b9eea7f4091e79f2a8e946dd6e9d1abdddd4'
STATE = ('P01 04、P02 西下 d009 修订、P03、P05 01、P19 02 灰盒通过。'
         'M12.8 已通过。M12.13 七房统一入口、两处接缝与五房《晨潮》美术待用户审核。外区接口另验。'
         'P04 v4 和 v3 局修已退回，双孔桥动态灰盒已通过。P12 灰盒与《晨潮》美术已通过用户审核，P08 小镇美术已通过，P16、P20、P17 灰盒与正式美术已通过。按“先完成剩余灰盒再统一做美术”的顺序，P11 v2 蚱蜢巢穴灰盒已通过，西口接 P10。P10 动态灰盒已通过。P21、P18 第二版灰盒通过。P09 动态灰盒通过。P14、P13、P15 连续灰盒通过。P22 沿用原生牧风者。统一试玩接入 22/22。已完成全区正式美术，新做 10 间、精修 5 间、保留 7 间，待用户审核。不替换默认战役。')
HANDOFF = 'docs/project/worklines/plains_dawn/scope.md'
TRIAL = {
    'P01': '《晨潮》待审，d001 通 P02。d223 未接森林。',
    'P02': '《晨潮》待审，d001 通 P01、d002 通 P03、d330 通 P19、d009 通 P16。',
    'P03': '《晨潮》待审，d002 通 P02，d003 通 P04，东侧 d017 通 P13。',
    'P04': '双孔桥、四个固定轴刺轮，正式美术待审。d003 通 P03，d004 通 P05。d010 通 P17。',
    'P05': '《晨潮》待审，d004 通 P04，d005 通 P06。',
    'P10': '灰盒已通过，正式美术待审。d012 通 P11，d014 通 P06，d595 通 P22，双向需钩索。',
    'P11': '蚱蜢巢穴灰盒已通过，正式美术待审。d013 通 P12，d012 通 P10。',
    'P12': '《晨潮》已通过，d246 通 Z01 前厅接收点，d013 通 P11，d016 通 P08。',
    'P19': '《晨潮》待审，d330 通 P02。d331 通 P20。',
    'P06': '复用原版，F6 原地切景。d006 通 P07，d005 通 P05，d014 通 P10。',
    'P07': '复用原版，F6 原地切景。d006 通 P06，d007 通 P08。',
    'P13': '正式美术待审。d018 通 P14，d017 通 P03，向下 d019 通 P15。',
    'P14': '正式美术待审。左侧 d018 通 P13，右侧 d221 要求爬墙，G05 待接。',
    'P15': '正式美术待审。上方 d019 通 P13，下方 d225 至 M01 边界，地穴侧待接。',
    'P16': '奖励房，d009 通 P02。生命碎片与 40 金币可分别领取。',
    'P20': '奖励房，d331 通 P19。失步齿轮，可空手折返。',
    'P17': '奖励房，d010 通 P04。无忧余音与 7 金币分取。',
    'P08': '小镇正式美术已通过，F6 原位切换。d007 通 P07，d016 通 P12，d008 从 P09 开栓后双向，d400 通 P21。',
    'P09': '正式美术待审。从 P18 d011 进入，左上 d008 主动开栓后通 P08，右侧 d220 到 G01 边界。',
    'P22': '正式美术待审。牧风者，可选战。d595 通 P10，双向需钩索。战后主动领取逐风鞋簧。',
    'P21': '正式美术待审。首领战，d400 通 P08，d401 通 P18。',
    'P18': '正式美术待审。领取共鸣脉冲并自由试招，d401 通 P21，d011 领招后通 P09。',
}


def approvals():
    decisions = read(HERE / 'decisions.json')
    for room, item in decisions.items():
        path = ARCHIVES / item['archive']
        require(path.resolve().parent == ARCHIVES and path.name.startswith(room.lower() + '-'),
                '审批来源房间不匹配')
        require(sha256(path.read_bytes()).hexdigest() == item['sha256'], '原审版本已变，请复核 ' + room)
        require(item['case'] in item['quote'] and '通过' in item['quote'], '缺少原审批证据')
    return decisions


def decorate(world, accepted):
    retained = {item['id']: item for item in read(ROOT / 'tools/m8/data/ledger.json')}
    for row in world['rooms']:
        room = row['id']
        row['binding'] = row['status']
        if room in accepted:
            state = '灰盒通过'
            note = '方案 ' + accepted[room]['case'] + ' 已获认可，保留设计，复核正式接缝与资源。'
        elif room in retained:
            info = retained[room]
            require(sha256((ROOT / info['source']).read_bytes()).hexdigest() == info['sha256'],
                    '既有证据已变，请复核 ' + room)
            state = '灰盒复核' if room == 'P11' else '保留复核'
            note = info['stage'] + '。' + info['pending']
        else:
            state, note = '待设计', '按本轮规划重新核对，尚未开始本轮制作。'
        row.update(status=state, detail=note)
    for door in world['doors']:
        door['note'] = {
            'd007': '清完两波并主动确认，回程免战。',
            'd014': '从 P06 主路上攀需壁攀，从 P10 下返免。门口无额外锁。',
            'd017': '从 P03 主路去东侧需壁攀，从 P13 下返免。门口无额外锁。',
            'd246': '可进塔底。调查主轴是另一个动作。',
            'd330': '支路通向隐藏奖励房，入口没有锁。',
            'd331': '无锁，可原路折返。',
            'd400': '既要在镇里交谈，也要在塔底调查主轴。',
            'd401': '战胜巡航机后主动确认。',
            'd595': 'P10 内上攀和通往 P22 的门都要钩索。'
        }.get(door['id'], door['gate'] or '接缝无额外条件。')


def validate(world, plan):
    ids = {r['id'] for r in world['rooms']}
    order = []
    def strings(row, *keys):
        for k in keys:
            require(isinstance(row[k], str) and row[k].strip(), '缺少 ' + k)
    strings(plan, 'lead')
    for stage in plan['stages']:
        strings(stage, 'title', 'why', 'check')
        require(stage['rooms'], '空阶段')
        for r in stage['rooms']:
            strings(r, 'id', 'focus')
            require(isinstance(r['duty'], str), '职责可以留空')
            order.append(r['id'])
    require(set(order) == ids and len(order) == len(ids), '全区每间房只排一次，回访放在旅程里')
    for p in plan['principles']:
        strings(p, 'title', 'text')
    edges = {frozenset((e['a'], e['b'])): e for e in world['doors']}
    require(len(edges) == len(world['doors']), '存在平行接缝，需按门编号消歧')
    seen = set()
    for r in plan['routes']:
        strings(r, 'title', 'when', 'play', 'watch')
        path = r['path']
        require(isinstance(path, list) and len(path) >= 2, '路线缺少起终点')
        for a, b in zip(path, path[1:]):
            pair = frozenset((a, b))
            require(pair in edges, f'无相邻接缝 {a} → {b}')
            seen.add((a, b))
    lost = [f"{e['id']} {a}→{b}" for e in world['doors']
            for a, b in ((e['a'], e['b']), (e['b'], e['a'])) if (a, b) not in seen]
    require(not lost, '本次规划漏接缝 ' + ' '.join(lost))
    return order


def atlas():
    world = load()
    decisions = approvals()
    decorate(world, decisions)
    plan = read(HERE / 'plan.json')
    validate(world, plan)
    return dict(world=world, plan=plan)


def reviewed_opening():
    """Track the later decision without changing the already approved regional atlas."""
    item = read(HERE / 'opening.json')
    archive = ROOT / 'docs/project/worklines/plains_m9/p01-m92r.zip'
    require(sha256(archive.read_bytes()).hexdigest() == item['sha256'], 'P01 送审包已变')
    with ZipFile(archive) as evidence:
        comparison = json.loads(evidence.read('decision/comparison.json'))
    require(item['quote'] == '通过审核。进入p02灰盒'
            and item['case'] == comparison['comparison']['revision'] == '04',
            'P01 决定与前一轮送审版本不匹配')
    return item['case']


def status(data):
    raw = json.dumps(data, ensure_ascii=False, sort_keys=True).encode()
    key = sha256(raw).hexdigest()
    require(key == REVIEWED, '规划依据与用户审核版不同，须核对变动后再接续')
    archive = ROOT / 'docs/project/worklines/plains_m12/opening.zip'
    require(sha256(archive.read_bytes()).hexdigest() == M12_REVIEWED, 'P03 灰盒获批的 M12.0 原版送审包已变')
    patch = archive.with_name('p02-west.zip')
    require(sha256(patch.read_bytes()).hexdigest() == M12_WEST, 'P02 灰盒获批的西下增量已变')
    return dict(version='M17', region_approved='M9.1', current='风铃平原全区美术', next_review='《晨潮》全区画面与实机镜头', state=STATE,
                opening=reviewed_opening(), handoff=HANDOFF,
                construction=False, stage='art_review', scope='P01–P22 统一试玩', sha256=key,
                rooms=len(data['world']['rooms']), routes=len(data['plan']['routes']),
                stages=len(data['plan']['stages']))


def room_packet(data, rid):
    world, plan = data['world'], data['plan']
    rooms = {r['id']:r for r in world['rooms']}
    require(rid in rooms, '不在风铃平原')
    stage, card = next((s, r) for s in plan['stages'] for r in s['rooms'] if r['id'] == rid)
    edges = []
    for d in world['doors']:
        if rid in (d['a'], d['b']):
            other = d['a'] if rid == d['b'] else d['b']
            edges.append([other, d['note']])
    journeys = []
    for r in plan['routes']:
        for i, cur in enumerate(r['path']):
            if cur == rid:
                journeys.append('→'.join(r['path'][max(0, i-1):i+2]))
    current = status(data)
    state, detail = rooms[rid]['status'], rooms[rid]['detail']
    if rid == 'P01':
        state, detail = '灰盒通过', '方案 ' + current['opening'] + ' 已获认可。d223 从 F08 首开。'
    elif rid == 'P02':
        state, detail = '灰盒通过', '先跳再左射调整横向落点，迎击红鸟要留退路。右下 d330 无锁，区分主动跟随漏粮下探和失足回桥。西下 d009 仅减弱画面提示，近身揭开，退回重新遮蔽，地图记住。'
    elif rid == 'P03':
        state, detail = '灰盒通过', 'M12.0 仅通过灰盒。下段可等扑过，上段可左偏落点或右跳避让，失手落稳再试。基础动作往返两个左口，门下不可误出。无壁攀防高处绕入东区，壁攀后回访取齿轮，从东落回主路不需壁攀。'
    elif rid in ('P16', 'P20', 'P17'):
        state, detail = '灰盒与美术已通过', TRIAL[rid]
    elif rid == 'P08':
        state, detail = '灰盒与美术已通过', '连战后第一次进镇。关注小镇氛围、空间、街坊和剧情，兼顾重访。'
    elif rid == 'P10':
        state, detail = '灰盒通过', '整房二创与灰盒通过。无钩索可换板取容量或走下路，钩索回访经五扣登顶，持钩索进 P22。'
    elif rid in ('P21', 'P18'):
        state, detail = '灰盒通过', TRIAL[rid]
    elif rid == 'P09':
        state, detail = '灰盒通过', TRIAL[rid]
    elif rid in ('P14', 'P13', 'P15'):
        state, detail = '灰盒通过', TRIAL[rid]
    elif rid == 'P22':
        state, detail = '原生挑战接入', TRIAL[rid]
    elif rid == 'P11':
        state, detail = '灰盒通过', '从塔底出发，下沉蚱蜢巢穴，高低平台和地刺配合。可选下探取一枚 5 金币，基础能力双向通行。'
    elif rid == 'P12':
        state, detail = '灰盒与美术已通过', '初访到达塔底，主动进门。回访沿塔外壁登高，爬墙与反冲配合，二段跳抵达收藏。'
    elif rid == 'P04':
        state, detail = '灰盒通过', '教学后从右向左横向穿越，地刺限制落脚点。下方有隐藏入口，基础动作可取收藏，取物与发现隐口互不依赖。'
    return dict(version=current['sha256'][:12], scope='调度与区域总监内部，禁作首稿输入',
                state=current['state'], room=rid, status=state, detail=detail,
                trial=TRIAL.get(rid, '未列入本轮试玩。'),
                stage=stage['title'], **{k:card[k] for k in ('duty','focus')},
                seams=edges, examples=list(dict.fromkeys(journeys)))


def build(data, dest):
    dest.mkdir(parents=True, exist_ok=True)
    for file in ['index.html', 'style.css', 'app.js']:
        shutil.copyfile(HERE / file, dest / file)
    raw = json.dumps(data, ensure_ascii=False, separators=(',', ':'))
    (dest / 'data.js').write_text('window.ATLAS=' + raw + ';\n', encoding='utf-8')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cmds = cli.add_subparsers(dest='cmd', required=True)
    cmds.add_parser('status')
    cmds.add_parser('room').add_argument('id')
    cmds.add_parser('build').add_argument('dest', type=Path)
    args = cli.parse_args()
    try:
        data = atlas()
        if args.cmd == 'build':
            build(data, args.dest)
        print(json.dumps(room_packet(data, args.id) if args.cmd == 'room' else status(data),
                         ensure_ascii=False, indent=2))
    except (KeyError, ValueError, OSError, TypeError) as err:
        cli.error(str(err))

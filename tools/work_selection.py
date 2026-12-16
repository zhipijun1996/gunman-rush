"""Four independent whole-room proposals. Only the coordinator handles the key."""
import argparse
import math
import secrets

from dispatch import context, instructions, digest, encode, load, local, require, save, single_writer, string
from work_room import entry_centers, room_facts

TEXT = ('title', 'idea', 'visit', 'revisit', 'risk')
GEOMETRY = dict(ground=4, ledges=3, lifts=5, route=2, **{'return': 2}, shots=2)
NUMBERS = ['01', '02', '03', '04']


def prepare(root, room, brief, prompts):
    require(isinstance(prompts, list) and len(prompts) == 4 and len(set(prompts)) == 4,
            '四个独立切入点，第一案保留完全自由')
    require('自由' in string(prompts[0], '自由案'), '第一案留给自由构思')
    facts = room_facts(room)
    guide = instructions(context('ideation', 'ideation', facts['plan']['region']))
    common = dict(guide, 简报=string(brief.strip(), '简报'), 房间事实=facts)
    common['入场角色中心坐标'] = entry_centers(facts)
    common['交付'] = ('仅返回一份匿名 JSON，无作者、方向或自评。地形坐标 y 向下。'
                    'ground [[左,顶,宽,高]]，ledges 单向踏面 [[左,顶,宽]]，'
                    'lifts [[左,顶,宽,终点左,终点顶]]。不使用的数组留空。'
                    'route 首访脚底轨迹、return 回访路径、shots 三个机位中心均为 [[x,y]]。'
                    'title 标题、idea 体验、visit 首访与失败恢复、revisit 回访变化、risk 待验证问题均为字符串。'
                    '调度将统一出图。只读两个指定入口，不查原作、历史、其他任务或兄弟文件。')
    for i, prompt in enumerate(prompts):
        packet = dict(common, 切入点=string(prompt, '切入点'))
        save(root / f'{i}.json', dict(fork_turns='none', message=encode(packet)))
    return dict(room=room, packets=4)


def proposal(row):
    require(isinstance(row, dict) and set(row) == set(TEXT) | GEOMETRY.keys(), '候选字段不符')
    for key in TEXT:
        string(row[key], key)
    for key, width in GEOMETRY.items():
        require(isinstance(row[key], list), key)
        for item in row[key]:
            require(isinstance(item, list) and len(item) == width and
                    all(type(v) in (int, float) and math.isfinite(v) for v in item), key)
            if width > 2:
                require(item[2] > 0 and (width != 4 or item[3] > 0), key)
    require(row['ground'] and len(row['shots']) == 3 and len(row['route']) >= 2, '缺整房地形、机位或主路线')
    return row


def sheet(row, facts, annotated=False, shot=None):
    """No paths, candidate metadata, free text or author styling in the SVG."""
    plan = facts['plan']
    x, y, w, h = plan['bounds_world']
    if shot is not None:
        w, h = facts['scale']['view_world']
        x, y = shot[0] - w/2, shot[1] - h/2
    svg = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x} {y} {w} {h}" width="{w}" height="{h}">',
           f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#132438"/>']

    def rect(a, b, c, d, ink):
        svg.append(f'<rect x="{a}" y="{b}" width="{c}" height="{d}" fill="{ink}"/>')

    def path(points, ink, dash='none'):
        coords = ' '.join(f'{i},{j}' for i, j in points)
        svg.append(f'<polyline points="{coords}" fill="none" stroke="{ink}" stroke-width="8" '
                   f'stroke-dasharray="{dash}" stroke-linejoin="round"/>')

    for a, b, c, d in row['ground']:
        rect(a, b, c, d, '#879da9')
        rect(a, b, c, min(8, d), '#e0e7dd')
    for a, b, c in row['ledges']:
        rect(a, b, c, 14, '#d3e3db')
    for a, b, c, end_x, end_y in row['lifts']:
        path([(a+c/2, b), (end_x+c/2, end_y)], '#ffc778', '14 14')
        rect(a, b, c, 19, '#ffc778')
    for door in plan['doors']:
        if door.get('opening_world'):
            path(door['opening_world'], '#57dfbf')
    if annotated:
        path(row['route'], '#ffe092')
        path(row['return'], '#8bdcff', '22 14')
        for a, b in row['shots']:
            p, q = facts['scale']['view_world']
            svg.append(f'<rect x="{a-p/2}" y="{b-q/2}" width="{p}" height="{q}" '
                       'stroke="#f3efea" stroke-width="4" stroke-dasharray="9 10" fill="none"/>')
    a, b = row['route'][0]
    p, q = facts['scale']['collision']
    rect(a-p/2, b-q, p, q, '#ff826d')
    return '\n'.join(svg + ['</svg>'])


def freeze(root, room, candidates):
    require(len(candidates) == 4, '需要四案')
    facts = room_facts(room)
    items = [proposal(load(p)) for p in candidates]
    require(len({digest([sorted(c[k]) for k in ('ground', 'ledges', 'lifts')]) for c in items}) == 4,
            '存在完全相同的空间，独立补稿后再封存')
    secrets.SystemRandom().shuffle(items)
    state = {'room': room, 'facts': digest(facts), 'round': 'outline', 'codes': {}}
    for code, item in zip(NUMBERS, items):
        state['codes'][code] = digest(item)
        save(root / 'private' / (code + '.json'), item)
        visible = root / 'outline'
        visible.mkdir(exist_ok=True)
        (visible / (code + '.svg')).write_text(sheet(item, facts))
    return state


def verify(root, state):
    facts = room_facts(state['room'])
    require(digest(facts) == state['facts'], '房间事实已变，重新选稿')
    rows = {}
    require(set(state['codes']) == set(NUMBERS), '匿名编号不完整')
    for code, fingerprint in state['codes'].items():
        item = load(root / 'private' / (code + '.json'))
        require(digest(item) == fingerprint and
                (root / 'outline' / (code + '.svg')).read_text() == sheet(item, facts),
                '候选或无字图已变')
        rows[code] = item
    return facts, rows


def expose(root, facts, rows):
    for code, item in rows.items():
        name = root / 'details' / code
        save(name.with_suffix('.json'), {k: item[k] for k in TEXT})
        name.with_suffix('.svg').write_text(sheet(item, facts, True))
        for n, focus in enumerate(item['shots']):
            (name.parent / f'{code}-{n}.svg').write_text(sheet(item, facts, shot=focus))
    return details_hash(root)


def details_hash(root):
    return digest({p.name: p.read_text() for p in sorted((root / 'details').iterdir())})


def selected(manifest, room=None):
    state = load(manifest)
    require(room is None or room == state['room'], '选稿房号不一致')
    require(state.get('round') == 'selected' and set(state.get('codes', {})) == set(NUMBERS)
            and state.get('choice') in NUMBERS and state.get('observation')
            and state.get('reason'), '需总监先选定一案')
    winner = manifest.parent / 'selected.json'
    require(not winner.is_symlink(),
            '入选稿路径不能重定向')
    require(digest(load(winner)) == state['codes'][state['choice']], '入选稿已变')
    require(digest(room_facts(state['room'])) == state['facts'], '角色尺度或房间合同已变')
    return winner, digest([state['room'], state['choice'], state['codes'][state['choice']], state['reason']])


def run(a):
    manifest = local(a.folder + '/group.json')
    root = manifest.parent
    require(a.folder.startswith('build/'), '草稿工作区须放在 build/')
    with single_writer(manifest):
        if a.action in ('prepare', 'freeze'):
            require(not any(root.iterdir()), '每轮选择使用独立空目录')
        if a.action == 'prepare':
            return prepare(root, a.room, local(a.brief).read_text(), load(local(a.directions)))
        if a.action == 'freeze':
            state = freeze(root, a.room, [local(p) for p in a.candidates])
        else:
            state = load(manifest)
            facts, rows = verify(root, state)
            if a.action == 'observe':
                require(state['round'] == 'outline', '观察已经封存')
                state.update(observation=string(a.observation, '审图记录'), round='revealed')
                state['details'] = expose(root, facts, rows)
            else:
                require(state['round'] == 'revealed' and details_hash(root) == state['details'],
                        '须先封存初读，且揭示材料不得改变')
                reason = string(a.reason, '选择依据与灰盒验证问题')
                state.update(round=a.action, reason=reason)
                if a.action != 'reject':
                    state['choice'] = a.code
                if a.action == 'select':
                    state['round'] = 'selected'
                    save(root / 'selected.json', rows[a.code])
                    state['archived'] = sorted(set(rows) - {a.code})
        save(manifest, state)
    return {k: state[k] for k in ('room', 'round', 'choice', 'archived') if k in state}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder')
    sub = parser.add_subparsers(dest='action', required=True)
    prep = sub.add_parser('prepare')
    for name in ('room', 'brief', 'directions'):
        prep.add_argument(name)
    freeze_cmd = sub.add_parser('freeze')
    freeze_cmd.add_argument('room')
    freeze_cmd.add_argument('candidates', nargs=4)
    sub.add_parser('observe').add_argument('observation')
    for command in ('select', 'revise', 'reject'):
        op = sub.add_parser(command)
        if command != 'reject':
            op.add_argument('code', choices=NUMBERS)
        op.add_argument('reason')
    try:
        print(encode(run(parser.parse_args())))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        parser.error(str(exc))

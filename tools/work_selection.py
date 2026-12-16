"""Blind review of independent whole-room proposals. Only the coordinator handles the key."""
import argparse
import json
import math
import re
import secrets

from dispatch import digest, encode, load, local, require, save, single_writer, string
from work_ideation import prepare
from work_room import room_facts

TEXT = ('title', 'idea', 'visit', 'revisit', 'risk')
GEOMETRY = dict(ground=4, ledges=3, lifts=5, route=2, **{'return': 2}, shots=2)
NUMBERS = [f'{i:02}' for i in range(1, 13)]


def concept(path):
    require(path.suffix == '.md', '匿名构思请用 .md 纯文本')
    source = path.read_text(encoding='utf-8-sig')
    sections = re.split(r'(?m)^[ \t]*---[ \t]*$', source)
    require(len(sections) == 2, '用独占一行的 --- 分隔空间关系草图与玩法取舍')
    # Keep the indentation of diagrams, with or without plain Markdown fences.
    sections[0] = re.sub(r'(?m)^[ \t]*```(?:text|plain|plaintext)?[ \t]*$', '', sections[0])
    row = {key: string(part.strip('\n'), key) for key, part in zip(('outline', 'details'), sections)}
    for part in row.values():
        require(not re.search(r'(?im)^[ \t]*(?:#{1,6}[ \t]+\w|(?:作者|署名|标题|题目|方案名|切入点|'
                              r'author|title)\s*[:：])', part), '请去掉标题和署名，保持匿名')
        require(not re.search(r'(?m)^\s*```|\x00|\]\([^)]*\)|\{\s*"[^"]+"\s*:', part), '只收纯文本')
        try:
            value = json.loads(part)
        except ValueError:
            pass
        else:
            require(not isinstance(value, (dict, list)), '构思稿不收 JSON')
        require(not re.search(r'(?i)(?:\d\s*[,，]\s*[+-]?\d|[xy]\s*[:：=]\s*[+-]?\d|'
                              r'\d\s*(?:px\b|像素))', part), '请用相对空间关系，不写施工坐标')
    return row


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
    items = [proposal(load(p)) for p in candidates]
    require(len({digest([sorted(c[k]) for k in ('ground', 'ledges', 'lifts')]) for c in items}) == 4,
            '存在完全相同的空间，独立补稿后再封存')
    return archive(root, room, items, 'geometry')


def freeze_concepts(root, room, candidates):
    require(len(candidates) in (4, 12), '需要 4 或 12 份匿名构思稿')
    items = [concept(p) for p in candidates]
    require(len({item['outline'].strip() for item in items}) == len(items),
            '存在完全相同的空间草图，独立补稿后再封存')
    return archive(root, room, items, 'concept')


def outline(item, facts, kind):
    return ('.md', item['outline']) if kind == 'concept' else ('.svg', sheet(item, facts))


def archive(root, room, items, kind):
    facts = room_facts(room)
    secrets.SystemRandom().shuffle(items)
    state = {'room': room, 'facts': digest(facts), 'round': 'outline', 'codes': {}}
    if kind == 'concept':
        state['format'] = kind
    visible = root / 'outline'
    visible.mkdir(parents=True)
    for code, item in zip(NUMBERS, items):
        state['codes'][code] = digest(item)
        save(root / 'private' / (code + '.json'), item)
        suffix, content = outline(item, facts, kind)
        (visible / (code + suffix)).write_text(content, encoding='utf-8')
    return state


def read_state(manifest):
    state = load(manifest)
    if state.get('format') == 'concept':
        seal = state.pop('seal', None)
        require(seal == digest(state), '封存记录已变')
    codes = state['codes']
    count = len(codes)
    require(count in ((4, 12) if state.get('format') == 'concept' else (4,))
            and set(codes) == set(NUMBERS[:count]), '匿名编号不完整')
    return state


def verify(root, state):
    facts = room_facts(state['room'])
    require(digest(facts) == state['facts'], '房间事实已变，重新选稿')
    rows = {}
    for code, fingerprint in state['codes'].items():
        item = load(root / 'private' / (code + '.json'))
        require(digest(item) == fingerprint, '候选已变')
        suffix, content = outline(item, facts, state.get('format'))
        require((root / 'outline' / (code + suffix)).read_text(encoding='utf-8') == content, '初读材料已变')
        rows[code] = item
    return facts, rows


def expose(root, facts, rows, kind):
    (root / 'details').mkdir()
    for code, item in rows.items():
        name = root / 'details' / code
        if kind == 'concept':
            name.with_suffix('.md').write_text(item['details'], encoding='utf-8')
            continue
        save(name.with_suffix('.json'), {k: item[k] for k in TEXT})
        name.with_suffix('.svg').write_text(sheet(item, facts, True))
        for n, focus in enumerate(item['shots']):
            (name.parent / f'{code}-{n}.svg').write_text(sheet(item, facts, shot=focus))
    return details_hash(root)


def details_hash(root):
    return digest({p.name: p.read_text() for p in sorted((root / 'details').iterdir())})


def selected(manifest, room=None):
    state = read_state(manifest)
    require(room is None or room == state['room'], '选稿房号不一致')
    require(state.get('round') == 'selected' and state.get('choice') in state['codes']
            and state.get('observation')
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
        if a.action in ('prepare', 'freeze', 'freeze_concepts'):
            require(not any(root.iterdir()), '每轮选择使用独立空目录')
        if a.action == 'prepare':
            return prepare(root, a.room, load(local(a.contract)))
        if a.action in ('freeze', 'freeze_concepts'):
            collect = freeze_concepts if a.action == 'freeze_concepts' else freeze
            state = collect(root, a.room, [local(p) for p in a.candidates])
        else:
            state = read_state(manifest)
            facts, rows = verify(root, state)
            if a.action == 'observe':
                require(state['round'] == 'outline', '观察已经封存')
                state.update(observation=string(a.observation, '审图记录'), round='revealed')
                state['details'] = expose(root, facts, rows, state.get('format'))
            else:
                require(state['round'] == 'revealed' and details_hash(root) == state['details'],
                        '须先封存初读，且揭示材料不得改变')
                reason = string(a.reason, '选择依据与灰盒验证问题')
                state.update(round=a.action, reason=reason)
                if a.action != 'reject':
                    require(a.code in rows, '本轮没有该编号')
                    state['choice'] = a.code
                if a.action == 'select':
                    state['round'] = 'selected'
                    save(root / 'selected.json', rows[a.code])
                    state['archived'] = sorted(set(rows) - {a.code})
        if state.get('format') == 'concept':
            state['seal'] = digest(state)
        save(manifest, state)
    return {k: state[k] for k in ('room', 'round', 'choice', 'archived') if k in state}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder')
    sub = parser.add_subparsers(dest='action', required=True)
    prep = sub.add_parser('prepare')
    prep.add_argument('room')
    prep.add_argument('contract')
    for command in ('freeze_concepts', 'freeze'):
        freeze_cmd = sub.add_parser(command)
        freeze_cmd.add_argument('room')
        freeze_cmd.add_argument('candidates', nargs='+' if command == 'freeze_concepts' else 4)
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

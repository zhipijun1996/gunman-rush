"""Blind review of independent whole-room proposals. Only the coordinator handles the key."""
import argparse
import json
import math
import secrets

from dispatch import digest, encode, load, local, require, save, single_writer, string
from m69 import brief as plains
from work_duty import room_duties
from work_ideation import anonymous_facts, prepare
from work_room import room_facts
from work_synthesis import concept, distill, rework, screen_room_text, versions

TEXT = ('title', 'idea', 'visit', 'revisit', 'risk')
GEOMETRY = dict(ground=4, ledges=3, lifts=5, route=2, **{'return': 2}, shots=2)
NUMBERS = [f'{i:02}' for i in range(1, 13)]
CONCEPT_COUNTS = (1, 2, 4, 12)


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
    require(len(candidates) in CONCEPT_COUNTS, '需要 1、2、4 或 12 份匿名构思稿')
    items = [concept(p) for p in candidates]
    screen_room_text(room, *(text for item in items for text in item.values()))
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
    require(isinstance(state, dict), '封存记录无效')
    if state.get('format') == 'concept' or 'seal' in state:
        require(state.get('format') == 'concept', '封存类型已变')
        seal = state.pop('seal', None)
        require(seal == digest(state), '封存记录已变')
    codes = state['codes']
    counts = CONCEPT_COUNTS if state.get('format') == 'concept' else (4,)
    if state.get('format') == 'concept' and 'spatial' in state:
        counts += (6,)  # Recombined sealed cohorts only. Not a staffing mode.
    require(isinstance(codes, dict) and len(codes) in counts
            and set(codes) == set(NUMBERS[:len(codes)]), '匿名编号不完整')
    return state


def verify(root, state):
    facts = room_facts(state['room'])
    require(digest(facts) == state['facts'], '房间事实已变，重新选稿')
    if 'duties' in state or 'anonymous_space' in state:
        duties = room_duties(state['room'])
        if 'anonymous_space' in state:
            signature = digest([anonymous_facts(facts), plains.REVIEWED[state['room']]])
            require(state['anonymous_space'] == signature, '匿名空间事实或意图已变，重新起稿')
            clauses, _, _ = plains.card(state['room'])
            duties.update(clauses)
        require(state.get('duties', {}) == duties, '房间硬职责已变，重新起稿')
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


def reviewed(root, state, rows):
    require(details_hash(root) == state['details'], '揭示材料已变')
    if state['round'] in ('distilled', 'reworked') or 'version' in state:
        require('plan' in state, '缺少构思提炼记录')
    if 'plan' in state:
        require(state.get('format') == 'concept', '只有构思稿可进行二次创作')
        return versions(root, state, rows)
    return {}


def select_single(root, state, rows, reason):
    """Only work_spatial may accept a solo drawing after checking its packet."""
    require(state.get('format') == 'concept' and state['round'] == 'revealed' and state.get('observation')
            and set(state['codes']) == set(rows) == {'01'}, '仅可在单稿初读揭示后直接选定')
    reviewed(root, state, rows)
    state.update(round='selected', choice='01', archived=[], reason=string(reason, '选择依据与灰盒验证问题'))
    save(root / 'selected.json', rows['01'])


def selected(manifest, room=None):
    state = read_state(manifest)
    require(room is None or room == state['room'], '选稿房号不一致')
    require(state.get('round') == 'selected' and state.get('choice') in state['codes']
            and state.get('observation') and state.get('reason'), '需总监先选定一案')
    root = manifest.parent
    winner = root / 'selected.json'
    require(not winner.is_symlink(), '入选稿路径不能重定向')
    if 'plan' in state or 'version' in state:
        _, rows = verify(root, state)
        drafts = reviewed(root, state, rows)
        require(state['choice'] == state['plan']['base'] and state.get('version') in drafts,
                '对照版本不符')
        require(load(winner) == drafts[state['version']], '入选稿已变')
        return winner, digest(state)
    if state.get('format') == 'concept' and len(state['codes']) == 1:
        _, rows = verify(root, state)
        reviewed(root, state, rows)
        require(load(winner) == rows['01'], '入选稿已变')
        return winner, digest(state)
    # Preserve signatures for historical decisions and geometry proposals.
    fingerprint = state['codes'][state['choice']]
    require(digest(load(winner)) == fingerprint, '入选稿已变')
    require(digest(room_facts(state['room'])) == state['facts'], '角色尺度或房间合同已变')
    return winner, digest([state['room'], state['choice'], fingerprint, state['reason']])


def advance(root, state, rows, a):
    stage = state['round']
    require(stage in ('revealed', 'distilled', 'reworked'), '须先封存初读，已结束的轮次不可修改')
    drafts = reviewed(root, state, rows)
    is_concept = state.get('format') == 'concept'
    if len(rows) == 6:
        from work_spatial import check
        panel = load(root / 'spatial.json')
        require('independent' in panel and 'advice' in panel, '先封存独立判断与顾问意见')
        check(root, panel)
        require(a.action != 'rework', '六案二创须由空间流程封存同版图文')
    if a.action == 'distill':
        require(is_concept and stage == 'revealed', '须先揭示构思稿，且只可提炼一次')
        return distill(root, state, rows, load(local(a.plan)))
    if a.action == 'rework':
        require(stage == 'distilled', '须先逐案提炼，且只可提交一次二次构思')
        return rework(root, state, rows, local(a.draft))
    if a.action == 'decide':
        require(stage == 'reworked' and a.version in drafts, '须先完成二次创作，再对照原稿与改稿')
        state['version'] = a.version
        code = state['plan']['base']
    else:
        require(a.action in ('revise', 'reject') or (a.action == 'select' and not is_concept),
                '构思稿需经 distill、rework、decide，不能直接选定')
        code = None if a.action == 'reject' else a.code
    state.update(round=a.action, reason=string(a.reason, '选择依据与灰盒验证问题'))
    if a.action != 'reject':
        require(code in rows, '本轮没有该编号')
        state['choice'] = code
    if a.action in ('select', 'decide'):
        state.update(round='selected', archived=sorted(set(rows) - {code}))
        save(root / 'selected.json', drafts[a.version] if is_concept else rows[code])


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
                if 'spatial' in state:
                    from work_spatial import check, panel_notes
                    check(root, load(root / 'spatial.json'))
                    if len(rows) == 6:
                        panel_notes(json.loads(a.observation), rows)
                state.update(observation=string(a.observation, '审图记录'), round='revealed')
                state['details'] = expose(root, facts, rows, state.get('format'))
            else:
                advance(root, state, rows, a)
        if state.get('format') == 'concept':
            state['seal'] = digest(state)
        save(manifest, state)
    return {k: state[k] for k in ('room', 'round', 'choice', 'version', 'archived') if k in state}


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
    sub.add_parser('distill').add_argument('plan')
    sub.add_parser('rework').add_argument('draft')
    decide = sub.add_parser('decide')
    decide.add_argument('version', choices=('original', 'revision'))
    decide.add_argument('reason', help='围绕同一体验的原稿与改稿取舍及待测点')
    for command in ('select', 'revise', 'reject'):
        op = sub.add_parser(command)
        if command != 'reject':
            op.add_argument('code', choices=NUMBERS)
        op.add_argument('reason')
    try:
        print(encode(run(parser.parse_args())))
    except (ValueError, OSError, KeyError, TypeError) as exc:
        parser.error(str(exc))

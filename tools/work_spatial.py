"""Bind anonymous room drawings, independent advice and creative reviews to one selection."""
import argparse
from pathlib import Path
import re
from xml.etree import ElementTree as ET

from dispatch import ROOT, digest, encode, hashes, load, local, require, save, single_writer, string
from m69 import brief as plains
from work_ideation import anonymous_facts, ideation
import work_selection as selection
import work_production_review as production
from work_mission import program as staffing, for_role, plains_intent
from work_roles import route
from work_synthesis import concept, markdown, rework, screen_room_text

NS = 'http://www.w3.org/2000/svg'
NUMBER = r'[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)'
PAINT = r'none|#[0-9a-fA-F]{3}(?:[0-9a-fA-F]{3})?'
ATTRS = dict.fromkeys('x y width height x1 x2 y1 y2 cx cy r rx ry opacity'.split(), NUMBER)
ATTRS.update({'fill': PAINT, 'stroke': PAINT, 'stroke-width': NUMBER, 'stroke-linecap': 'round|square|butt',
              'stroke-linejoin': 'round|miter|bevel', 'stroke-dasharray': r'none|[0-9., ]+',
              'points': r'[0-9., +\-]+', 'd': r'[MmZzLlHhVvCcSsQqTtAa0-9., +\-]+',
              'viewBox': ' '.join([NUMBER] * 4)})
SHAPES = {'rect', 'circle', 'ellipse', 'line', 'polyline', 'polygon', 'path'}
ROLES = {'art_review', 'gameplay_review', 'director'}


def drawing(path):
    """Re-serialize a small graphics-only subset, never forward the author's XML."""
    source = path.read_text(encoding='utf-8-sig')
    require(len(source) <= 500000 and '<!' not in source and '<?' not in source, '只收静态无字 SVG')
    doc = ET.fromstring(source)
    require(doc.tag == f'{{{NS}}}svg', '需要标准 SVG 命名空间')
    seen = False
    for node in doc.iter():
        tag = node.tag.removeprefix(f'{{{NS}}}')
        require(tag in ({'svg'} if node is doc else SHAPES | {'g'}) and
                not (node.text or '').strip() and not (node.tail or '').strip(), '不支持的图元或文字')
        seen |= tag in SHAPES
        node.tag = tag
        node.text = node.tail = None
        node.attrib = dict(sorted(node.attrib.items()))
        for key, value in node.attrib.items():
            require(key in ATTRS and re.fullmatch(ATTRS[key], value), f'非法 SVG 属性 {key}')
    require(seen and all(float(i) > 0 for i in doc.get('viewBox', '0 0 0 0').split()[2:]), '缺图元或有效 viewBox')
    doc.set('xmlns', NS)
    return ET.tostring(doc, encoding='unicode')


def freeze(root, a):
    require(not any(root.iterdir()), '每轮选择使用独立空目录')
    if a.contract:
        program, packet, _ = ideation(a.room, load(local(a.contract)))
        context = {k: packet[k] for k in ('首访', '进程', '此前可能经历', '条件说明') if k in packet}
    else:
        # Historic callers could freeze four drawings without visit facts.
        program, context = staffing({}, room=a.room), {}
    if 'duties' in program:
        context['硬职责'] = program['duties']
    if program['brief']:
        context['房间意图'] = program['brief']
    require(len(a.candidates) == program['count'], f"本次需 {program['count']} 份独立图文")
    paths = [local(p) for p in a.candidates]
    images = {digest(concept(p)): drawing(local(str(Path(name).with_suffix('.svg'))))
              for p, name in zip(paths, a.candidates)}
    require(len(set(images.values())) == len(images) == len(paths), '需要独立构思和不同图稿')
    group = selection.freeze_concepts(root, a.room, paths)
    return seal_drawings(root, group, images, program, context, a.counter)


def seal_drawings(root, group, images, program, context, counter):
    room = group['room']
    for code, key in group['codes'].items():
        (root / 'outline' / f'{code}.svg').write_text(images[key], encoding='utf-8')
    if 'duties' in program:
        group['duties'] = program['duties']
    if room in plains.ROOMS:
        space = anonymous_facts(selection.room_facts(room))
        group['anonymous_space'] = digest([space, plains.REVIEWED[room]])
    if program['brief'] and ('duties' in program or room in plains.ROOMS):
        group['intent'] = program['brief']
    group['spatial'] = digest([program, context, counter])
    state = dict(batch=digest(group), files={}, layouts=[], builds=[], context=context,
                 program=program, counter=counter)
    group['seal'] = digest(group)
    save(root / 'group.json', group)
    return state


def packet_digest(root, name):
    folder = root / name
    require(folder.is_dir() and not folder.is_symlink(), '匿名材料目录缺失或重定向')
    files = {}
    for p in folder.iterdir():
        require(p.is_file() and not p.is_symlink(), '匿名材料含意外目录或链接')
        files[p.name] = p.read_text(encoding='utf-8')
    return digest(files)


def expose(root, facts, rows, context):
    for name in ('composition', 'challenge'):
        folder = root / name
        folder.mkdir()
        data = anonymous_facts(facts)
        for key in ('房间意图', '硬职责'):
            if key in context:
                data[key] = context[key]
        if name == 'challenge':
            data.update(context)
        save(folder / 'facts.json', data)
        for code, row in rows.items():
            text = row['outline'] if name == 'composition' else markdown(row)
            (folder / f'{code}.md').write_text(text, encoding='utf-8')
            svg = (root / 'outline' / f'{code}.svg').read_text(encoding='utf-8')
            (folder / f'{code}.svg').write_text(svg, encoding='utf-8')


def check(root, state):
    require(state.pop('seal') == digest(state), '空间记录已变')
    require(hashes(state['files']) == state['files'], '意见、布局或灰盒证据已变')
    if 'region' in state:
        root = local(state['region']['selection']).parent
    for name, fingerprint in state['packets'].items():
        require(packet_digest(root, name) == fingerprint, '匿名材料已变')
    group = selection.read_state(root / 'group.json')
    facts, rows = selection.verify(root, group)
    original = {k: group[k] for k in ('room', 'facts', 'codes', 'format')}
    if 'anonymous_space' in group:
        original['anonymous_space'] = group['anonymous_space']
    if 'duties' in group:
        original['duties'] = group['duties']
    if 'intent' in group:
        original['intent'] = group['intent']
        require(group['intent'] == state['program']['brief'], '二创意图与封存内容不一致')
    if len(rows) == 6:
        require(state.get('program', {}).get('mode') == 'panel' and
                state['program'].get('count') == 6, '六案只用于封存稿复评')
    if 'program' in state:
        require(group.get('duties') == state['program'].get('duties') == state['context'].get('硬职责'),
                '房间硬职责与封存内容不一致')
        original['spatial'] = digest([state['program'], state['context'], state['counter']])
        require(group.get('spatial') == original['spatial'], '房间使命或复审安排已变')
    require(digest(dict(original, round='outline')) == state['batch'], '匿名批次不符')
    if group['round'] != 'outline':
        selection.reviewed(root, group, rows)
    if 'observation' in state:
        require(state['observation'] == digest(group['observation']), '初读记录已变')
    if group['round'] in ('reworked', 'selected') and 'plan' in group:
        require(state.get('revision') == digest([group['plan'], group['revision']]), '缺少绑定的二创图稿')
    if group['round'] == 'selected':
        require('advice' in state or state.get('solo'), '缺少顾问评议或单稿裁决')
        _, decision = selection.selected(root / 'group.json')
        require(state.get('decision', decision) == decision, '选稿已变')
        state['decision'] = decision
    return group, facts, rows


def attach(state, *names):
    evidence = hashes(names)
    require(len(set(evidence.values())) == len(names) and not state['files'].keys() & evidence.keys(),
            '每次交付应分别留存独立证据')
    state['files'].update(evidence)
    return list(names)


def handoff(manifest):
    """Bound drawing and intent only, never the candidate directory or review history."""
    root = manifest.parent
    if not (root / 'spatial.json').exists():
        require('spatial' not in selection.read_state(manifest), '入选图文缺同版空间记录')
        return {}
    state = load(local((root / 'spatial.json').relative_to(ROOT).as_posix()))
    group, _, _ = check(root, state)
    require(group['round'] == 'selected', '无入选图文')
    chosen = ('revision.svg' if group.get('version') == 'revision'
              else f"outline/{group['choice']}.svg")
    drawing_path = (root / chosen).relative_to(ROOT).as_posix()
    result = dict(drawing=drawing_path, drawing_hash=hashes([drawing_path])[drawing_path],
                  intent=state.get('program', {}).get('brief', ''))
    if 'duties' in group:
        result['duties'] = group['duties']
    return result


def required(build):
    return ROLES | ({'quality'} if build.get('counter') else set())


def scope(build, report):
    """A segment alone never establishes a continuous trip, even on old passed builds."""
    if report.get('basis') not in ('play', 'realtime'):
        return 'frames'
    claim = report.get('coverage')
    if build.get('route') and isinstance(claim, dict) and claim.get('route') == build['route']:
        start, end, count = (claim.get(k) for k in ('start_frame', 'end_frame', 'continuous_frames'))
        if (set(claim) == {'route', 'start_frame', 'end_frame', 'continuous_frames'}
                and all(type(n) is int for n in (start, end, count))
                and start >= 0 and end - start + 1 == count > 2):
            return 'full'
    return 'partial'


def coverage(build):
    result = dict(full=[], partial=[], frames=[])
    for report in [*build.get('earlier', []), *build['reviews'].values()]:
        if report['role'] != 'director':
            row = {key: report[key] for key in ('role', 'reviewer', 'basis', 'segment')}
            result[scope(build, report)].append(dict(row, **report.get('coverage', {})))
    return result


def live(build):
    # Without a declared route, retain the original medium-only gate.
    accepted = ('full',) if build.get('route') else ('partial',)
    return any(scope(build, report) in accepted for role, report in build['reviews'].items()
               if role != 'director' and (not build.get('counter') or role == 'quality'))


def verdict(build):
    reviews = build['reviews']
    if any(r['verdict'] == 'rework' for r in reviews.values()):
        return 'rework'
    if 'first' in build and (not build['first'] or not live(build)):
        return 'pending'
    return 'pass' if reviews.keys() == required(build) else 'pending'


def vetoed(state):
    """A later layout, rebuild or regional fork cannot erase a whole-concept veto."""
    for build in state['builds']:
        report = build['reviews'].get('quality')
        if report and report['verdict'] == 'rework' and report['notes'].strip().startswith('整案退回'):
            return report['source']
    return None


def region_identity(code):
    """Only project confirmed regional material. Never infer identity from the director's draft."""
    if code != 'P':
        return dict(区域代号=code, 依据='未绑定已确认的区域方向')
    path = 'docs/data/creative_direction/windchime_plains.json'
    data = load(local(path))
    require(data['region_id'] == 'windchime_plains' and data['decision'] == 'selected'
            and data['acceptance'] == 'user_confirmed', '风铃平原方向未确认')
    return dict(区域='风铃平原', 依据='用户仅确认区域方向', 来源=path, 版本=data['version'],
                身份=string(data['intent']['identity'], '区域身份'),
                方向=string(data['selection_rationale'], '区域方向'))


def needs_layout(state):
    return len(state['layouts']) == state.get('region', {}).get('after', 0)


def current_build(state):
    if not needs_layout(state) and state['builds']:
        last = state['builds'][-1]
        if last['layout'] == len(state['layouts']):
            return last
    return None


def regional_round(root, a):
    """Fork the checked record. The original selection and every earlier report stay sealed."""
    require(a.source.startswith('build/') and not any(root.iterdir()), '区域二创需从 build/ 封存组进入新空目录')
    manifest = a.source + '/spatial.json'
    source = local(manifest)
    state = load(source)
    group, facts, _ = check(source.parent, state)
    current = current_build(state)
    initial = not state['layouts'] and 'region' not in state
    require(group['round'] == 'selected' and (initial or current and verdict(current) == 'pass'),
            '须在选稿后首次布局前或灰盒通过后开启区域二创')
    proposal = string(local(a.direction).read_text(encoding='utf-8-sig'), '总监方向')
    attach(state, manifest, a.direction)
    identity = region_identity(facts['plan']['region'])
    if '来源' in identity and identity['来源'] not in state['files']:
        attach(state, identity['来源'])
    selected = state.get('region', {}).get('selection', a.source + '/group.json')
    state['region'] = dict(selection=selected, after=len(state['layouts']), identity=identity, proposal=proposal)
    return state


def review(state, path, first=False):
    build = state['builds'][-1]
    report = load(local(path))
    require(isinstance(report, dict), '审核须为 JSON 对象')
    modern = 'first' in build
    fields = {'fingerprint', 'reviewer', 'notes'}
    if not first:
        fields.update(('role', 'verdict'))
    if modern and report.get('role') != 'director':
        fields.add('basis')
        if not first:
            fields.add('segment')
            if 'coverage' in report:
                require(scope(build, report) == 'full', '整程须沿本版主路线实操或原速连续观察，核对起止帧与连续帧数')
                fields.add('coverage')
    require(set(report) == fields and report['fingerprint'] == build['fingerprint'],
            '须提供本版指纹与对应角色字段')
    reviewer = string(report['reviewer'], '审核人').strip().casefold()
    notes = string(report['notes'], '独立观察与复测依据').strip()
    reviews = build['reviews']
    observed = build.get('first', [])
    role = report.get('role')
    if modern and role != 'director':
        require(report['basis'] in ('play', 'realtime', 'frames'), '标明实操、原速连续观看或截帧')
        if not first:
            string(report['segment'], '可复查的路线与片段')
    if first:
        require(modern and not reviews, '首遇记录应在专业复审前封存')
        for previous in state['builds'][:-1]:
            seen = [*previous.get('first', []), *previous['reviews'].values(), *previous.get('earlier', [])]
            require(all(reviewer != r['reviewer'].strip().casefold() for r in seen),
                    '历版首遇与审核者已经见过该房间，须另派首遇')
    else:
        require(role in required(build) and report['verdict'] in ('pass', 'rework'), '角色或裁决无效')
        if modern:
            require(observed, '先封存独立首遇')
            if role == 'director':
                require(required(build) - {'director'} <= reviews.keys(), '总监须等独审齐备')
                require(report['verdict'] != 'pass' or (live(build) and verdict(build) != 'rework'),
                        '缺符合本版范围的原速或实操证据（启用反向复审时由 quality 提供），或仍有退回')
        if role in reviews:
            # A new reviewer may extend a passed observation before the director signs.
            require(modern and role != 'director' and 'director' not in reviews
                    and reviews[role]['verdict'] == 'pass' and report['basis'] != 'frames'
                    and (reviews[role]['basis'] == 'frames' or
                         (scope(build, reviews[role]) == 'partial' and 'coverage' in report)),
                    '不能覆盖审核或撤销退回')
    prior = [*reviews.values(), *observed, *build.get('earlier', [])]
    require(all(reviewer != r['reviewer'].strip().casefold() and notes != r['notes'].strip()
                for r in prior), '需要不同审核人独立审核')
    attach(state, path)
    if first:
        observed.append(dict(report, source=path))
    else:
        if role in reviews:
            build.setdefault('earlier', []).append(reviews[role])
        reviews[role] = dict(report, source=path)


def build_version(state, a, room):
    versions = state['builds']
    require(not needs_layout(state) and all(b['version'] != a.version for b in versions), '缺布局或版本号重复')
    route = {}
    if getattr(a, 'route', None) is not None:
        points = [string(point, '路线节点').strip() for point in a.route]
        require(len(set(points)) >= 2, '请注明主路线起终点，往返须注明途经点')
        route['route'] = points
    suffix = Path(a.video).suffix.lower()
    signatures = {'.mp4': b'ftyp', '.ogv': b'OggS', '.webm': b'\x1aE\xdf\xa3', '.gif': b'GIF8'}
    with local(a.video).open('rb') as f:
        header = f.read(12)
    require(suffix in signatures and header[4 if suffix == '.mp4' else 0:].startswith(signatures[suffix]),
            '请提供同版动态录像')
    with local(a.panorama).open('rb') as f:
        require(f.read(8) == b'\x89PNG\r\n\x1a\n', '请提供同版整房 PNG')
    evidence = attach(state, a.artifact, a.video, a.panorama)
    if versions:
        prior = versions[-1]['evidence']
        require(all(state['files'][new] != state['files'][old] for new, old in zip(evidence[:2], prior[:2])),
                '返工后需重新构建和录像')
    scope = production.interfaces(room)
    versions.append(dict(interfaces=scope, version=string(a.version, '版本'), layout=len(state['layouts']),
                         evidence=evidence, fingerprint=digest([state, a.version, scope, *route.values()]), reviews={},
                         first=[], counter=state.get('counter', False), **route))


def duty_verdict(folder, state, build, room):
    # The gate CLI also calls spatial.check. Only read the sealed entry here,
    # while we already hold the shared directory lock.
    from work_grey_gate import checked_gate
    _, entry = checked_gate(local(folder + '/grey_gate.json'), state, build)
    duty = entry.get('review', {}).get('verdict', 'pending') if state.get('program', {}).get('duties') else 'pass'
    ready = production.verdict(build, entry, production.interfaces(room))
    if duty == 'rework' or ready in ('rework', 'stale'):
        return 'rework'
    return 'pass' if duty == ready == 'pass' else 'pending'


def check_queue_return(a, state, build, room):
    """A user hold can open a new layout, never a direct rebuild or an approval."""
    require(a.queue.startswith('build/') and build, '须指定当前构建的房间队列')
    queue = load(local(a.queue + '/queue.json'))
    require(queue.pop('seal') == digest(queue), '队列记录已变')
    current = queue['current']
    require(current.get('folder') == a.folder and current.get('batch') == state['batch'],
            '队列未绑定当前空间组')
    entry = current.get('versions', {}).get(build['fingerprint'], {})
    ruling = entry.get('ruling', {})
    if a.action == 'layout' and verdict(build) == 'pass' and not vetoed(state) and ruling.get('decision') != 'rework':
        from work_room_queue import held_revision
        event = held_revision(current, state, build, room)
        state.setdefault('user_returns', {})[build['fingerprint']] = event
        return
    require(ruling.get('fingerprint') == build['fingerprint'] and ruling.get('decision') == 'rework',
            '队列无当前版本的删改退回裁决')
    require(hashes(entry['files']) == entry['files'], '创意交付或裁决文件已变')


def panel_notes(notes, rows):
    require(isinstance(notes, dict) and notes.keys() == rows.keys(), '逐案记录须与本批编号一一对应')
    values = [string(item, '逐案记录').strip() for item in notes.values()]
    require(len(set(values)) == len(values), '逐案记录不得重复')


def director_packet(root, state, group, facts, rows):
    """Only the checked anonymous batch goes to the director, never its parent folder."""
    stage = group['round']
    require(stage in ('outline', 'revealed', 'distilled', 'reworked') and 'region' not in state,
            '只能初选本轮未定稿的匿名候选')
    context = state['context']
    packet = {}
    if stage == 'outline':
        if '首访' in context:
            packet['首访'] = {k: context['首访'][k] for k in ('从口', '已有额外能力')}
    else:
        packet = {k: context[k] for k in ('首访', '进程', '硬职责', '房间意图', '条件说明') if k in context}
    if stage != 'outline' and group['room'] in plains.ROOMS:
        # Old sealed contexts may still contain adjacency hints. Keep the seal intact.
        _, soft, opened = plains.card(group['room'])
        brief = plains_intent(state['program'], soft, opened)
        packet.pop('房间意图', None)
        if brief:
            packet['房间意图'] = brief
    packet.update(只读入口=route('director')['read'], 空间与动作=anonymous_facts(facts),
                  问题=('只看空间关系和图，逐案记录初读。' if stage == 'outline' else
                      '逐案判断玩家会做什么、感受到什么，哪些推断还需验证？'))
    candidates = {}
    for code, row in rows.items():
        image = (root / 'outline' / f'{code}.svg').read_text(encoding='utf-8')
        candidate = dict(outline=row['outline'], svg=image)
        if stage != 'outline':
            candidate['details'] = row['details']
        candidates[code] = candidate
    if stage == 'reworked':
        packet['对照原稿'] = group['plan']['base']
        candidates['revision'] = dict(group['revision'], svg=(root / 'revision.svg').read_text(encoding='utf-8'))
    # Older seals still verify. Recheck free text at the point of delivery.
    screen_room_text(group['room'], *(v for item in candidates.values() for k, v in item.items() if k != 'svg'))
    packet['候选'] = candidates
    return packet


def advance(root, state, a):
    group, facts, rows = check(root, state)
    stage = group['round']
    action = a.action
    if action in ('status', 'focus'):
        return group, facts, rows
    if action == 'select':
        require('observation' not in state and state.get('program', {}).get('count') == 1,
                '直选限单稿初读后，已派顾问则走提炼')
        selection.select_single(root, group, rows, a.reason)
        state.update(solo=True, observation=digest(group['observation']), decision=digest(group))
        group['seal'] = digest(group)
        save(root / 'group.json', group)
    elif action == 'expose':
        require(stage == 'revealed' and 'observation' not in state, '须先封存初读，只能揭示一次')
        expose(root, facts, rows, state.get('context', {}))
        state['observation'] = digest(group['observation'])
        for name in ('composition', 'challenge'):
            state['packets'][name] = packet_digest(root, name)
    elif action == 'independent':
        require('origins' in state and stage == 'revealed' and 'observation' in state
                and 'independent' not in state and 'advice' not in state, '仅限六案揭示后、收顾问意见前锁一次')
        initial = local(a.initial).read_text(encoding='utf-8')
        require(initial.strip() == group['observation'].strip(), '初读原文不符')
        panel_notes(load(local(a.initial)), rows)
        item = load(local(a.reading))
        require(isinstance(item, dict) and set(item) == {'readings', 'base', 'reason'}
                and (item['base'] in rows or item['base'] == 'reject'), '需要独立暂选或全退及依据')
        panel_notes(item['readings'], rows)
        string(item['reason'], '独立判断依据')
        state['independent'] = attach(state, a.initial, a.reading)
    elif action == 'advise':
        require(stage == 'revealed' and 'observation' in state and 'advice' not in state, '需先分发顾问材料，且尚未提炼')
        if 'origins' in state:
            require('independent' in state, '先封存总监独立判断')
            for name in (a.composition, a.challenge):
                panel_notes(load(local(name)), rows)
        for name in (a.composition, a.challenge):
            string(local(name).read_text(encoding='utf-8'), '顾问意见')
        state['advice'] = attach(state, a.composition, a.challenge)
    elif action == 'rework':
        require(stage == 'distilled' and 'advice' in state, '须先收齐两方意见并逐案提炼')
        image = drawing(local(str(Path(a.draft).with_suffix('.svg'))))
        for code in rows.keys() - {group['plan']['base']}:
            require(image != (root / 'outline' / f'{code}.svg').read_text(), '不可复用其他稿件图')
        rework(root, group, rows, local(a.draft))
        with (root / 'revision.svg').open('x', encoding='utf-8') as f:
            f.write(image)
        attach(state, a.folder + '/revision.svg')
        state['revision'] = digest([group['plan'], group['revision']])
        group['seal'] = digest(group)
        save(root / 'group.json', group)
    else:
        require(stage == 'selected', '须完成总监选稿')
        current = current_build(state)
        if action in ('review', 'first'):
            require(current, '缺少当前布局的动态证据')
            review(state, a.report, action == 'first')
            if 'first' in current:
                # Include the prospective signer in the independence check before saving.
                duty = duty_verdict(a.folder, state, current, group['room'])
                if current['reviews'].get('director', {}).get('verdict') == 'pass':
                    require(duty == 'pass', '总监通过前须通过本版硬职责、美术可实现性与接缝复核')
            return
        if getattr(a, 'queue', None) is not None:
            check_queue_return(a, state, current, group['room'])
        elif current and verdict(current) != 'rework':
            require(duty_verdict(a.folder, state, current, group['room']) == 'rework', '本版尚未退回')
        if action == 'layout':
            require(needs_layout(state) or current, '当前布局尚未验证')
            state['layouts'].append(attach(state, a.layout, a.feasibility))
        else:
            build_version(state, a, group['room'])


def run(a):
    require(a.folder.startswith('build/'), '工作区须在 build/')
    manifest = local(a.folder + '/spatial.json')
    root = manifest.parent
    with single_writer(manifest):
        if a.action == 'freeze':
            state = freeze(root, a)
            state['packets'] = {'outline': packet_digest(root, 'outline')}
        elif a.action == 'region':
            state = regional_round(root, a)
        else:
            state = load(manifest)
            checked = advance(root, state, a)
        if a.action == 'focus':
            require('review' in state.get('program', {}), '旧批次无使命包')
            if a.role == 'director' and 'decision' not in state:
                require(not getattr(a, 'enemy', False), '怪物独审只派玩法复核者')
                return director_packet(root, state, *checked)
            if a.role == 'enemy':
                require('decision' in state, '选稿后才派物种试作')
            packet = for_role(state['program'], a.role, region=state.get('region'))
            build = current_build(state)
            if a.role in ('art_review', 'gameplay_review', 'quality') and build and build.get('first'):
                packet['构建指纹'] = build['fingerprint']
            if getattr(a, 'enemy', False):
                require(a.role == 'gameplay_review', '怪物独审只派玩法复核者')
                require(build and build.get('first'), '先封存本版独立首遇')
                packet.update(怪物复核='什么让你想观察或直接路过？能主动利用所见吗，还是碰巧奏效？'
                                     '实际反馈与直觉有何出入？试着用不同做法推翻自己的判断。')
            return packet
        if a.action != 'status':
            state['seal'] = digest(state)
            save(manifest, state)
        selection_path = local(state['region']['selection']) if 'region' in state else root / 'group.json'
        result = dict(selection=selection.read_state(selection_path)['round'], creative='pending')
        if 'region' in state:
            result.update(regional=True, needs_layout=needs_layout(state))
        if 'program' in state:
            program = state['program']
            result.update(mode=program['mode'], deepen=program['deepen'], counter=state['counter'])
        last = current_build(state)
        if last:
            result.update(version=last['version'], fingerprint=last['fingerprint'], creative=verdict(last))
            if 'first' in last:
                result.update(first=len(last['first']), live=live(last),
                              route=last.get('route'), coverage=coverage(last),
                              outstanding=sorted(required(last) - last['reviews'].keys()))
            else:
                result['legacy'] = '历史判定，未按新版首遇与连续观察规则复核'
        return result


def parser():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('folder')
    sub = cli.add_subparsers(dest='action', required=True)
    first = sub.add_parser('freeze')
    first.add_argument('room')
    first.add_argument('--contract')
    first.add_argument('--counter', action='store_true')
    first.add_argument('candidates', nargs='+')
    region = sub.add_parser('region', help='在新目录从已选稿或已通过的灰盒进入区域二创')
    region.add_argument('source', help='原封存组目录')
    region.add_argument('direction', help='总监本轮方向正文文件，作为待验证提议')
    for command in ('focus role', 'select reason', 'expose', 'independent initial reading', 'advise composition challenge', 'rework draft', 'layout layout feasibility',
                    'build version artifact video panorama', 'first report', 'review report', 'status'):
        name, *args = command.split()
        child = sub.add_parser(name)
        for arg in args:
            child.add_argument(arg)
        if name == 'focus':
            child.add_argument('--enemy', action='store_true', help='本版首遇封存、独审初读后给玩法复核者的怪物问题')
        if name == 'build':
            child.add_argument('--route', nargs='+', metavar='节点', help='按走法指定需整程独审的起点、途经点与终点')
        if name in ('layout', 'build'):
            child.add_argument('--queue', help='引用本版删改退回裁决，或在用户要求局部返工后重新 layout')
    return cli


if __name__ == '__main__':
    cli = parser()
    try:
        print(encode(run(cli.parse_args())))
    except (ValueError, OSError, KeyError, TypeError, ET.ParseError) as exc:
        cli.error(str(exc))

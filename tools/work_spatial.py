"""Bind anonymous room drawings, independent advice and creative reviews to one selection."""
import argparse
import json
from pathlib import Path
import re
import tempfile
from xml.etree import ElementTree as ET

from dispatch import digest, encode, hashes, load, local, require, save, single_writer, string
from work_ideation import anonymous_facts, prepare
import work_selection as selection
from work_synthesis import concept, markdown, rework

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
    context = {}
    if a.contract:
        with tempfile.TemporaryDirectory() as tmp:
            prepare(Path(tmp), a.room, load(local(a.contract)))
            packet = json.loads(load(Path(tmp) / '0.json')['message'])
            context = {k: packet[k] for k in ('首访', '进程', '此前可能经历')}
    paths = [local(p) for p in a.candidates]
    images = {digest(concept(p)): drawing(local(str(Path(name).with_suffix('.svg'))))
              for p, name in zip(paths, a.candidates)}
    require(len(set(images.values())) == len(images) == 4, '需要四份独立构思和不同图稿')
    group = selection.freeze_concepts(root, a.room, paths)
    for code, key in group['codes'].items():
        (root / 'outline' / f'{code}.svg').write_text(images[key], encoding='utf-8')
    state = dict(batch=digest(group), files={}, layouts=[], builds=[], context=context)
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
    for name, fingerprint in state['packets'].items():
        require(packet_digest(root, name) == fingerprint, '匿名材料已变')
    group = selection.read_state(root / 'group.json')
    facts, rows = selection.verify(root, group)
    original = {k: group[k] for k in ('room', 'facts', 'codes', 'format')}
    require(digest(dict(original, round='outline')) == state['batch'], '匿名批次不符')
    if group['round'] != 'outline':
        selection.reviewed(root, group, rows)
    if 'observation' in state:
        require(state['observation'] == digest(group['observation']), '初读记录已变')
    if group['round'] in ('reworked', 'selected'):
        require(state.get('revision') == digest([group['plan'], group['revision']]), '缺少绑定的二创图稿')
    if group['round'] == 'selected':
        winner, decision = selection.selected(root / 'group.json')
        require(state.get('decision', decision) == decision, '选稿已变')
        state['decision'] = decision
    return group, facts, rows


def attach(state, *names):
    evidence = hashes(names)
    require(len(set(evidence.values())) == len(names) and not state['files'].keys() & evidence.keys(),
            '每次交付应分别留存独立证据')
    state['files'].update(evidence)
    return list(names)


def verdict(build):
    reviews = build['reviews']
    if any(r['verdict'] == 'rework' for r in reviews.values()):
        return 'rework'
    return 'pass' if reviews.keys() == ROLES else 'pending'


def review(state, path):
    build = state['builds'][-1]
    report = load(local(path))
    require(set(report) == {'fingerprint', 'role', 'reviewer', 'verdict', 'notes'}
            and report['fingerprint'] == build['fingerprint'], '审核必须绑定本版动态证据')
    role = report['role']
    reviewer = string(report['reviewer'], '审核人').strip().casefold()
    notes = string(report['notes'], '独立观察与复测依据').strip()
    require(role in ROLES - build['reviews'].keys() and report['verdict'] in ('pass', 'rework'),
            '重复角色或无效裁决')
    require(all(reviewer != r['reviewer'].strip().casefold() and notes != r['notes'].strip()
                for r in build['reviews'].values()), '需要不同审核人独立审核')
    attach(state, path)
    build['reviews'][role] = dict(report, source=path)


def build_version(state, a):
    versions = state['builds']
    require(state['layouts'] and all(b['version'] != a.version for b in versions), '缺布局或版本号重复')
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
    versions.append(dict(version=string(a.version, '版本'), layout=len(state['layouts']),
                         evidence=evidence, fingerprint=digest([state, a.version]), reviews={}))


def advance(root, state, a):
    group, facts, rows = check(root, state)
    stage = group['round']
    action = a.action
    if action == 'status':
        return
    if action == 'expose':
        require(stage == 'revealed' and 'observation' not in state, '须先封存初读，只能揭示一次')
        expose(root, facts, rows, state.get('context', {}))
        state['observation'] = digest(group['observation'])
        for name in ('composition', 'challenge'):
            state['packets'][name] = packet_digest(root, name)
    elif action == 'advise':
        require(stage == 'revealed' and 'observation' in state and 'advice' not in state, '需先分发顾问材料，且尚未提炼')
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
        require(stage == 'selected' and 'advice' in state, '须完成顾问评议与总监对照选稿')
        last = state['builds'][-1] if state['builds'] else None
        current = last and last['layout'] == len(state['layouts'])
        if action == 'review':
            require(current, '缺少当前布局的动态证据')
            review(state, a.report)
            return
        require(not current or verdict(last) == 'rework', '本版尚未退回')
        if action == 'layout':
            require(not state['layouts'] or current, '当前布局尚未验证')
            state['layouts'].append(attach(state, a.layout, a.feasibility))
        else:
            build_version(state, a)


def run(a):
    require(a.folder.startswith('build/'), '工作区须在 build/')
    manifest = local(a.folder + '/spatial.json')
    root = manifest.parent
    with single_writer(manifest):
        if a.action == 'freeze':
            state = freeze(root, a)
            state['packets'] = {'outline': packet_digest(root, 'outline')}
        else:
            state = load(manifest)
            advance(root, state, a)
        if a.action != 'status':
            state['seal'] = digest(state)
            save(manifest, state)
        result = dict(selection=selection.read_state(root / 'group.json')['round'], creative='pending')
        if state['builds']:
            last = state['builds'][-1]
            if last['layout'] == len(state['layouts']):
                result.update(version=last['version'], fingerprint=last['fingerprint'], creative=verdict(last))
        return result


def parser():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('folder')
    sub = cli.add_subparsers(dest='action', required=True)
    first = sub.add_parser('freeze')
    first.add_argument('room')
    first.add_argument('--contract')
    first.add_argument('candidates', nargs=4)
    for command in ('expose', 'advise composition challenge', 'rework draft', 'layout layout feasibility',
                    'build version artifact video panorama', 'review report', 'status'):
        name, *args = command.split()
        child = sub.add_parser(name)
        for arg in args:
            child.add_argument(arg)
    return cli


if __name__ == '__main__':
    cli = parser()
    try:
        print(encode(run(cli.parse_args())))
    except (ValueError, OSError, KeyError, TypeError, ET.ParseError) as exc:
        cli.error(str(exc))

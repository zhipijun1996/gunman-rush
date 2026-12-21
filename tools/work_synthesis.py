"""Anonymous author material and the director's private comparison evidence."""
import argparse
import hashlib
import json
from pathlib import Path
import re
from tempfile import TemporaryDirectory
import unicodedata
from zipfile import BadZipFile, ZipFile

from dispatch import digest, encode, require, single_writer, string
from work_isolate import digest as sha256, read, serialize
import work_rounds as rounds
from work_screen import parse, write_new
from work_room import World


def anonymous(part):
    require(not re.search(r'(?im)^[ \t]*#{1,6}[ \t]+\w|(?:作者|署名|标题|题目|方案名|切入点|'
                          r'author|title)\s*[:：]', part), '请去掉标题和署名，保持匿名')
    require(not re.search(r'(?m)^\s*```|\x00|\]\([^)]*\)|\{\s*"[^"]+"\s*:', part), '只收纯文本')
    require(not re.search(r'(?i)(?:编号|候选|稿件|方案|草案|案|稿|#|candidate|draft)\s*[:：#]?\s*\d+|'
                          r'\d+\s*号?\s*(?:案|稿|方案|候选)|'
                          r'(?:outline|details|private|build|docs|tools|[a-z]:|[.~])[/\\]|'
                          r'[/\\][a-z][a-z0-9_.-]+[/\\]|\.(?:md|json|txt|png|svg|pdf|docx?)(?![a-z0-9_])|'
                          r'fork_turns|agent_id|task_name|findings|调度信息', part),
            '请去掉候选编号、文件路径与调度信息')


def screen_room_text(room, *parts):
    """Reject explicit identities and copied source prose, never a theme or mechanic."""
    world = World()
    area = world.rooms[room]['region']
    nearby = {d['b'] if d['a'] == room else d['a'] for d in world.data['doors']
              if room in (d['a'], d['b'])}
    labels = {r['name'] for r in world.data['regions'] if r['id'] == area}
    for key, row in world.rooms.items():
        if row['region'] != area and key not in nearby:
            continue
        labels.add(row['name'])
        # Match substantive, complete phrases from the same lock as the geometry.
        prose = [*row['details'], row['role'], *row['experience'].values()]
        prose.extend(row['authoring'].get(k) for k in
                     ('play_intent', 'reference_play', 'revisit_intent', 'spatial_relationship'))
        for value in prose:
            if isinstance(value, str):
                labels.update(line for line in re.split(r'[。；！？\n]', value) if len(line) >= 10)
    material = '\n'.join(content(unicodedata.normalize('NFKC', p)) for p in parts)
    require(not any(content(label) in material for label in labels),
            '请去掉地名、房名及原描述，独立表述本房体验')
    ids = set(world.rooms) | {door['id'] for door in world.data['doors']}
    require(not any(content(key) in material for key in ids) and
            not re.search(r'旧稿|上轮方案|上轮提案|邻房方案|邻房解法|原房描述|区域方案|调度记录', material),
            '匿名材料不得带房号、接口代号或其他方案来源')


def concept(path):
    require(path.suffix == '.md', '匿名构思请用 .md 纯文本')
    source = path.read_text(encoding='utf-8-sig')
    sections = re.split(r'(?m)^[ \t]*---[ \t]*$', source)
    require(len(sections) == 2, '用独占一行的 --- 分隔空间关系草图与玩法取舍')
    # Keep the indentation of diagrams, with or without plain Markdown fences.
    sections[0] = re.sub(r'(?m)^[ \t]*```(?:text|plain|plaintext)?[ \t]*$', '', sections[0])
    row = {key: string(part.strip('\n'), key) for key, part in zip(('outline', 'details'), sections)}
    require(any(c.isalnum() for c in row['details']), '请用文字说明玩法取舍')
    for part in row.values():
        anonymous(part)
        try:
            value = json.loads(part)
        except ValueError:
            pass
        else:
            require(not isinstance(value, (dict, list)), '构思稿不收 JSON')
        require(not re.search(r'(?i)(?:\d\s*[,，]\s*[+-]?\d|[xy]\s*[:：=]\s*[+-]?\d|'
                              r'\d\s*(?:px\b|像素))', part), '请用相对空间关系，不写施工坐标')
    return row


def content(text):
    """Ignore presentation-only edits, preserving symbols used in spatial diagrams."""
    return ''.join(c for c in text.casefold() if unicodedata.category(c)[0] not in 'ZPC')


def markdown(row):
    return row['outline'] + '\n---\n' + row['details'] + '\n'


def author(plan, row, state):
    text = markdown(row) + '---\n' + plan['brief'] + '\n'
    if state.get('intent'):
        text += '\n房间意图可质疑\n' + state['intent'] + '\n'
    if state.get('duties'):
        text += '\n硬职责须逐项保留\n'
        for key, value in sorted(state['duties'].items()):
            text += f'- 【{key}】{value}\n'
    return text


def distill(root, state, rows, plan):
    require(isinstance(plan, dict) and set(plan) == {'base', 'core', 'findings', 'brief'},
            '提炼记录需要 base、core、findings、brief')
    base = string(plan['base'], '主案编号')
    require(base in rows, '本轮没有该编号')
    string(plan['core'], '要保留的体验')
    findings = plan['findings']
    require(isinstance(findings, dict) and findings.keys() == rows.keys(), '请逐案提炼本轮全部候选')
    notes = [content(string(note, '逐案取舍')) for note in findings.values()]
    require(all(notes) and len(set(notes)) == len(rows), '请分别说明每案的精华、取舍或缺陷')
    brief = string(plan['brief'], '给原作者的匿名设计问题').replace('\r\n', '\n').replace('\r', '\n')
    plan['brief'] = brief
    require(any(c.isalnum() for c in brief), '请用文字说明设计问题')
    anonymous(brief)
    screen_room_text(state['room'], brief)
    require(not re.search(r'(?m)(?<!\d)0[1-9](?!\d)|\b1[0-2]\b|^\s*---\s*$', brief),
            '匿名问题请去掉编号和分隔线')
    private = [*findings.values(), *(v for k, row in rows.items() if k != base for v in row.values())]
    require(not any(text.strip() in brief for text in private), '匿名问题不可直接粘贴逐案取舍或其他原稿')
    with (root / 'author.md').open('x', encoding='utf-8') as f:
        f.write(author(plan, rows[base], state))
    state.update(plan=plan, round='distilled')


def rework(root, state, rows, draft):
    row = concept(draft)
    screen_room_text(state['room'], *row.values())
    prior = {content(part) for old in rows.values() for part in old.values()}
    changed = {content(part) for part in row.values()}
    # A diagram made of punctuation may normalize to empty. Only count substantive edits.
    require(changed - prior - {''}, '请交实质改写的二次构思，不可复用或拼接原稿')
    with (root / 'revision.md').open('x', encoding='utf-8') as f:
        f.write(markdown(row))
    state.update(revision=row, round='reworked')


def versions(root, state, rows):
    """Check the two visible documents against the sealed comparison before every use."""
    plan = state['plan']
    original = rows[plan['base']]
    drafts = {'original': original}
    expected = {'author.md': author(plan, original, state)}
    if state['round'] != 'distilled':
        drafts['revision'] = state['revision']
        expected['revision.md'] = markdown(state['revision'])
    for name, text in expected.items():
        path = root / name
        require(not path.is_symlink() and path.is_file() and path.read_text(encoding='utf-8') == text,
                f'{name} 缺失或已变')
    return drafts


def archived_rounds(archive, expected, base):
    """Reconstruct the advisory export from the four receipts. Original media may be gone."""
    require(base.startswith('build/') and '..' not in Path(base).parts, '需要原派工目录')
    with archive.open('rb') as stream:
        require(hashlib.file_digest(stream, 'sha256').hexdigest() == expected, '与外部存档摘要不符')
        with ZipFile(stream) as source, TemporaryDirectory() as temp:
            root = Path(temp).resolve()
            names = source.namelist()
            require(len(names) == len(set(names)), '归档存在重名文件')
            # Only materialize the eight fixed inputs required by work_rounds.reading.
            for phase in rounds.ROUNDS:
                for actor in rounds.SIDES:
                    name = f'{actor}-{phase}.json'
                    for file in (name, name + '.seal.json'):
                        (root / file).write_bytes(source.read(base + '/' + file))
            issue = source.read(base + '/issue.json')
            record = source.read(base + '/rounds.json')
            transition = source.read(base + '/motion.json')
            final = source.read('lab/final.json')

            return check_receipts(root, expected, base, issue, record, transition, final)


def check_receipts(root, expected, base, issue, record, transition, final):
    meta = parse(record)['meta']
    actors = meta['actors']
    require(set(meta) == {'base', 'nonce', 'issue', 'actors', 'folder', 'images'}
            and isinstance(actors, dict) and Path(meta['folder']).is_absolute(), '登记格式异常')
    assignment = parse(issue)
    json.dumps(assignment, allow_nan=False)
    require(assignment and meta['base'] == base and meta['issue'] == sha256(issue)
            and re.fullmatch('[a-f0-9]{32}', meta['nonce']), '派工与登记不符')
    require(set(actors) == set(rounds.SIDES) and actors['room'] != actors['region']
            and all(re.fullmatch('[a-z0-9_-]+', v) for v in actors.values()), '原总监登记异常')
    batch = digest(meta)
    require(record == serialize(dict(meta=meta, batch=batch)), '原登记不符')
    result = dict(batch=batch, approved=False, selected=False)
    stage = batch
    for phase in rounds.ROUNDS:
        result[phase], hashes = {}, {}
        for side in rounds.SIDES:
            result[phase][side], hashes[side] = rounds.reading(root, phase, side, actors[side], stage)
        if phase == 'still':
            link = parse(transition)
            files = link['media']
            require(Path(link['folder']).is_absolute() and isinstance(files, dict)
                    and set(files) == rounds.STILLS | rounds.EXTRA
                    and all(re.fullmatch('[a-f0-9]{64}', v) for v in files.values())
                    and meta['images'] == {k: files[k] for k in rounds.STILLS}, '媒体摘要登记不符')
            require(transition == serialize(dict(batch=batch, still=hashes, folder=link['folder'],
                                                 media=files)), '静评与动评登记不符')
            stage = digest(link)
    require(final == serialize(result), '汇总与四份原话不符')
    return dict(archive=expected, base=base, batch=batch, actors=actors,
                final=sha256(final), original_media_checked=False)


def evidence(root, names):
    files = {}
    for name in names:
        path = root / name
        if path.suffix == '.md':
            raw = read(path)
            string(raw.decode(), name)
            files[name] = sha256(raw)
        else:
            require(path.resolve() == path and path.is_file() and path.stat().st_nlink == 1
                    and path.stat().st_size,
                    f'缺少独立非空证据 {name}')
            with path.open('rb') as stream:
                files[name] = hashlib.file_digest(stream, 'sha256').hexdigest()
    return files


def handoff(root, origin, *, action, authorization, sources, author, successor):
    string(authorization, '用户授权依据')
    require(isinstance(sources, list) and len(set(sources)) == len(sources)
            and set(sources) <= set(rounds.IDS), '来源须为本轮不同原案')
    require((action == 'direct' and len(sources) == 1) or (action == 'reject' and not sources)
            or (action == 'rework' and sources), '直选一案、二创至少一案或全退')
    if action == 'rework':
        require((author is None) != (successor is None), '明确一位原作者或继任者')
        require(string(author or successor, '主创代号').strip() not in origin['actors'].values(),
                '总监不兼主创')
    else:
        require(author is None and successor is None, '仅二创交主创')
    names = ['decision/room.md', 'decision/region.md']
    if (root / 'decision/seed.md').exists():
        names.append('decision/seed.md')
    return dict(origin=origin, mandate=dict(action=action, authorization=authorization, sources=sources,
                                           author=author, successor=successor),
                files=evidence(root, names), approved=False)


def comparison(root, receipt, *, revision, conditions, first, gameplay, extra):
    mandate = receipt['mandate']
    require(mandate['action'] == 'rework', '本次未委托二创')
    require(re.fullmatch('[0-9]{2}', revision) and revision not in rounds.IDS, '新版另编号')
    string(conditions, '对照条件及差异')
    people = [*receipt['origin']['actors'].values(), mandate['author'] or mandate['successor'],
              first, gameplay]
    require(len({string(p, '代号').strip() for p in people}) == len(people), '新首遇、专审、总监和主创分人')
    names = ['design/plan.md', 'qa/first.md', 'qa/gameplay.md',
             'decision/room-final.md', 'decision/region-final.md']
    for version in [*mandate['sources'], revision]:
        names.extend([f'final/{version}.png', f'final/{version}.mp4'])
    require(isinstance(extra, list) and all(Path(f).name == f and f not in ('', '..') for f in extra),
            '附证只收 final 内文件名')
    names.extend('final/' + f for f in extra)
    files = evidence(root, names)
    require(len(files) == len(names) and files['qa/first.md'] != files['qa/gameplay.md'],
            '不能重复登记或以同一份报告兼作首遇和专审')
    for source in mandate['sources']:
        require(files[f'final/{source}.mp4'] != files[f'final/{revision}.mp4'], '不能复用原案录像')
    return dict(handoff=sha256(serialize(receipt)), files=files, approved=False,
                comparison=dict(revision=revision, conditions=conditions, first=first,
                                gameplay=gameplay, extra=extra))


def synthesis(root, archive, sha, base, command, **inputs):
    require(command in ('handoff', 'compare', 'verify'), '未知操作')
    origin = archived_rounds(archive, sha, base)
    start, end = root / 'decision/handoff.json', root / 'decision/comparison.json'
    with single_writer(start):
        if command == 'handoff':
            require(not end.exists(), '另开新目录')
            write_new(start, handoff(root, origin, **inputs))
        raw = read(start)
        receipt = handoff(root, origin, **parse(raw)['mandate'])
        require(raw == serialize(receipt), '统合交接或依据已变')
        report = dict(batch=origin['batch'], approved=False, original_media_checked=False,
                      handoff=sha256(raw))
        if receipt['mandate']['action'] != 'rework':
            require(not end.exists(), '未委托二创却有新版记录')
        if command == 'compare':
            write_new(end, comparison(root, receipt, **inputs))
        if command != 'handoff' and receipt['mandate']['action'] == 'rework':
            raw = read(end)
            require(raw == serialize(comparison(root, receipt, **parse(raw)['comparison'])),
                    '当版对照或依据已变')
            report['comparison'] = sha256(raw)
        return report


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description='从已归档的两轮四评接续统合，核原件与新版证据，不签收')
    cli.add_argument('root', type=lambda path: Path(path).resolve())
    cli.add_argument('archive', type=Path)
    cli.add_argument('sha', help='外部可信记录的 ZIP SHA-256')
    cli.add_argument('--base', required=True, help='归档内原派工目录')
    steps = cli.add_subparsers(dest='command', required=True)
    assign = steps.add_parser('handoff')
    assign.add_argument('action', choices=['direct', 'rework', 'reject'])
    assign.add_argument('--authorization', required=True)
    assign.add_argument('--sources', nargs='+', default=[])
    assign.add_argument('--author')
    assign.add_argument('--successor')
    compare = steps.add_parser('compare')
    compare.add_argument('revision')
    for field in ('conditions', 'first', 'gameplay'):
        compare.add_argument('--' + field, required=True)
    compare.add_argument('--extra', nargs='+', default=[])
    steps.add_parser('verify')
    try:
        print(encode(synthesis(**vars(cli.parse_args()))))
    except (ValueError, OSError, KeyError, TypeError, RuntimeError, BadZipFile) as exc:
        cli.error(str(exc))

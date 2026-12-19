"""Anonymous author material and the director's private comparison evidence."""
import json
import re
import unicodedata

from dispatch import require, string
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

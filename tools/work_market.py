"""Region idea ballots and narrow design references. Ballot preview never writes. Only issue creates draft packets."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
BOOK = 'docs/project/knowledge/plains.json'
ARCHIVE = 'docs/project/worklines/plains_m11'
CATALOG = ARCHIVE + '/third/catalog.json'
MOODS = ('喜欢', '有潜力', '不考虑', '未选')
STAGES = ('已选创意', '已深化', '独立场验证', '正式入库', '已应用')


def ensure(condition, message):
    if not condition:
        raise ValueError(message)


def read(name):
    return json.loads((ROOT / name).read_text(encoding='utf-8'))


def index(catalog):
    ensure(re.fullmatch(r'P-M[0-9]+-[0-9]+', catalog['edition']), '平原批次无效')
    rows = catalog['ideas']
    ensure(isinstance(rows, list) and rows, '空白选择单')
    if catalog['edition'] in ('P-M11-2', 'P-M11-3'):
        ensure(len(rows) == 5, '本轮只交五项')
        ensure(len({x['hook'] for x in rows}) == len(rows), '重复规则')
    ensure([x['id'] for x in rows] == [f'{i+1:02}' for i in range(len(rows))], '编号重复或缺失')
    ensure(len({row['title'] for row in rows}) == len(rows), '标题重复')
    for x in rows:
        ensure(all(isinstance(x[k], str) and x[k].strip() == x[k] and x[k] and x[k].isprintable()
                   for k in ('title','tag','hook','play','twist','risk','art')), '条目不完整')
        ensure(' ｜ ' not in x['title'], '标题与选择单分隔符冲突')
    return {x['id']: x for x in rows}


def fingerprint(catalog):
    return sha256(json.dumps(catalog, ensure_ascii=False, sort_keys=True).encode()).hexdigest()


def parse(text, catalog):
    bank = index(catalog)
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    ensure(lines and lines[0] == '风铃平原 ' + catalog['edition'], '请核对区域与批次')
    choices = {}
    for line in lines[1:]:
        head, _, note = line.partition(' ｜ ')
        if head == '整体':
            ensure(note and head not in choices, '缺少或重复整体意见')
            choices[head] = note
            continue
        parts = head.split(' ', 2)
        ensure(len(parts) == 3, '选择单行格式错误')
        key, mood, name = parts
        ensure(key in bank and key not in choices and name == bank[key]['title'], '案号重复或标题不符')
        ensure(mood in MOODS, '未知意向')
        choices[key] = dict(mood=mood, note=note)
    ensure(choices, '尚未给出选择或备注')
    return choices


def library(book, catalog):
    bank = index(catalog)
    ensure(book['region'] == 'P' and book['edition'] == catalog['edition'], '本区知识版本不匹配')
    chosen = {}
    for entry in book['choices']:
        ensure(entry['source'].strip() and entry['quote'].strip()
               and entry['fingerprint'] == fingerprint(catalog), '缺用户依据或候选已变')
        for key, item in parse(entry['ballot'], catalog).items():
            if key in chosen and key != '整体' and item['mood'] == '未选':
                item['mood'] = chosen[key]['mood']
            chosen[key] = item
    facts = {}
    for item in book['kept']:
        key = item['key']
        ensure(re.fullmatch('[a-z]+', key) and key not in facts and item['stage'] in STAGES,
               '保留条目的编号或状态无效')
        path = (ROOT / item['evidence']).resolve()
        ensure(path.is_relative_to(ROOT) and path.is_file() and all(item[k].strip()
               for k in ('source','quote','rule','name','limit')), '缺少范围或来源')
        facts[key] = item
    reserve = book.get('reserve', [])
    keys = [item['key'] for item in reserve]
    ensure(len(keys) == len(set(keys)) and not set(keys).intersection(facts), '储备项与保留项冲突')
    for key, record in chosen.items():
        if key != '整体' and record['mood'] == '喜欢':
            row = bank[key]
            facts[key] = dict(key=key, name=row['title'], stage=STAGES[0],
                              rule=row['hook'], limit=row['risk'], note=record['note'])
    return facts, chosen


def room_refs(room, request, book, catalog):
    """Project only optional concept facts. Identity and selection notes stay at the desk."""
    ensure(re.fullmatch('P(0[1-9]|1[0-9]|2[0-2])', room) and request['room'] == room, '房间身份不符')
    ensure(request['quote'].strip() and request['source'].strip(), '缺少用户的房间期待或自由创作授权')
    ensure(request['mode'] in ('free', 'experience'), '明确本轮期待或自由创作')
    keys = request.get('ideas', [])
    ensure(isinstance(keys, list) and all(isinstance(k, str) for k in keys)
           and len(keys) == len(set(keys)), '参考键须为不重复的数组')
    facts, _ = library(book, catalog)
    ensure(set(keys) <= facts.keys(), '只能检索已保留或明确选中的创意')
    refs = []
    for key in keys:
        fact = facts[key]
        ref = dict(阶段=fact['stage'], 设想=fact['rule'])
        if fact.get('kind'):
            ref['类别'] = fact['kind']
        refs.append(ref)
    return refs


def active_reserve(book, chosen):
    """Keep historic entries, but a later decision supersedes an active-round reservation."""
    result = []
    for item in book.get('reserve', []):
        if item['edition'] == book['edition'] and chosen.get(item['id'], {}).get('mood') != '有潜力':
            continue
        ensure(all(item[k].strip() for k in ('rule', 'need', 'limit')), '缺迁移依据')
        result.append(item)
    return result


def transfer_rules(book, catalog):
    """Only the gameplay relationship travels to another region, never an approval."""
    _, chosen = library(book, catalog)
    return [dict(key=x['key'], rule=x['rule'], need=x['need'], limit=x['limit'])
            for x in active_reserve(book, chosen)]


def report(book, catalog, room=None):
    facts, chosen = library(book, catalog)
    out = dict(edition=book['edition'], proposals=len(catalog['ideas']), fingerprint=fingerprint(catalog),
               replies=len(book['choices']), kept=facts, preferences=chosen, reserve=active_reserve(book, chosen),
               scope='调度和区域总监内部，不可作为首创或选稿输入。选中不授权实施。')
    if room:
        ensure(re.fullmatch('P(0[1-9]|1[0-9]|2[0-2])', room), '未知平原房号')
        out.pop('preferences')
        out.pop('reserve')
        out['kept'] = {key: dict(name=item['name'], stage=item['stage']) for key, item in facts.items()}
        out['room'] = book['rooms'].get(room, {'stage':'核实用户期待或明确的自由授权'})
    return out


def issue(base, room, single=False):
    from dispatch import local
    from work_concepts import run
    ensure(base.startswith('build/') and local(base + '/expectation.json').is_file(),
           '新房请先记录用户期待或明确的自由创作授权')
    if single:
        from work_focus import run as prepare_one
        return prepare_one(base, room, 'prepare')
    return run(base, room, 'prepare')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    cmd = parser.add_subparsers(dest='task', required=True)
    cmd.add_parser('status')
    cmd.add_parser('reserve', help='只看跨区域备选规则与适用条件')
    cmd.add_parser('room').add_argument('room')
    cmd.add_parser('preview').add_argument('path', type=Path)
    prep = cmd.add_parser('issue')
    prep.add_argument('base')
    prep.add_argument('room')
    prep.add_argument('--single', action='store_true')
    args = parser.parse_args()
    try:
        book, catalog = read(BOOK), read(CATALOG)
        result = report(book, catalog, getattr(args, 'room', None))
        if args.task == 'reserve':
            result = transfer_rules(book, catalog)
        if args.task == 'issue':
            result = issue(args.base, args.room, args.single)
        if args.task == 'preview':
            result = dict(fingerprint=result['fingerprint'],
                          proposed=parse(args.path.read_text(encoding='utf-8-sig'), catalog),
                          status='仅预览，未写入。须核对用户实际回传、备注与旧决定的范围。')
        print(json.dumps(result, ensure_ascii=False, indent=2))
    except (KeyError, TypeError, ValueError, OSError) as exc:
        parser.error(str(exc))


if __name__ == '__main__':
    main()

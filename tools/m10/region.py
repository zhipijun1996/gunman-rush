"""Regional direction. Private selection, public facts only after human sign-off."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import secrets
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT))
from tools.m9.journey import atlas, status
from tools.work_roles import route


def check(value, failure):
    if not value:
        raise ValueError(failure)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def load(path):
    return json.loads(path.read_text(encoding='utf-8'))


def prepare(folder, brief, count):
    check(1 <= count <= 99 and brief.strip(), '委托或派工规模无效')
    materials = {'brief.md': brief}
    for name in route('region_ideation')['read']:
        materials[Path(name).name] = (ROOT / name).read_bytes()
    folder.mkdir(parents=True, exist_ok=False)
    seal = {}
    for i in range(count):
        seat = f's{i+1:02d}'
        (folder / seat).mkdir()
        for name, data in materials.items():
            (folder / seat / name).write_bytes(data)
        seal[seat] = {k: digest(v) for k,v in materials.items()}
    write_new(folder / 'issued.json', seal)


def write_new(path, data):
    with path.open('x', encoding='utf-8') as f:
        json.dump(data, f, indent=2, ensure_ascii=False)


def freeze(folder):
    issued = load(folder / 'issued.json')
    common = next(iter(issued.values()))
    drafts = []
    for seat, files in issued.items():
        check(re.fullmatch(r's[0-9]{2}', seat), '编号无效')
        target = folder / seat
        check(common == files == {p.name: digest(p.read_bytes()) for p in target.iterdir()
                                  if p.is_file() and not p.is_symlink()}
              and len(files) == len(list(target.iterdir())), '投递发生变化')
        draft = folder / (seat + '.md')
        check(not draft.is_symlink(), '交稿必须独立')
        data = draft.read_bytes()
        check(data.strip() and all(data != prior for _,prior in drafts), '空稿或重复稿')
        drafts.append((seat, data))
    secrets.SystemRandom().shuffle(drafts)
    desk = folder / 'desk'
    desk.mkdir()
    receipt = {}
    for i, (seat, data) in enumerate(drafts, 1):
        name = f'{i:02d}.md'
        (desk / name).write_bytes(data)
        receipt[name] = dict(seat=seat, sha256=digest(data))
    write_new(folder / 'private.json', receipt)


def validate(score, data):
    baseline = status(data)['sha256']
    rules = {r['id']: r for r in score['rules']}
    check(len(rules) == len(score['rules']) and rules, '规则缺失或重名')
    for key, r in rules.items():
        check(re.fullmatch('[a-z]+', key) and all(r[k].strip() for k in ('name','law','depth','limit')),
              '缺规则、决策差别或边界')
    rooms = score['rooms']
    check(set(rooms) == {x['id'] for x in data['world']['rooms']}, '房间与锁图不符')
    for row in rooms.values():
        check(len(row['duty']) <= 36 and row['type'] and row['pulse'] and row['note']
              and set(row['rules']) <= rules.keys(), '职责太长、房间缺节奏或规则不存在')
    seams = {frozenset([d['a'],d['b']]) for d in data['world']['doors']}
    plotted = set()
    for beat in score['beats']:
        check(beat['path'] and set(beat['path']) <= rooms.keys() and beat['why'] and beat['shift'],
              '旅程分段无效')
        plotted.update(beat['path'])
        check(all(frozenset((a,b)) in seams for a,b in zip(beat['path'], beat['path'][1:])),
              '节奏段缺少世界接缝')
    check(plotted == set(rooms), '有房间未规划体验')
    routes = data['plan']['routes']
    seen = set()
    for j in score['journeys']:
        n = j['route']
        check(type(n) is int and 1 <= n <= len(routes) and n not in seen and
              j['risk'] and j['experience'], '走法编号、体验或复核疑问无效')
        seen.add(n)
    check(len(seen) == len(routes), '有走法未复核')
    snapshot = json.dumps([baseline, score], sort_keys=True, ensure_ascii=False).encode()
    return digest(snapshot)


def handoff(score, fingerprint, decision, room, keys):
    """Return objective law only. Never read personal notes or imply clearance to build."""
    check(decision.get('sha256') == fingerprint and decision.get('approved') is True
          and decision.get('source','').strip() and decision.get('quote','').strip(),
          '本版区域方向未获用户批准')
    permitted = decision.get('verified', [])
    check(keys and set(keys) <= set(permitted) and len(keys) == len(set(keys))
          and room in score['rooms'], '需指定经过验证的规则和本区房号')
    laws = {item['id']:item['law'] for item in score['rules']}
    check(set(keys) <= laws.keys(), '规则不在当版')
    return [laws[k] for k in keys]


def current():
    score = load(HERE / 'score.json')
    return score, validate(score, atlas()), load(HERE / 'decision.json')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    cmds = parser.add_subparsers(dest='cmd', required=True)
    p = cmds.add_parser('prepare')
    p.add_argument('folder', type=Path)
    p.add_argument('brief', type=Path)
    p.add_argument('--count', type=int, default=3)
    cmds.add_parser('freeze').add_argument('folder', type=Path)
    cmds.add_parser('check')
    args = parser.parse_args()
    if args.cmd == 'prepare':
        prepare(args.folder, args.brief.read_bytes(), args.count)
    elif args.cmd == 'freeze':
        freeze(args.folder)
    else:
        score, key, decision = current()
        if decision.get('approved') is True:
            handoff(score, key, decision, next(iter(score['rooms'])), decision['verified'])
        print(json.dumps(dict(rooms=len(score['rooms']), routes=len(score['journeys']),
                              rules=len(score['rules']), sha256=key, approved=decision['approved'])))

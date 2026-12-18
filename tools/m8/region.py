"""Scope a regional proposal by role. Never emits a room ideation or blind packet."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT))
from tools.m8.facts import duties
from tools.m69.source import load as world, V45
from tools.work_roles import roles

DATA = HERE / "data"
FILES = ("record", "direction", "rooms")
ISOLATED = {"blind", "ideation", "quality", "gameplay_review", "art_review", "system_review"}
PLANNING = {"region_director", "curator"}
ART = {"art", "environment", "composition", "animation", "enemy", "director"}
PLAY = {"director", "level", "enemy", "encounter", "player", "engineer", "challenge"}
EARLY = {"ideation", "blind", "first", "selection"}


def require(ok, why):
    if not ok:
        raise ValueError(why)


def read(path):
    def unique(pairs):
        require(len(dict(pairs)) == len(pairs), f"重复字段 {path}")
        return dict(pairs)
    return json.loads(path.read_text(encoding='utf8'), object_pairs_hook=unique)


def fields(row, names):
    for name in names.split():
        require(isinstance(row.get(name), str) and row[name].strip(), f"缺少 {name} {row.get('id', '')}")


def trace(source):
    path = (ROOT / source).resolve()
    require(path.is_relative_to(ROOT) and path.is_file() and path == ROOT / source
            and not Path(source).is_absolute(), f"无项目依据 {source}")


def index(rows):
    result = {}
    for row in rows:
        fields(row, 'id')
        require(row['id'] not in result, '重复编号 ' + row['id'])
        result[row['id']] = row
    return result


def digest(payload):
    raw = json.dumps(payload, sort_keys=True, separators=(',', ':'), ensure_ascii=False)
    return hashlib.sha256(raw.encode()).hexdigest()


def validate_inventory(stock, cards):
    index(stock)
    for row in stock:
        fields(row, 'name fact advice source')
        trace(row['source'])
        require(row['group'] in ('生物','机关','环境','美术') and
                row['status'] in ('在用','库内','试作','基准'), '盘点分组或状态错误')
        require(isinstance(row['rooms'], list) and set(row['rooms']) <= cards.keys(), row['id'])


def validate(data, geo):
    record, direction, rooms = (data[k] for k in FILES)
    require(record['region'] == 'P' and record['bundle'] == V45, '请复核锁包')
    fields(record, 'version style')
    trace(record['style'])
    cards = index(rooms)
    if 'inventory' in data:
        validate_inventory(data['inventory'], cards)
    port_ids = {r['id'] for r in geo['external']}
    require(cards.keys() == index(geo['rooms']).keys() == duties().keys(), '房卡与实形未对齐')
    for card in rooms:
        require(set(card) == {'id','type','purpose'}, '逐房只保留编号、房型与职责')
        fields(card,'type')
        purpose = card['purpose']
        require(isinstance(purpose,str) and purpose == purpose.strip()
                and not any(c in purpose.rstrip('。！？') for c in '。！？；\n\r')
                and len(card['type'].splitlines()) == 1, f"{card['id']} 职责只写一句或留空")
    require(set(direction) == {'title','lead','identity','art','play','routes','questions'},
            '逐房做法留给单房创作')
    for entry in record['continuity']:
        require(set(entry) == {'basis','hold','test','source','rooms'}, '交接只列现存承诺与待核问题')
        fields(entry, 'basis hold test source')
        trace(entry['source'])
        require(entry['rooms'] and set(entry['rooms']) <= cards.keys(), '交接范围无效')
    fields(direction, 'title lead identity')
    for section in ('art', 'play', 'questions', 'routes'):
        require(isinstance(direction[section], list) and direction[section], section)
        for row in direction[section]:
            fields(row, 'title body')
            expected = {'title','body'} | ({'condition','path'} if section=='routes' else set())
            require(set(row) == expected, f"区域{section}不附加房间方案")
    edges = {frozenset((e['a'], e['b'])): e for e in geo['doors']}
    for route in direction['routes']:
        fields(route, 'condition')
        stops = route['path']
        require(isinstance(stops,list) and len(stops)>1 and set(stops) <= cards.keys() | port_ids
                and any(stop in cards for stop in stops),
                '旅程范围错误')
        for pair in zip(stops, stops[1:]):
            require(frozenset(pair) in edges, f"不存在的接缝 {pair}")
    # A changed brief or locked fact invalidates approval, not a cosmetic page edit.
    sha = digest({'direction':direction, 'rooms':rooms, 'record':dict(record, decision=None), 'duties': {i:r['hard'] for i,r in duties().items()},
                  'references': {s:hashlib.sha256((ROOT/s).read_bytes()).hexdigest()
                                 for s in [record['style'], *(r['source'] for r in record['continuity'])]}})
    decision = record['decision']
    if decision is not None:
        fields(decision,'source quote')
        trace(decision['source'])
        evidence = (ROOT / decision['source']).read_text(encoding='utf8')
        require(decision['source'].startswith('docs/project/worklines/plains_m8/decisions/') and
                sha in evidence and f"用户原话「{decision['quote']}」" in evidence and
                decision['by']=='用户' and decision['scope']=='区域方向' and decision['sha256']==sha,
                '用户决定与本版不符，撤回后重新审看')
    return sha


def summary(data, sig):
    accepted = data['record']['decision'] is not None
    return dict(region='P', version=data['record']['version'], sha256=sig,
                state='已确认区域方向' if accepted else '待用户审阅',
                next='复核后续授权' if accepted else '停在 M8.4R，等用户决定',
                construction=False)


def packet(data, geo, role, room=None, phase='resume'):
    require(phase in EARLY | {'resume','merge','review','production','maintenance'}, '未知阶段')
    require(role in roles(), '未知角色')
    # First reads use their own sealed interface, never the planner's data.
    if role in ISOLATED or phase in EARLY or (role == 'region_review' and phase != 'merge'):
        return {}
    cards = index(data['rooms'])
    if room:
        require(room in cards, '超出本区域')
    out = summary(data, validate(data, geo))
    direction, record = data['direction'], data['record']
    if role == 'coordinator':
        return out
    if role == 'global_director':
        if role == 'region_review':
            return dict(out, **direction, rooms=data['rooms'],
                        continuity=[{k:v for k,v in e.items() if k!='source'} for e in record['continuity']])
        return dict(out, identity=direction['identity'], decisions=direction['questions'])
    planning = role in PLANNING or role == 'region_review'
    if not planning and (not record['decision'] or phase not in ('merge','production','maintenance')):
        return out
    if not room:
        require(planning, '须指定单房，禁止跨房灌入')
        if role == 'region_review':
            return dict(out, **direction, rooms=data['rooms'],
                        continuity=[{k:v for k,v in e.items() if k!='source'} for e in record['continuity']])
        return dict(out, identity=direction['identity'],
                    rooms=[{k:r[k] for k in ('id','type','purpose')} for r in cards.values()],
                    routes=[{'title':s['title'],'path':s['path']} for s in direction['routes']])
    # Do not forward reference paths, old scenes, roster suggestions or hypotheses.
    out.update(room=room, hard=duties()[room]['hard'], identity=direction['identity'],
               hold=[a['hold'] for a in record['continuity'] if room in a['rooms']],
               proposal={k:cards[room][k] for k in ('type','purpose') if cards[room][k]})
    if planning or role in ('director','world','integration','level'):
        near = {e['a'] if room==e['b'] else e['b'] for e in geo['doors'] if room in (e['a'],e['b'])}
        out['ports'] = [{k:e[k] for k in ('id','a','b','gate','side_a','side_b')} for e in geo['doors']
                        if room in (e['a'], e['b'])]
        out['neighbors'] = {n:cards[n]['type'] for n in sorted(near & cards.keys())}
    if role in ART or planning:
        out['art'] = direction['art']
    if role in PLAY or planning:
        out['play'] = direction['play']
    return out


def changes(old, new, geo):
    """Route only affected consumers. Handle references removed by an edit as well."""
    dirty = set()
    for key in ('rooms','inventory'):
        if key not in old or key not in new:
            continue
        before, after = index(old[key]), index(new[key])
        edited = {i for i in before.keys()|after.keys() if before.get(i)!=after.get(i)}
        if key=='rooms':
            dirty |= edited
        else:
            for d in (old,new):
                dirty.update(r['id'] for r in d['rooms'] if edited.intersection(r.get('seeds',[])))
                for asset in d[key]:
                    if asset['id'] in edited:
                        dirty.update(asset['rooms'])
    if any(old['record'][k] != new['record'][k] for k in ('style', 'bundle')):
        dirty.update(index(new['rooms']))
    for k in ('lead','identity','art','play'):
        if old['direction'].get(k) != new['direction'].get(k):
            dirty.update(index(new['rooms']))
    for key in ('routes','continuity'):
        where = 'record' if key=='continuity' else 'direction'
        a,b = old[where][key],new[where][key]
        for x in a+b:
            if x not in a or x not in b:
                dirty.update(i for i in x.get('rooms',x.get('path',[])) if i.startswith('P'))
    adjacent = {x for e in geo['doors'] if dirty.intersection([e['a'],e['b']])
                for x in (e['a'],e['b'])}
    return dict(direct=sorted(dirty), neighbors=sorted(adjacent-dirty),
                revisit=[r['title'] for r in new['direction']['routes'] if dirty.intersection(r['path'])],
                region_review=old != new)


def dataset(directory=DATA, inventory=False):
    files = (*FILES, 'inventory') if inventory else FILES
    return {k:read(directory / (k+'.json')) for k in files}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command',required=True)
    for command in ('check','status'):
        sub.add_parser(command)
    p = sub.add_parser('packet')
    p.add_argument('role',choices=roles())
    p.add_argument('--room')
    p.add_argument('--phase',choices=('resume','merge','ideation','blind','first','selection','production','maintenance'), default='resume')
    sub.add_parser('impact').add_argument('old',type=Path,help='上一版四份 JSON 所在目录')
    args = parser.parse_args()
    try:
        if args.command == 'packet' and (args.phase in EARLY or args.role in ISOLATED):
            print('{}')
            return
        data, geo = dataset(inventory=args.command in ('impact','check')), world()
        sig = validate(data, geo)
        result = summary(data, sig)
        if args.command == 'check':
            result.update(rooms=len(data['rooms']), doors=len(geo['doors']),
                          routes=len(data['direction']['routes']), inventory=len(data['inventory']))
        elif args.command == 'packet':
            result = packet(data,geo,args.role,args.room,args.phase)
        elif args.command == 'impact':
            result = changes(dataset(args.old,inventory=True),data,geo)
        print(json.dumps(result,ensure_ascii=False,indent=2))
    except (KeyError,TypeError,ValueError,OSError) as exc:
        parser.error(str(exc))


if __name__ == '__main__':
    main()

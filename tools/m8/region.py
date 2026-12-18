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
FILES = ("record", "direction", "rooms", "inventory")
ISOLATED = {"blind", "ideation", "quality", "gameplay_review", "art_review", "system_review"}
VIEWS = {
    "art": ("purpose", "look", "open"), "environment": ("look", "return", "open"),
    "animation": ("look", "play"), "audio": ("purpose", "look", "return"),
    "story": ("purpose", "return", "open"), "world": ("purpose", "return"),
    "composition": ("purpose", "look", "return"), "challenge": ("play", "return", "open"),
    "player": ("play",), "engineer": ("play", "open"), "level": ("purpose", "play", "return", "open"),
    "enemy": ("play", "look", "open"), "encounter": ("play", "return", "open")
}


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


def validate(data, geo):
    record, direction, rooms, stock = (data[k] for k in FILES)
    require(record['region'] == 'P' and record['bundle'] == V45, '请复核锁包')
    fields(record, 'version style')
    trace(record['style'])
    cards = index(rooms)
    port_ids = {r['id'] for r in geo['external']}
    require(cards.keys() == index(geo['rooms']).keys() == duties().keys(), '房卡与实形未对齐')
    assets = index(stock)
    for card in rooms:
        fields(card, 'type purpose play look return open')
        require(isinstance(card['seeds'], list) and set(card['seeds']) <= assets.keys(),
                f"{card['id']} 有未知候选")
    for row in stock:
        fields(row, 'name fact advice source')
        trace(row['source'])
        require(row['group'] in ('生物','机关','环境','美术') and
                row['status'] in ('在用','库内','试作','基准'), '盘点分组或状态错误')
        require(isinstance(row['rooms'], list) and set(row['rooms']) <= cards.keys(), row['id'])
    for entry in record['continuity']:
        fields(entry, 'basis hold test source')
        trace(entry['source'])
        require(entry['rooms'] and set(entry['rooms']) <= cards.keys(), '交接范围无效')
    fields(direction, 'title lead identity')
    for section in ('sections', 'arcs', 'questions', 'routes'):
        require(isinstance(direction[section], list) and direction[section], section)
        for row in direction[section]:
            fields(row, 'title body')
            if section in ('sections', 'arcs'):
                require(isinstance(row['rooms'],list) and set(row['rooms']) <= cards.keys(), section)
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
    sha = digest({**data, 'record':dict(record, decision=None), 'duties': {i:r['hard'] for i,r in duties().items()},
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
                next='复核后续授权' if accepted else '停在 M8.4，等用户决定',
                construction=False)


def packet(data, geo, role, room=None, phase='resume'):
    require(phase in ('ideation','blind','resume','merge','review','production'), '未知阶段')
    require(role in roles(), '未知角色')
    # This stream never supplies an anonymous author, a first look or independent play review.
    if role in ISOLATED or phase in ('ideation', 'blind'):
        return {}
    cards = index(data['rooms'])
    if room:
        require(room in cards, '超出本区域')
    out = summary(data, validate(data, geo))
    director = data['direction']
    record = data['record']
    if role == 'coordinator':
        return out
    if role == 'global_director':
        return dict(out, identity=director['identity'], decisions=director['questions'], style=record['style'])
    planning = role in ('region_director', 'region_review', 'curator')
    if not planning and not record['decision']:
        return out
    if not room:
        require(planning, '须指定单房，禁止跨房灌入')
        return dict(out, identity=director['identity'], style=record['style'],
                    continuity=record['continuity'], issues=director['questions'],
                    rooms=[{key:r[key] for key in ('id','type','purpose')} for r in cards.values()],
                    routes=[{'title':s['title'],'path':s['path']} for s in director['routes']])
    r = cards[room]
    near = {e['a'] if room==e['b'] else e['b'] for e in geo['doors'] if room in (e['a'],e['b'])}
    out.update(room=room, hard=duties()[room]['hard'],
               hold=[a for a in record['continuity'] if room in a['rooms']],
               identity=director['lead'], style=record['style'])
    if role in ('director','world','region_director','region_review','curator','integration','level'):
        out['ports'] = [{k:v for k,v in e.items() if k not in ('p','unlock_flag')} for e in geo['doors']
                        if room in (e['a'], e['b'])]
        out['neighbors'] = {n:cards[n]['purpose'] for n in sorted(near & cards.keys())}
    keys = VIEWS.get(role, ('purpose','play','look','return','open'))
    out['proposal'] = {k:r[k] for k in ('type', *keys)}
    out['arcs'] = [a for a in director['arcs'] if room in a['rooms']]
    allowed = {'enemy':{'生物'}, 'engineer':{'机关'}, 'audio':{'环境'},
               'environment':{'美术','环境'}, 'player':set(), 'story':set(), 'world':set()}
    out['options'] = [a for a in data['inventory'] if a['id'] in r['seeds']
                      and (role not in allowed or a['group'] in allowed[role])]
    return out


def changes(old, new, geo):
    """Route only affected consumers. Handle references removed by an edit as well."""
    dirty = set()
    for key in ('rooms','inventory'):
        before, after = index(old[key]), index(new[key])
        edited = {i for i in before.keys()|after.keys() if before.get(i)!=after.get(i)}
        if key=='rooms':
            dirty |= edited
        else:
            for d in (old,new):
                dirty.update(r['id'] for r in d['rooms'] if edited.intersection(r['seeds']))
                for asset in d[key]:
                    if asset['id'] in edited:
                        dirty.update(asset['rooms'])
    if any(old['record'][k] != new['record'][k] for k in ('style', 'bundle')):
        dirty.update(index(new['rooms']))
    for k in ('lead','identity'):
        if old['direction'][k] != new['direction'][k]:
            dirty.update(index(new['rooms']))
    for key in ('arcs','sections','routes','continuity'):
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


def dataset(directory=DATA):
    return {k:read(directory / (k+'.json')) for k in FILES}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command',required=True)
    for command in ('check','status'):
        sub.add_parser(command)
    p = sub.add_parser('packet')
    p.add_argument('role',choices=roles())
    p.add_argument('--room')
    p.add_argument('--phase',choices=('resume','merge','ideation','blind'), default='resume')
    sub.add_parser('impact').add_argument('old',type=Path,help='上一版四份 JSON 所在目录')
    args = parser.parse_args()
    try:
        data, geo = dataset(), world()
        sig = validate(data, geo)
        result = summary(data, sig)
        if args.command == 'check':
            result.update(rooms=len(data['rooms']), doors=len(geo['doors']),
                          routes=len(data['direction']['routes']), inventory=len(data['inventory']))
        elif args.command == 'packet':
            result = packet(data,geo,args.role,args.room,args.phase)
        elif args.command == 'impact':
            result = changes(dataset(args.old),data,geo)
        print(json.dumps(result,ensure_ascii=False,indent=2))
    except (KeyError,TypeError,ValueError,OSError) as exc:
        parser.error(str(exc))


if __name__ == '__main__':
    main()

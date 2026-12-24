"""Post-selection only. Freeze physical neighbours with the playable build."""
import json
from pathlib import Path
import re

from dispatch import hashes, local, require, string
from room_review.production_sources import World, rel


def plains_sources(world, participants):
    from room_play import catalog
    docs = catalog.documents()
    code = local(str(catalog.STAGE / 'source.gd')).read_text(encoding='utf-8')
    start = re.search(r'(?m)^const EDGES\s*:?=\s*', code)
    require(start, '缺正式房源的 EDGES 门表')
    edges, _ = json.JSONDecoder(object_pairs_hook=catalog.unique).raw_decode(code[start.end():])
    sources, entries = {}, {}
    for key in participants & (docs.keys() | edges.keys()):
        require(key in docs, key + ' 缺本版房源')
        doc = docs[key]
        locked = {d['id'] for d in world.rooms[key]['authoring']['construction']['doors']
                  if d['kind'] == 'physical'}
        if 'room_id' in doc:
            require(key not in edges and locked <= doc['exits'].keys(), key + ' 原版门表与锁包不符')
        else:
            gates = [gate[0] for group in ('wells', 'sides') for gate in doc[group]]
            mapping = edges.get(key, {})
            require(len(gates) == len(locked) and set(gates) == locked == mapping.keys()
                    and set(mapping.values()) <= doc['entrance'].keys(), key + ' 的 EDGES、实门与锁包不符')
            entries[key] = mapping
        sources[key] = str(catalog.source(doc))
    return sources, entries


def interfaces(room):
    world = World()
    spec = world.rooms[room]
    doors = {d['id']: d['other_room'] for d in spec['authoring']['construction']['doors']
             if d['kind'] == 'physical'}
    # The older campaign has authored bindings even for unbuilt plains rooms.
    # Only participants in the current host count as neighbours.
    if spec['region'] == 'P':
        sources, entries = plains_sources(world, {room, *doors.values()})
    else:
        entries = {}
        sources = {key: rel(world.document_path(key)) for key in {room, *doors.values()}
                   if world.bindings['rooms'].get(key, {}).get('status') == 'authored'}
    connected = {edge: key for edge, key in doors.items() if key in sources}
    pending = {edge: key for edge, key in doors.items() if key not in sources}
    inputs = [sources[k] for k in {room, *connected.values()} if k in sources]
    # Freeze the trial stage that builds receiving surfaces from locked world documents.
    if spec['region'] == 'P':
        from room_play import catalog
        inputs.extend(str(catalog.assembly(key)) for key in sources.keys() & catalog.STAGED.keys())
    return dict(connected=connected, pending=pending, entries=entries, sources=hashes(inputs))


def verdict(build, entry, scope):
    if build.get('interfaces', scope) != scope:
        return 'stale'
    report = entry.get('production')
    if not report:
        return 'pending'
    if (entry['interfaces'] != scope or report['reviewer'].strip().casefold()
            != build['reviews']['art_review']['reviewer'].strip().casefold()):
        return 'stale'
    return report['verdict']


def validate(row, build, scope):
    art = build['reviews'].get('art_review')
    require(art and build['first'] and string(row['reviewer'], '美术独审').strip().casefold()
            == art['reviewer'].strip().casefold(), '先封存首遇，由本版美术独审补交制前核验')
    require(row['verdict'] in ('pass', 'rework') and row['basis'] in ('play', 'realtime'),
            '须实操或原速核验并裁决')
    if row['verdict'] == 'rework':
        string(row['conflict'], '须暂停复盘的冲突和定位')
        return {}
    require(art['verdict'] == 'pass' and build.get('interfaces', scope) == scope,
            '美术未通过或接缝房源已变，请退回重验')
    require(row['pending'] == scope['pending'], '逐门保留未制作邻房的待验接口')
    require(isinstance(row['seams'], dict) and row['seams'].keys() == scope['connected'].keys(),
            '须逐门核验已接邻房，不得冒签未接门')
    # Reports may cite the sealed main film or additional same-build seam footage.
    extra = set()
    seen = set()

    def observe(item, fields):
        require(isinstance(item, dict), '缺少观察记录')
        notes = tuple(string(item.get(key), key).strip() for key in fields)
        require(notes not in seen, '请分别记录实测观察')
        seen.add(notes)
        string(item.get('segment'), '录像时码或实走区间')
        video = string(item.get('video'), '跟随机位录像')
        if video != build['evidence'][1]:
            signatures = {'.mp4': (4, b'ftyp'), '.webm': (0, b'\x1aE\xdf\xa3'), '.ogv': (0, b'OggS')}
            suffix = Path(video).suffix.lower()
            require(suffix in signatures, '请提供原速录像')
            start, magic = signatures[suffix]
            with local(video).open('rb') as stream:
                require(stream.read(12)[start:].startswith(magic), '缺少可核对的录像')
            extra.add(video)

    observe(row['art'], ('silhouette', 'depth', 'motion', 'feedback'))
    for edge, pair in row['seams'].items():
        require(isinstance(pair, dict) and set(pair) == {'out', 'back'}, edge + ' 须核验双向')
        for run in pair.values():
            observe(run, ('passage', 'offset', 'landing', 'readability'))
            trace = string(run.get('trace'), '同版过门日志')
            require(Path(trace).suffix.lower() in ('.csv', '.json', '.jsonl', '.txt', '.log'), '请提供过门日志')
            extra.add(trace)
    return hashes(extra)

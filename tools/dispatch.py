"""Single-writer work queue for Codex. Only the parent calls this CLI."""
import argparse
from contextlib import contextmanager
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import tempfile

from work_roles import route
from work_knowledge import select

ROOT = Path(__file__).resolve().parents[1]
WORK = 'docs/project/worklines'
REWARD_RULES = 'docs/project/rewards.md'
PACKETS = 'build/dispatch-packets'
# Only production authors and directors can continue. The first scope is the default.
SCOPES = {'global_director': ('global',), 'region_director': ('region',), 'director': ('room',),
          'art': ('global', 'region', 'room'),
          'level': ('room',), 'environment': ('room',)}
ENGINEERING = {'engineer', 'integration', 'world'}
MEDIA = {'.png', '.jpg', '.webp', '.mp4', '.webm', '.ogg', '.wav', '.txt'}


def require(ok, why):
    if not ok:
        raise ValueError(why)


def string(value, label):
    require(isinstance(value, str) and value.strip(), f'{label} 需要非空文本')
    return value


def encode(obj):
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, indent=2)


def load(path):
    def unique(pairs):
        require(len(dict(pairs)) == len(pairs), 'JSON 键重复')
        return dict(pairs)
    return json.loads(path.read_text(encoding='utf-8'), object_pairs_hook=unique)


def local(name):
    path = Path(string(name, '文件'))
    require(not path.is_absolute() and '..' not in path.parts and path.as_posix() == name
            and path.parts and not any(p.startswith('.') and p != '.agents' for p in path.parts),
            f'需要仓库相对文件路径 {name}')
    full = ROOT / path
    require(full.resolve() == full and not full.is_dir(), f'拒绝目录或符号链接 {name}')
    return full


def hashes(files):
    result = {}
    for name in files:
        path = local(name)
        require(path.is_file() and path.stat().st_size, f'缺少非空文件 {name}')
        with path.open('rb') as f:
            result[name] = hashlib.file_digest(f, 'sha256').hexdigest()
    return result


def room_check(t):
    # Generic room jobs cannot double as first drafts, a vote, or a back door to prior work.
    return ('room' in t and 'selection' not in t and t['role'] not in ENGINEERING
            and t.get('phase') != 'ideation')


def first_view(t):
    return ('room' in t or t.get('phase') == 'ideation' or t.get('m8')
            or (t['review']['mode'] == 'blind' and ('region' in t or
                any(Path(name).suffix.lower() != '.txt' for name in t.get('write', ()))))
            or t['review'].get('role') == 'region_review')


def validate(plan, board):
    require(isinstance(plan, dict) and set(plan) == {'goal', 'tasks'}, '需要 goal 和 tasks')
    string(plan['goal'], 'goal')
    tasks = plan['tasks']
    require(isinstance(tasks, dict) and tasks, '没有子任务')
    writes = {}
    for name, t in tasks.items():
        require(re.fullmatch(r'[a-z][a-z0-9_-]{0,47}', name), f'非法任务名 {name}')
        require(isinstance(t, dict) and set(t) <= {
            'role', 'brief', 'accept', 'rules', 'free', 'needs', 'room', 'read', 'write', 'review',
            'region', 'phase', 'skill', 'selection', 'scope', 'rewards', 'm8'
        }, f'{name} 任务字段错误')
        for key in ('role', 'brief', 'accept', 'free'):
            string(t.get(key), key)
        if 'room' in t:
            string(t['room'], 'room')
        # Normalize legacy director scopes before routing, hashing and checking resumptions.
        interview = t['role'] == 'director' and t.get('skill') == 'design-grill'
        if t['role'] == 'director' and not interview:
            scope = t.get('scope', 'region' if 'region' in t and 'room' not in t else 'room')
            if scope in ('region', 'global'):
                t['role'] = scope + '_director'
                if t.get('skill') == 'region-creative-director':
                    del t['skill']
        require(t['role'] not in ('coordinator', 'blind', 'ideation', 'system_review', 'region_review'),
                '保留角色请走专用入口')
        route(t['role'], t.get('skill'))
        if 'region' in t:
            string(t['region'], 'region')
        phase = t.get('phase', 'production')
        require(phase in ('ideation', 'merge', 'production', 'resume', 'review', 'maintenance'), '未知阶段')
        if phase == 'maintenance':
            require(t['role'] in ENGINEERING and 'room' in t and 'selection' not in t,
                    '维护需由工程或世界角色绑定在用房源')
        require(isinstance(t.get('m8', False), bool), 'm8 需要布尔值')
        if t.get('m8'):
            require(phase not in ('ideation', 'review') and not interview, '首稿、独审或访谈不加载区域方案')
            require(t.get('region', 'P') == 'P' and ('room' in t or t.get('region') == 'P'
                    and t['role'] in ('global_director', 'region_director', 'curator')),
                    'M8 须指定平原区域或单房')
        if t['role'] == 'region_director':
            require('room' in t or t.get('region') not in (None, '*'), '区域总监需指定本区或房间')
        if 'scope' in t:
            scope = t['scope']
            allowed = ('room', 'region', 'global') if interview else SCOPES.get(t['role'], ())
            require(phase not in ('review', 'ideation') and scope in allowed,
                    '此阶段或角色不能沿用该范围')
            require(scope == 'global' or 'room' in t or scope == 'region' and 'region' in t,
                    '缺少延续所需的房间或区域')
        if phase == 'ideation':
            require(t['role'] == 'art' and not t.get('read') and not t.get('selection')
                    and not t.get('needs'), '整房首轮走 prepare，美术首轮只给游戏身份与匿名硬条件')
        if 'selection' in t:
            require(local(t['selection']).name == 'group.json' and 'room' in t, '入选稿应绑定房间和 group.json')
        review = t.get('review')
        require(isinstance(review, dict) and set(review) <= {'mode', 'brief', 'read', 'role'}
                and review.get('mode') in ('blind', 'peer'), f'{name} 需要 blind 或 peer 审核')
        string(review.get('brief'), 'review.brief')
        reviewer = review.get('role', 'quality')
        require(reviewer != 'system_review' or phase != 'ideation', '首轮构思不派系统整合审查')
        require(reviewer != 'region_review' or phase != 'ideation', '首轮构思不派区域独审')
        require(reviewer in ('quality', 'gameplay_review', 'art_review', 'system_review', 'region_review')
                and (review['mode'] == 'peer' or 'role' not in review), '非法审核角色')
        for obj, key in [(t, 'read'), (t, 'write'), (t, 'rules'), (t, 'needs'), (review, 'read')]:
            items = obj.setdefault(key, [])
            require(isinstance(items, list), f'{key} 需要列表')
            for value in items:
                string(value, key)
                if key in ('read', 'write'):
                    require(local(value) != board, '不能分发或修改调度文件')
                    require(not value.startswith(PACKETS + '/'), '派工缓存不能作为任务输入或产物')
            require(len(set(items)) == len(items), f'{name} 重复的 {key}')
        require(isinstance(t.get('rewards', False), bool), 'rewards 需要布尔值')
        if t.get('rewards'):
            require(phase != 'ideation', '匿名首轮只发创作入口里的奖励边界')
            # A declared input participates in the normal hash and stale checks.
            for reader in ([t, review] if review['mode'] == 'peer' else [t]):
                if REWARD_RULES not in reader['read']:
                    reader['read'].append(REWARD_RULES)
        require(t['write'] and not set(t['write']).intersection(t['read']), f'{name} 需独立写集')
        if phase == 'ideation':
            require(all(p.startswith('build/') for p in t['write']), '首轮只能交临时草稿')
        for filename in t['write']:
            require(filename not in writes, f'每份交付物只允许一位作者 {filename}')
            writes[filename] = name
        if review['mode'] == 'blind':
            require(set(review['read']) == set(t['write']), '盲审应单独交付当次玩家材料，源码另交同行核验')
            require(review['read'] and all(p.startswith('build/') and Path(p).suffix.lower() in MEDIA
                                          for p in review['read']), '盲审只接受 build 下脱敏的玩家材料')
    ancestors = {}
    while len(ancestors) < len(tasks):
        ready = [n for n, t in tasks.items() if n not in ancestors and set(t['needs']) <= ancestors.keys()]
        require(ready, f'未知依赖或循环 {sorted(tasks.keys() - ancestors.keys())}')
        for n in ready:
            deps = set(tasks[n]['needs'])
            ancestors[n] = deps.union(*(ancestors[d] for d in deps))
    for name, t in tasks.items():
        for p in t['read'] + t['review']['read']:
            require(p not in writes or writes[p] in ancestors[name] | {name},
                    f'{name} 读取了无依赖的并行产物 {p}')
    return ancestors


def split(data, name, fragment, board):
    """Add prerequisites; the original task keeps its contract and integrates them."""
    tasks = data["plan"]["tasks"]
    require(name in tasks and data["records"].get(name, {}).get('state', 'ready') in ('ready', 'rework'),
            "仅拆解待制作或返工任务，已派发先回收")
    require(isinstance(fragment, dict) and fragment and tasks.keys().isdisjoint(fragment),
            "需要一组新任务，名称不能重复")
    base = tasks[name]
    for child in fragment.values():
        require(isinstance(child, dict) and isinstance(child.get("needs", []), list), "子任务格式错误")
        child["needs"] = list(dict.fromkeys(base["needs"] + child.get("needs", [])))
    base["needs"].extend(fragment)
    tasks.update(fragment)
    for child in fragment.values():
        for path in child.get('write', []):
            if path not in base['read']:
                base['read'].append(path)
    ancestors = validate(data["plan"], board)
    data["events"].append(dict(task=name, action="split", children=list(fragment)))
    return status(data, ancestors)


def context(role, phase, region, skill=None):
    knowledge = select(role, 'production' if phase == 'maintenance' else phase, region)
    if region == 'P':
        # Keep explicit archival queries available, never push former solutions into a new brief.
        knowledge = [row for row in knowledge if row.get('category') not in ('experience', 'visual')]
    return {'route': route(role, skill), 'knowledge': knowledge}


def instructions(ctx):
    return {'只读入口': ctx['route']['read'], '建议上下文预算': ctx['route']['budget'],
            '已确认摘要': [item['summary'] for item in ctx['knowledge']]}


def check_materials(files):
    # Group files, even selected.json, must pass through selected() below.
    for parent in {p for name in files for p in Path(name).parents}:
        manifest = ROOT / parent / 'group.json'
        if not manifest.is_file() or manifest.is_symlink():
            continue
        state = load(manifest)
        if isinstance(state, dict) and (state.get('format') == 'concept'
                                        or {'room', 'facts', 'codes'} <= state.keys()):
            raise ValueError(f'选稿组内材料不能直接读取，请通过 selection 绑定 {parent}/group.json')


def check_access(t):
    files = t['read'] + t['review'].get('read', []) + t.get('write', [])
    require(not any(Path(name).name == 'candidates-84.zip' for name in files),
            '旧候选档不可直接投递')
    if t.get('phase') == 'maintenance':
        from room_review.production_sources import World, rel
        world = World()
        binding = world.bindings['rooms'].get(t.get('room'), {})
        require(t['role'] in ENGINEERING and binding.get('status') == 'authored',
                '维护需工程或世界角色与有效房源')
        document = rel(world.document_path(t['room']))
        require(document in t['read'] + t['write'], '维护需声明已绑定本房的实际文档')
        files = [name for name in files if name != document]
    if room_check(t):
        require(not t['read'] and not t.get('rewards') and
                (not t.get('needs') or t['role'] in ('region_director', 'global_director')),
                '选定前不接受自带材料、依赖产物或奖励表，请使用匿名入口')
    if t['role'] in ENGINEERING and 'room' not in t:
        return
    if 'selection' not in t:
        for name in files:
            require(not name.startswith(('tools/m8/data/', 'tools/m69/data/', 'docs/project/knowledge/',
                                         'docs/project/worklines/plains_m8/', 'docs/project/worklines/plains_m69/',
                                         'docs/project/worklines/room_rebuild/rooms/', 'production/rooms/world/',
                                         'production/config/imported_world/')),
                    '区域资料与旧房源不可直接投递，请走角色投影、选稿或在用房源维护')


def inputs(t):
    check_access(t)
    check_materials(t['read'] + t['review'].get('read', []) + t.get('write', []))
    info = {'task': t, 'files': hashes(t['read'])}
    region = t.get('region')
    if 'room' in t:
        from work_room import room_facts
        info['facts'] = room_facts(t['room'])
        actual = info['facts']['plan']['region']
        require(region in (None, actual), '区域与锁包不一致')
        region = actual
    elif t.get('phase') == 'ideation':
        from work_room import scale_facts
        scale = scale_facts()
        info['scale'] = {key: scale[key] for key in ('viewport', 'view_world', 'collision')}
    if 'selection' in t:
        from work_selection import selected
        try:
            from work_spatial import handoff
            manifest = local(t['selection'])
            path, signature = selected(manifest, t['room'])
            info.update(handoff(manifest))
        except (KeyError, TypeError) as exc:
            raise ValueError('选稿记录损坏，请核对 selection') from exc
        info.update(winner=path.relative_to(ROOT).as_posix(), decision=signature)
    r = t['review']
    reviewer = 'blind' if r['mode'] == 'blind' else r.get('role', 'quality')
    phase = t.get('phase', 'production')
    info['worker'] = context(t['role'], 'selection' if room_check(t) else phase, region, t.get('skill'))
    info['reviewer'] = context(reviewer, 'review', region)
    if first_view(t):
        # Expire receipts from before isolation, even if the underlying room did not change.
        info['isolation'] = 'M8.4R'
    if t.get('m8'):
        require(region == 'P', 'M8 限风铃平原')
        from m8 import region as plains
        try:
            # Hash both views, but only release a peer comparison after the initial report.
            data, world = plains.dataset(), plains.world()
            released = 'winner' in info or phase == 'maintenance'
            info['m8'] = plains.packet(data, world, t['role'], t.get('room'),
                                       phase if released else 'resume')
            if reviewer == 'region_review':
                if not t.get('room'):
                    from m8.facts import facts
                    info['regional_baseline'] = '\n'.join(facts())
                info['comparison'] = plains.packet(data, world, reviewer, t.get('room'), 'merge')
        except (KeyError, TypeError, IndexError) as exc:
            raise ValueError('M8 资料失效，请复核区域来源') from exc
    return info


def digest(obj):
    return hashlib.sha256(encode(obj).encode()).hexdigest()


def packet(t, info, review=False, issues=(), *, media=(), reveal=False):
    # Construct by inclusion. Never pass the board, author report or history.
    if review:
        r = t['review']
        guide = instructions(info['reviewer'])
        if first_view(t) and not reveal:
            guide.pop('已确认摘要')
            if 'regional_baseline' in info:
                return ('只按锁包条件独立推演，记录最需要复核的来向、状态与理由。禁止查找提案或历史。\n'
                        + encode({**guide, '锁包事实': info['regional_baseline']}))
            return ('独立初读。只看所列脱敏材料，按看到的顺序记录第一反应和依据。'
                    '无可观察材料时标明缺口，不推断、不代签。禁止查找原件或历史。\n'
                    + encode({**guide, '可见材料': list(media)}))
        if r['mode'] == 'blind':
            return ('独立首次观察。只看以下玩家材料，不查源码、工作线、攻略或任务记录。'
                    '记录看到什么、会如何行动、在哪犹豫以及可定位的依据。说明观察局限。\n'
                    + encode({**guide, '问题': r['brief'], '可见材料': r['read']}))
        if reveal and info.get('comparison'):
            guide['区域对照'] = info['comparison']
        return ('独立审核，只读列出的文件。实际核验产物，报告位置、现象、影响和复测方法，'
                '区分已验证、判断和未验证。\n' +
                encode({**guide, '问题': r['brief'], '验收': t['accept'], '约束': t['rules'],
                        '交付物': t['write'], '参考': r['read'],
                        '复测': [i['retest'] for i in issues]}))
    if t.get('phase') == 'ideation':
        from work_ideation import IDENTITY, anonymous_facts
        entry = info['worker']['route']
        data = {'只读入口': entry['read'], '建议上下文预算': entry['budget'], '游戏身份': IDENTITY,
                '任务': '独立探索视觉方向。自定题材、构图与光色，确保角色、落脚点和危险轮廓清晰。'
                        '只读指定的两个入口，不查原房、历史、旧图、其他任务或候选。',
                '交付': '仅回复匿名无字小稿，另附角色比例、需保护的视觉关系和待验证问题。'
                        '由调度者落盘，不读写其他文件、不提交、不再委派。'}
        if 'facts' in info:
            data['房间事实'] = anonymous_facts(info['facts'])
            data['画面尺寸'] = info['facts']['scale']['viewport']
        else:
            scale = info['scale']
            data['画面尺寸（像素）'] = scale['viewport']
            data['视野尺寸（世界单位）'] = scale['view_world']
            data['角色碰撞占位（世界单位，非成图尺寸）'] = scale['collision']
        return encode(data)
    data = {**instructions(info['worker']), '角色': t['role'], '任务': t['brief'], '必须遵守': t['rules'], '自主决定': t['free'],
            '验收': t['accept'], '按需读取': t['read'], '仅可写入': t['write']}
    key = session_key(t, info)
    if key:
        data['职责范围'] = {'global': '全局', 'region': '区域', 'room': '房间'}[key[1]]
        if key[1] != 'global':
            data['职责范围'] += ' ' + key[2]
    if info.get('m8'):
        data['区域交接'] = info['m8']
    if 'winner' in info:
        data['唯一入选稿'] = info['winner']
        if 'drawing' in info:
            data['入选图'] = info['drawing']
        if info.get('intent'):
            data['房间意图'] = info['intent']
        if info.get('duties'):
            data['硬职责'] = info['duties']
    if 'facts' in info:
        if 'winner' in info or t.get('phase') == 'maintenance':
            data['房间事实'] = info['facts']
        elif 'scale' in info['facts']:
            from work_ideation import anonymous_facts
            data['硬条件'] = anonymous_facts(info['facts'])
            if t['role'] in ENGINEERING or t['role'] == 'level':
                data['接口编号'] = [door['id'] for door in info['facts']['plan']['doors']
                                  if re.fullmatch(r'd[0-9]+', door['id'])]
    if room_check(t):
        keys = ('只读入口', '建议上下文预算', '角色', '职责范围', '区域交接', '硬条件', '接口编号')
        data = {k: data[k] for k in keys if k in data}
        data['任务'] = '仅核对必要硬条件，缺口交调度。首稿与初选走专用匿名入口。只回复，不读写其他文件。'
        if issues and t['review']['mode'] == 'blind':
            data['待修复'] = issues
        return encode(data)
    if issues:
        data['待修复'] = issues
    return ('只执行本子任务。已有写集文件可读。缺必要信息请列出缺口及用途。'
            '自行检查并回报证据与局限，不提交、不再委派。\n' + encode(data))


def session_key(t, info):
    scopes = SCOPES.get(t['role'])
    # Legacy interviews can be reset or reissued, never resumed as a director.
    if not scopes or t.get('phase') in ('review', 'ideation') or t.get('skill') == 'design-grill':
        return None
    scope = t.get('scope', scopes[0])
    region = info.get('facts', {}).get('plan', {}).get('region', t.get('region'))
    target = {'global': '*', 'region': region, 'room': t.get('room')}[scope]
    if target and (scope == 'global' or target != '*'):
        # A matching role and scope alone cannot erase knowledge acquired on a previous job.
        if 'decision' in info:
            access = ['selected', info['decision']]
        elif t['role'] in ('region_director', 'global_director'):
            access = 'planning'
        else:
            access = 'check' if room_check(t) else 'regular'
        return [t['role'], scope, target, digest([access, info.get('m8')])]


def prior_author(data, key, view):
    """Only the latest matching submission can establish continuity."""
    if not key:
        return None
    for event in reversed(data['events']):
        if event.get('session') != key or event['action'] != 'submit':
            continue
        if view['states'][event['task']] in ('waiting', 'stale', 'blocked'):
            return None
        actor = event['actor']
        if any('token' in rec and (rec['actor'] == actor or rec.get('session') == key)
               for rec in data['records'].values()):
            return None
        source = data['plan']['tasks'][event['task']]
        info = inputs(source)
        if (session_key(source, info) == key and event['input'] == digest(info)
                and event['output'] == digest(hashes(source['write']))):
            return actor
        break
    return None


def snapshot(t):
    return hashes(t['write'] + t['review']['read'])


def first_media(t, frozen):
    # Never reveal a source basename, authorship, sidecar, or text report during first look.
    # The capture team still verifies the image/audio itself before submitting.
    paths = {}
    for name in t['write']:
        ext = Path(name).suffix.lower()
        if not name.startswith('build/') or ext not in MEDIA or ext == '.txt':
            continue
        dest = local(f'{PACKETS}/{secrets.token_hex(16)}{ext}')
        dest.parent.mkdir(parents=True, exist_ok=True)
        with local(name).open('rb') as source, dest.open('xb') as output:
            shutil.copyfileobj(source, output)
        paths[dest.relative_to(ROOT).as_posix()] = frozen[name]
    require(hashes(paths) == paths, '初读副本与封存版本不符')
    return paths


def fresh(t, rec):
    if rec['state'] in ('blocked', 'rework', 'ready'):
        return True
    try:
        return (rec['input'] == digest(inputs(t))
                and ('frozen' not in rec or snapshot(t) == rec['frozen'])
                and ('media' not in rec or hashes(rec['media']) == rec['media']))
    except (OSError, ValueError):
        return False


def status(data, ancestors):
    records = data['records']
    steps = {}
    for name, deps in ancestors.items():
        t = data['plan']['tasks'][name]
        rec = records.get(name)
        if any(steps[n] != 'approved' for n in deps):
            steps[name] = 'waiting'
        elif not rec:
            steps[name] = 'ready'
        elif not fresh(t, rec):
            steps[name] = 'stale'
        else:
            steps[name] = rec['state']
    actions = {'ready': 'start', 'rework': 'start', 'submitted': 'review', 'stale': 'reset'}
    todo = [f'{actions[s]} {n}' for n, s in steps.items() if s in actions]
    complete = all(s == 'approved' for s in steps.values())
    if complete and not data.get('integration'):
        todo.append('finish')
    return {'goal': data['plan']['goal'], 'states': steps, 'next': todo,
            'active': {n: r['actor'] for n, r in records.items() if 'token' in r},
            'blocked': {n: r['reason'] for n, r in records.items() if r['state'] == 'blocked'},
            'integrated': complete and bool(data.get('integration'))}


def replace_art_paths(data, name, actor):
    tasks = data['plan']['tasks']
    files = tasks[name]['write']
    paths = {p: str(Path(p).parent / actor / Path(p).name) for p in files}
    occupied = {p for t in tasks.values() for p in t['write'] + t['read'] + t['review']['read']}
    require(all(new not in occupied and not local(new).exists() for new in paths.values()),
            '新一轮草稿路径已占用，请更换派工名')
    files[:] = [paths[p] for p in files]
    for t in tasks.values():
        for owner in (t, t['review']):
            owner['read'] = [paths.get(p, p) for p in owner['read']]
    data['events'].append(dict(task=name, action='new_round', paths=paths))


def update(data, args, ancestors):
    cmd = args.command
    view = status(data, ancestors)
    if cmd == 'finish':
        require('finish' in view['next'], '必须先独立通过全部当前产物，且不能重复结案')
        data['integration'] = string(args.evidence, '整合证据')
        return status(data, ancestors)
    name = args.id
    require(name in ancestors, f'没有任务 {name}')
    tasks = data['plan']['tasks']
    t = tasks[name]
    records = data['records']
    rec = records.get(name, {})
    step = view['states'][name]
    if cmd in ('block', 'reset'):
        # Never let recovery erase outstanding findings or let a late reply win.
        reason = string(args.reason, '原因')
        affected = [n for n, deps in ancestors.items() if n == name or name in deps]
        for n in affected:
            old = records.pop(n, {})
            if old:
                pending = {k: old[k] for k in ('issues', 'baseline') if old.get(k)}
                if old['state'] == 'blocked' and n != name:
                    records[n] = old
                else:
                    records[n] = dict(state='rework' if 'issues' in pending else 'ready', **pending)
        data.pop('integration', None)
        data['events'].append(dict(task=name, action=cmd, reason=reason, affected=affected))
        if cmd == 'block':
            records.setdefault(name, {}).update(state='blocked', reason=reason)
        return status(data, ancestors)
    if cmd in ('start', 'review'):
        review = cmd == 'review'
        require(f'{cmd} {name}' in view['next'], f'{name} 当前 {step}，不能 {cmd}')
        actor = string(args.actor, 'Agent 的 task_name')
        resume = getattr(args, 'resume', False)
        require(re.fullmatch('[a-z0-9_]+', actor) and (actor in data['agents']) == resume,
                '默认需新的独立 Agent 名称，延续须明确指定本队列原作者')
        art_round = not review and t.get('phase') == 'ideation'
        if art_round:
            if any(local(p).exists() for p in t['write']):
                require(step == 'rework' or rec, '美术首轮须用空白路径')
                replace_art_paths(data, name, actor)
        if art_round or (review and first_view(t)):
            # Keep the requested name private, including when it identifies a room.
            data['agents'].append(actor)
            actor = ('art_' if art_round else 'observer_') + secrets.token_hex(8)
            require(actor not in data['agents'], '匿名派工名冲突，请重试')
        info = inputs(t)
        key = None if review else session_key(t, info)
        if resume:
            require(actor == prior_author(data, key, view), '人员冲突、超出延续范围或原版过期，请新开')
        if not review:
            existing = [p for p in t['write'] if local(p).is_file() and local(p).stat().st_size]
            rec['baseline'] = digest(hashes(existing))
            records[name] = rec
            rec['input'] = digest(info)
        rec.update(state='reviewing' if review else 'working', actor=actor, token=secrets.token_hex(12))
        if key:
            rec['session'] = key
        else:
            rec.pop('session', None)
        if not resume:
            data['agents'].append(actor)
        if review and first_view(t):
            rec['media'] = {} if 'regional_baseline' in info else first_media(t, rec['frozen'])
        body = packet(t, info, review, rec.get('issues', []), media=rec.get('media', ()))
        report = '' if art_round else '回复限300字，列状态、位置、证据、风险、下一步。'
        job = dict(target=actor) if resume else dict(task_name=actor, fork_turns='none')
        return dict(**job, token=rec['token'],
                    message=f"根目录 {ROOT}。{report}原样附回执 {rec['token']}。{body}")
    require(step == ('working' if cmd == 'submit' else 'reviewing')
            and rec.get('token') == args.token, f'{name} 状态为 {step}，拒绝过期或错误的回执')
    event = dict(task=name, actor=rec['actor'], action=cmd, input=rec['input'])
    if cmd == 'reveal':
        require(first_view(t) and t['review']['mode'] == 'peer' and 'first' not in rec,
                '只允许独立同行封存初读后取一次对照，盲审不能揭示')
        first = string(args.evidence, '初读证据')
        require(len(first) <= 300, '初读回执过长')
        rec['first'] = first
        data['events'].append(dict(event, output=rec['output'], evidence=first))
        body = packet(t, inputs(t), True, rec.get('issues', []), reveal=True)
        return dict(target=rec['actor'], token=rec['token'],
                    message=f"仅供初读后的同版复核。原样附回执 {rec['token']}。{body}")
    if cmd == 'submit':
        if 'session' in rec:
            event['session'] = rec['session']
        frozen = snapshot(t)
        output = digest({p: frozen[p] for p in t['write']})
        require(output != rec['baseline'], '交付物与派工前相同')
        rejected = {e['output'] for e in data['events'] if e['action'] == 'reject'
                    and e['task'] == name}
        require(output not in rejected, '该任务不能原样重交曾退回的版本')
        rec.update(state='submitted', frozen=frozen, output=output)
    elif cmd == 'reject':
        issue = {key: string(getattr(args, key), key) for key in ('finding', 'impact', 'retest')}
        event['issue'] = issue
        rec.setdefault('issues', []).append(issue)
        rec['state'] = 'rework'
        del rec['frozen']
    else:
        if first_view(t):
            if t['review']['mode'] == 'blind':
                require(rec.get('media'), '盲审无可见媒体，不得批准，请退回补采')
            else:
                require('first' in rec, '请先用 reveal 封存初读并核对当版判据')
        rec['state'] = 'approved'
        rec.pop('issues', None)
    if cmd in ('reject', 'approve'):
        rec.pop('media', None)
        rec.pop('first', None)
    if cmd != 'reject':
        event['evidence'] = string(args.evidence, '证据')
    require(len(event.get('evidence', '')) <= 300 and
            sum(map(len, event.get('issue', {}).values())) <= 300, '交接超过300字，详情放入交付件')
    event['output'] = rec['output']
    data['events'].append(event)
    del rec['token']
    return status(data, ancestors)


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, mode='w', encoding='utf-8', delete=False) as f:
        f.write(encode(data) + '\n')
    os.replace(f.name, path)


@contextmanager
def single_writer(board):
    # A shared Cloud checkout can have concurrent tool calls, including two init calls.
    # Linux directory lock survives atomic replacement and releases even after a crash.
    if os.name == "posix":
        import fcntl
        board.parent.mkdir(parents=True, exist_ok=True)
        fd = os.open(board.parent, os.O_RDONLY)
        try:
            fcntl.flock(fd, fcntl.LOCK_EX)
            yield
        finally:
            os.close(fd)
    else:
        yield


def run(args):
    if not args.board:
        boards = sorted((ROOT / WORK).rglob('dispatch.json'))
        if len(boards) != 1:
            require(args.command == 'status', '用 -b 指定工作线下的 dispatch.json')
            return {'boards': [p.relative_to(ROOT).as_posix() for p in boards],
                    'next': '选择对应工作线' if boards else '按 docs/project/tasks.md 的目标拆解首批子任务'}
        args.board = boards[0].relative_to(ROOT).as_posix()
    board = local(args.board)
    require(board.suffix == '.json', '调度文件必须是 JSON')
    with single_writer(board):
        return transaction(board, args)


def lean(result):
    """Reduce coordinator traffic only. The worker reads the original, filtered packet."""
    if 'states' in result:
        from collections import Counter
        view = {k: v for k, v in result.items() if k != 'states'}
        view['counts'] = dict(Counter(result['states'].values()))
        return view
    body = result.get('message', '')
    if len(body) < 900:
        return result
    directory = local(f'{PACKETS}/packet.txt').parent
    directory.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=directory, mode='w', encoding='utf-8',
                                     suffix='.txt', delete=False) as f:
        f.write(body)
    path = Path(f.name).relative_to(ROOT).as_posix()
    return dict(result, chars=len(body), packet=path,
                message=f'根目录 {ROOT}。仅先读取 {path} 的完整派工消息，按其中的权限、范围与回执执行。不要枚举同目录。')


def transaction(board, args):
    if args.command == 'init':
        require(not board.exists(), '已有任务，先 status')
        data = dict(plan=load(Path(args.plan)), agents=[], records={}, events=[])
    else:
        data = load(board)
    ancestors = validate(data['plan'], board)
    if args.command in ('status', 'init'):
        result = status(data, ancestors)
    elif args.command == 'split':
        result = split(data, args.id, load(Path(args.fragment)), board)
    else:
        result = update(data, args, ancestors)
    if getattr(args, 'lean', False):
        result = lean(result)
    if args.command != 'status':
        save(board, data)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lean', action='store_true', help='只汇总状态计数，长派工正文直送隔离文件')
    parser.add_argument('-b', '--board', help='仓库相对路径，默认查找工作线内唯一 dispatch.json')
    commands = parser.add_subparsers(dest='command', required=True)
    for cmd, fields in {
        'init': 'plan', 'status': '', 'split': 'id fragment', 'start': 'id actor', 'submit': 'id token evidence',
        'review': 'id actor', 'reveal': 'id token evidence', 'approve': 'id token evidence', 'reject': 'id token finding impact retest',
        'reset': 'id reason', 'block': 'id reason', 'finish': 'evidence'
    }.items():
        sub = commands.add_parser(cmd)
        if cmd == 'start':
            sub.add_argument('--resume', action='store_true', help='仅沿用同范围、同版的原负责人')
        for field in fields.split():
            sub.add_argument(field)
    try:
        print(encode(run(parser.parse_args())))
    except (OSError, ValueError, KeyError, TypeError) as exc:
        parser.error(str(exc))


if __name__ == '__main__':
    main()

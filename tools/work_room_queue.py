"""Sequential room queue over the existing selection, spatial and greybox records."""
import argparse
from xml.etree.ElementTree import ParseError

from dispatch import digest, encode, hashes, load, local, require, save, single_writer, string
from work_mission import MODES
import work_spatial as spatial
import work_grey_gate as grey


KINDS = ('open', 'experience', 'place')


def start(args):
    if args.plan:
        require(not args.rooms and not any((args.brief, args.kind, args.count)), '逐房计划不可混用批量参数')
        plan = load(local(args.plan))
        require(isinstance(plan, list) and plan, '逐房计划须为非空列表')
    else:
        require(args.rooms, '须指定房号或 --plan')
        plan = [dict(room=name, kind=args.kind, count=args.count, brief=args.brief) for name in args.rooms]
    pair = getattr(args, 'pair', False)
    if pair:
        require(args.wait_user and not args.plan and len(plan) == 1 and args.kind == 'open'
                and args.count == 2 and not getattr(args, 'contrast', False),
                '双案对照限单个开放房，须 --count 2 --wait-user')
    names = set()
    for item in plan:
        require(isinstance(item, dict) and item.keys() <= {'room', 'kind', 'brief', 'count'}, '请逐房指定首轮')
        room = string(item['room'], '房号').strip()
        require(room == item['room'] and room not in names, '房号重复或含首尾空白')
        names.add(room)
        require(type(item['count']) is int and item['count'] in MODES.values(), '逐房指定原生创作案数')
        require(item['kind'] in KINDS, '请指定首轮类型')
        if item['kind'] == 'open':
            require(pair or item['count'] == MODES['studio'], '完全开放首轮仅支持原生四案')
            require(item.get('brief') is None, '完全开放首轮不预置方向')
        else:
            string(item.get('brief'), '本房体验方向或场所保真要求')
    queue = dict(plan=plan, done=[], current=dict(history=[]))
    if pair:
        queue['pair'] = True
    if args.wait_user:
        queue['wait_user'] = True
    if getattr(args, 'contrast', False):
        require(all(item['kind'] == 'open' and item['count'] == 4 for item in plan),
                '挑战对照仅用于完全开放四案队列')
        queue['contrast'] = True
    return queue


def view(queue):
    index = len(queue['done'])
    if index == len(queue['plan']):
        return dict(stage='complete', completed=index)
    result = dict(queue['plan'][index], stage='draft', completed=index, remaining=len(queue['plan']) - index)
    if queue.get('pair'):
        result['pair'] = True
    if queue.get('wait_user'):
        result['wait_user'] = True
    if queue.get('contrast'):
        result['contrast'] = True
    if not result.get('brief'):
        result.pop('brief', None)
    return result


def check_direction(result, state):
    # work_ideation.ideation and work_spatial.freeze project these same fields.
    context = state['context']
    require('首访' in context, '请按首轮 prepare 的同一合同 freeze --contract')
    if result.get('pair'):
        require(state['program']['primary'] == 'play' and state['program']['mode'] == 'duo',
                '双案对照须由玩法双人合同封存')
    if result['kind'] == 'open':
        require(state['program'].get('open') and not context.get('房间意图') and not context.get('硬职责'),
                '完全开放首轮不能附加方向、切入点或硬职责')
    else:
        values = (context.get('硬职责', {}).values() if result['kind'] == 'place'
                  else [context.get('房间意图', '')])
        require(any(result['brief'] in text for text in values), '方向须摘自同版匿名材料的对应意图或硬职责')


def concepts(group):
    return digest(sorted(group['codes'].values()))


def inspect_group(folder, result, history):
    require(folder.startswith('build/'), '须绑定 build/ 空间封存组')
    path = local(folder + '/spatial.json')
    state = load(path)
    group, _, _ = spatial.check(path.parent, state)
    require(group['room'] == result['room'], '仅可操作当前一房')
    require(len(group['codes']) == result['count'], '队列每房保持约定案数')
    require(state.get('counter') is True, 'freeze 须启用 --counter 独立主审')
    check_direction(result, state)
    result.update(folder=folder, stage=group['round'])
    if group['round'] == 'selected':
        result['core'] = group.get('plan', {}).get('core', group['reason'])
    submitted = set(group['codes'].values())
    if 'revision' in group:
        submitted.add(digest(group['revision']))
    for prior in history:
        require(not submitted.intersection(prior.get('rejected', [])), '整案退回后须重新起稿，不能复用被否原稿或改稿')
    return state, concepts(group)


def reviewers(build):
    return [*build.get('first', []), *build['reviews'].values(), *build.get('earlier', [])]


def duty_records(folder):
    path = local(folder + '/grey_gate.json')
    if not path.exists():
        return {}
    data = load(path)
    require(data.pop('seal') == digest(data), '职责记录已变')
    return data


def retire(current, reason):
    # Use sealed metadata, even if an evidence file is stale. Do not discard a veto.
    folder = current['folder']
    state = load(local(folder + '/spatial.json'))
    require(state.pop('seal') == digest(state) and state['batch'] == current['batch'], '请恢复绑定组的封存记录')
    if spatial.vetoed(state):
        path = state.get('region', {}).get('selection', folder + '/group.json')
        group = spatial.selection.read_state(local(path))
        require(concepts(group) == current['concepts'], '被否稿件已变')
        current['rejected'] = [group['codes'][group['choice']]]
        if 'revision' in group:
            current['rejected'].append(digest(group['revision']))
    seen = [r for b in state['builds'] for r in reviewers(b)]
    seen.extend(entry['review'] for entry in duty_records(folder).values() if 'review' in entry)
    current['observers'] = sorted({grey.identity(r['reviewer']) for r in seen})
    current['quality'] = sorted({grey.identity(r['reviewer']) for r in seen if r.get('role') == 'quality'})
    history = current.pop('history')
    history.append(dict(current, reason=string(reason, '重新起稿依据')))
    return dict(history=history)


def independent(current, state, build):
    authors = {grey.identity(name) for item in [*current['history'], current]
               for version in item.get('versions', {}).values()
               for name in version.get('delivery', {}).get('creators', [])}
    seen = {name for item in current['history'] for name in item.get('observers', [])}
    seen.update(grey.identity(r['reviewer']) for b in state['builds'][:-1] for r in reviewers(b))
    reports = reviewers(build)
    for fingerprint, row in duty_records(current['folder']).items():
        if 'review' in row:
            if fingerprint == build['fingerprint']:
                reports.append(row['review'])
            else:
                seen.add(grey.identity(row['review']['reviewer']))
    entry = current['versions'][build['fingerprint']]
    require(not authors.intersection(grey.identity(r['reviewer']) for r in reports)
            and not seen.intersection(map(grey.identity, entry.get('delivery', {}).get('creators', []))),
            '创作者不可跨版代签首遇、独审或总监')
    prior = {name for item in current['history'] for name in item.get('quality', [])}
    prior.update(grey.identity(r['reviewer']) for b in state['builds'][:-1]
                 for r in reviewers(b) if r.get('role') == 'quality')
    require(not prior.intersection(grey.identity(r['reviewer']) for r in reviewers(build)
                                   if r.get('role') == 'quality'), '改版须另派质量主审')


def evidence(entry, args, result, build):
    require(not build['first'] and not build['reviews'], '先封存创意去留，再交独立首遇和审核')
    require(args.report not in entry.get('files', {}), '裁决须与作者交付分别留存')
    files = hashes([args.report])
    row = load(local(args.report))
    require(row['fingerprint'] == result['fingerprint'], '须对应当前构建指纹')
    string(row['notes'], '保真、删改或裁决依据')
    if args.action == 'delivery':
        require('delivery' not in entry and row['core'] == result['core'], '不可覆盖交付或改写关键创意')
        require(type(row['preserved']) is bool, '请明确关键创意是否保留')
        creators = row['creators']
        require(isinstance(creators, list) and creators and len(set(map(grey.identity, creators))) == len(creators),
                '列出全部创作者')
    else:
        require('ruling' not in entry and 'delivery' in entry and not entry['delivery']['preserved'],
                '限未裁决的关键创意删改')
        require(set(row) == {'fingerprint', 'reviewer', 'decision', 'notes'}, '裁决字段不符')
        require(row['decision'] in ('accept', 'rework'), '须由总监明确接受替代或退回')
        require(grey.identity(row['reviewer']) not in set(map(grey.identity, entry['delivery']['creators'])),
                '作者不能代签删改')
    entry[args.action] = row
    entry.setdefault('files', {}).update(files)


def held_revision(current, state, build, room):
    """Validate the passed version before editing any live source. Caller holds the spatial lock."""
    fingerprint = build['fingerprint']
    version = current['versions'].get(fingerprint, {})
    delivery = version.get('delivery', {})
    ruling = version.get('ruling', {})
    require(delivery and hashes(version['files']) == version['files'], '创意交付或裁决文件已变')
    require(delivery['preserved'] or (ruling.get('decision') == 'accept' and
            grey.identity(ruling['reviewer']) == grey.identity(build['reviews']['director']['reviewer'])),
            '须先完成本版删改裁决')
    require(build.get('route') and build.get('counter') and
            spatial.scope(build, build['reviews']['quality']) == 'full', '须有本版整程主审')
    independent(current, state, build)
    _, entry = grey.checked_gate(local(current['folder'] + '/grey_gate.json'), state, build)
    require(entry['user'] and entry['user'][-1]['decision'] == 'hold' and
            entry['user'][-1]['fingerprint'] == fingerprint, '当前版本最新用户决定须为 hold')
    if state['program'].get('duties'):
        require(entry.get('review', {}).get('verdict') == 'pass' and
                set(map(grey.identity, entry['submit']['creators'])) == set(map(grey.identity, delivery['creators'])),
                '须先通过本版硬职责复核且交付作者一致')
    require(grey.production.verdict(build, entry, grey.production.interfaces(room)) == 'pass',
            '本版制前核验未通过或房源已变')
    return entry['user'][-1]


def review_stage(current, state, result, args):
    build = spatial.current_build(state)
    if not build:
        require(args.action == 'status', '须先封存当前布局的动态灰盒')
        if result['stage'] == 'selected':
            result['stage'] = 'layout' if spatial.needs_layout(state) else 'build'
        return
    require(build.get('route') and build.get('counter'), '每版须指定 --route 并启用主审')
    fingerprint = build['fingerprint']
    result.update(version=build['version'], fingerprint=fingerprint)
    entry = current.setdefault('versions', {}).setdefault(fingerprint, {})
    if 'files' in entry:
        require(hashes(entry['files']) == entry['files'], '创意交付或裁决文件已变')
    if args.action in ('delivery', 'ruling'):
        evidence(entry, args, result, build)
    independent(current, state, build)
    verdict = spatial.verdict(build)
    delivery = entry.get('delivery')
    ruling = entry.get('ruling')
    if not delivery:
        result['stage'] = 'delivery'
    elif not delivery['preserved'] and not ruling:
        result['stage'] = 'ruling'
    elif (ruling and ruling['decision'] == 'rework') or verdict == 'rework':
        result['stage'] = 'rework'
    else:
        reviews = build['reviews']
        if ruling and 'director' in reviews:
            require(grey.identity(ruling['reviewer']) == grey.identity(reviews['director']['reviewer']),
                    '删改裁决与最终总监身份不符')
        result['stage'] = 'review' if build['first'] else 'first'
        result['outstanding'] = sorted(spatial.required(build) - reviews.keys())
        if not build['first']:
            return
        gate = grey.run(argparse.Namespace(folder=result['folder'], action='status'))
        require(gate['fingerprint'] == fingerprint, '构建已切换，请重新核对')
        if gate['duties'] and gate['delivery'] == 'submitted':
            submitted = duty_records(result['folder'])[fingerprint]['submit']
            require(set(map(grey.identity, submitted['creators'])) ==
                    set(map(grey.identity, delivery['creators'])), '灰盒交付作者不一致')
        result.update(production=gate['production'], pending_interfaces=gate['interfaces']['pending'])
        if gate['review'] == 'rework' or gate['production'] in ('rework', 'stale'):
            result['stage'] = 'rework'
        elif gate['review'] == 'pending':
            result['stage'] = 'duty_review'
        elif gate['production'] == 'pending' and 'art_review' in reviews:
            result['stage'] = 'production_review'
        elif verdict == 'pass':
            require(spatial.scope(build, reviews['quality']) == 'full', '质量主审须整程原速或实操')
            result.update(stage='await_user', user=gate['user'], art=gate['art'])


def receipt(queue, args):
    for index, record in enumerate(queue['done']):
        if record['room'] == args.room:
            item = load(local(record['receipt']))
            require(digest(item) == record['seal'], '已交回执已变')
            result = dict(queue['plan'][index])
            state, concepts = inspect_group(item['folder'], result, item['history'])
            require(state['batch'] == item['batch'] and concepts == item['concepts']
                    and not spatial.vetoed(state), '已交组已变')
            review_stage(item, state, result, argparse.Namespace(action='status'))
            require(result['stage'] == 'await_user' and result['fingerprint'] == item['fingerprint'],
                    '已交版本已变，须重新核验')
            if queue.get('contrast'):
                from work_contrast import verify
                verify(item, state, result)
            return result
    raise ValueError('仅可核验已交房间')


def update(queue, args):
    result = view(queue)
    if args.action == 'init' or result['stage'] == 'complete':
        require(args.action in ('init', 'status'), '队列已结束')
        return result
    current = queue['current']
    folder = current.get('folder')
    if args.action == 'bind':
        require(args.group != args.folder, '队列与空间组须使用不同目录')
        state, concepts = inspect_group(args.group, result, current['history'])
        if folder:
            require(folder + '/spatial.json' in state['files'] and 'region' in state
                    and spatial.needs_layout(state) and concepts == current['concepts']
                    and not spatial.vetoed(state), '换组须为当前组的区域二创且无整案退回')
        else:
            require(result['stage'] == 'outline' and not state['builds'], '请从本房首轮冻结开始绑定')
            require(all(item['concepts'] != concepts for item in current['history']), '退回后须重新起稿')
        current.update(folder=args.group, batch=state['batch'], concepts=concepts)
        return result
    if not folder:
        require(args.action == 'status', '请先绑定本房冻结组')
        return result
    if args.action == 'restart':
        queue['current'] = retire(current, args.reason)
        return view(queue)
    state, concepts = inspect_group(folder, result, current['history'])
    require(state['batch'] == current['batch'] and concepts == current['concepts'], '绑定批次已变')
    veto = spatial.vetoed(state)
    if veto:
        require(args.action == 'status', '整案退回，须 restart 并重新起稿')
        result.update(stage='rejected', veto=veto)
        return result
    review_stage(current, state, result, args)
    if args.action == 'next':
        require(result['stage'] == 'await_user', '本房未完成灰盒独审及裁决')
        if queue.get('contrast'):
            from work_contrast import verify
            verify(current, state, result)
        if queue.get('wait_user') or result['user'] == 'hold':
            require(result['user'] in ('approve_grey', 'approve_art'), '逐房等待用户明确批准当前灰盒')
        require(load(local(folder + '/spatial.json'))['seal'] == digest(state), '空间记录已变')
        # Publish the immutable receipt first. A crash before saving the cursor leaves
        # only an unreferenced file, never a skipped room or a dangling receipt.
        item = dict(room=result['room'], fingerprint=result['fingerprint'], **current)
        seal = digest(item)
        name = args.folder + '/receipts/' + seal + '.json'
        save(local(name), item)
        queue['done'].append(dict(room=result['room'], receipt=name, seal=seal))
        queue['current'] = dict(history=[])
        return dict(view(queue), submitted=dict(room=result['room'], fingerprint=result['fingerprint'],
                                                folder=folder, user=result['user'], art=result['art']))
    return result


def run(args):
    require(args.folder.startswith('build/'), '队列须放在 build/')
    path = local(args.folder + '/queue.json')
    with single_writer(path):
        if args.action == 'init':
            require(not path.exists(), '已有队列，请用 status 恢复')
            queue = start(args)
        else:
            queue = load(path)
            require(queue.pop('seal') == digest(queue), '队列记录已变')
        if 'plan' not in queue:  # Resume queues created with a shared first-round instruction.
            queue['plan'] = [dict(room=name, count=queue['count'], kind=queue['kind'], brief=queue['brief'])
                             for name in queue.pop('rooms')]
            for key in ('count', 'kind', 'brief'):
                del queue[key]
        if args.action == 'receipt':
            return receipt(queue, args)
        result = update(queue, args)
        if args.action != 'status':
            queue['seal'] = digest(queue)
            save(path, queue)
        return result


def parser():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('folder')
    commands = cli.add_subparsers(dest='action', required=True)
    init = commands.add_parser('init')
    init.add_argument('rooms', nargs='*')
    init.add_argument('--wait-user', action='store_true', help='每房等待用户批准本版灰盒后才可交接')
    init.add_argument('--contrast', action='store_true', help='完全开放四案挑战实验，交接前须核对体验承诺和同版独立实操')
    init.add_argument('--pair', action='store_true', help='开放玩法双案独立评议')
    init.add_argument('--plan')
    init.add_argument('--count', type=int, choices=sorted(MODES.values()))
    init.add_argument('--kind', choices=KINDS)
    init.add_argument('--brief')
    for command in ('status', 'next'):
        commands.add_parser(command)
    commands.add_parser('receipt').add_argument('room')
    commands.add_parser('restart').add_argument('reason')
    for command in ('delivery', 'ruling'):
        commands.add_parser(command).add_argument('report')
    commands.add_parser('bind').add_argument('group')
    return cli


if __name__ == '__main__':
    cli = parser()
    try:
        print(encode(run(cli.parse_args())))
    except (ValueError, OSError, KeyError, TypeError, ParseError) as exc:
        cli.error(str(exc))

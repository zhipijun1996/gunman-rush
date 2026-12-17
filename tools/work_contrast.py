"""核对开放四案的前置承诺和当版实操。只给调度回执，不签署原生审批。"""
import argparse
from xml.etree.ElementTree import ParseError

from dispatch import digest, encode, hashes, load, local, require, save, single_writer, string
from work_grey_gate import identity
import work_spatial as spatial


def reference(name):
    require(name.startswith('build/'), '对照记录须放在 build/')
    return hashes([name])


def read(files):
    require(len(files) == 1 and hashes(files) == files, '对照记录已变')
    report = load(local(next(iter(files))))
    require(isinstance(report, dict), '须提交 JSON 对象')
    return report


def commitment(current, state, files):
    row = read(files)
    restart = row.get('action') == 'restart'
    fields = {'batch', 'decision', 'reviewer', 'alternatives', 'comparison', 'action'}
    if not restart:
        fields.update(('promise', 'loss', 'refute'))
    require(set(row) == fields and row['action'] in ('keep', 'pivot', 'restart'), '总监对照字段或决定不符')
    require(row['batch'] == current['batch'] and row['decision'] == state.get('decision'), '批次或选稿已变')
    require('advice' in state and (restart or row['decision']), '须收齐顾问意见，保留或转向须完成选稿')
    if row['action'] == 'pivot':
        path = state.get('region', {}).get('selection', current['folder'] + '/group.json')
        group = spatial.selection.read_state(local(path))
        require(group['version'] == 'revision' and digest(group) == row['decision'], '换思路须选中二创稿')
    options = row['alternatives']
    require(isinstance(options, dict) and set(options) == {'01', '02', '03', '04'}, '按匿名编号逐案对照')
    for code, value in options.items():
        string(value, code + ' 玩家做法与后果')
    for key in fields - {'alternatives', 'batch', 'decision', 'action'}:
        string(row[key], key)
    return row


def observation(current, state, director, promise_id, files):
    row = read(files)
    text = {'easy', 'attempt', 'stakes', 'reason'}
    require(set(row) == text | {'reviewer', 'fingerprint', 'promise_id', 'holds'}
            and type(row['holds']) is bool, '主审对照字段不符')
    for key in text:
        string(row[key], key)
    build = spatial.current_build(state)
    require(build and row['fingerprint'] == build['fingerprint'] and row['promise_id'] == promise_id,
            '构建或前置承诺不符')
    review = build['reviews'].get('quality')
    require(review and review['basis'] == 'play' and spatial.scope(build, review) == 'full',
            '须先封存同版 quality 主路线整程实操')
    reviewer = identity(row['reviewer'])
    require(reviewer == identity(review['reviewer']) and reviewer != director, '须由本版独立主审本人对照')
    require(row['holds'] or review['verdict'] == 'rework', '承诺不成立应由原生主审退回')
    entry = current['versions'][build['fingerprint']]
    require('delivery' in entry and director not in map(identity, entry['delivery']['creators']),
            '须有本版交付，创作者不能兼任总监')
    for ruling in [entry.get('ruling'), build['reviews'].get('director')]:
        if ruling:
            require(identity(ruling['reviewer']) == director, '裁决与前置承诺的总监不一致')
    return row['holds']


def summary(current, state):
    result = dict(batch=current['batch'], decision=state.get('decision'), locked=False)
    build = spatial.current_build(state)
    if build:
        result['fingerprint'] = build['fingerprint']
    record = current.get('contrast')
    if not record:
        return result
    row = commitment(current, state, record['director'])
    result.update(locked=True, action=row['action'])
    if row['action'] == 'restart':
        return result
    result['promise_id'] = digest(row)
    if build:
        files = record['checks'].get(build['fingerprint'])
        if files:
            result['holds'] = observation(current, state, identity(row['reviewer']), result['promise_id'], files)
    return result


def verify(current, state, result):
    report = summary(current, state)
    require(result['stage'] == 'await_user' and not spatial.vetoed(state)
            and report.get('holds') is True and report['fingerprint'] == result['fingerprint'],
            '须有前置承诺、本版成立的实操对照及完整原生灰盒裁决')
    return report


def run(args):
    import work_room_queue as queue

    require(args.folder.startswith('build/'), '队列须放在 build/')
    path = local(args.folder + '/queue.json')
    with single_writer(path):
        board = load(path)
        require(board.pop('seal') == digest(board), '队列记录已变')
        current = board['current']
        result = queue.view(board)
        require(result.get('contrast') and current.get('folder'), '请先绑定 --contrast 开放四案队列')
        folder = current['folder']
        manifest = local(folder + '/spatial.json')
        original = load(manifest)['seal']
        state, concepts = queue.inspect_group(folder, result, current['history'])
        require(state['batch'] == current['batch'] and concepts == current['concepts'], '绑定批次已变')
        queue.review_stage(current, state, result, argparse.Namespace(action='status'))
        if args.action == 'verify':
            return verify(current, state, result)
        if args.action == 'status':
            return summary(current, state)
        if args.action == 'lock':
            require('contrast' not in current and not state['layouts'] and not state['builds'],
                    '承诺只能在首次布局前封存一次')
            current['contrast'] = dict(director=reference(args.report), checks={})
        else:
            require('promise_id' in summary(current, state), '须先锁定承诺，全退须重新起稿')
            build = spatial.current_build(state)
            checks = current['contrast']['checks']
            require(build and build['fingerprint'] not in checks, '需要尚未对照的当前构建')
            checks[build['fingerprint']] = reference(args.report)
        report = summary(current, state)
        # Recheck after native status (which can take the spatial directory lock itself).
        with single_writer(manifest):
            require(load(manifest)['seal'] == original, '空间记录已切换，请重新核验')
            board['seal'] = digest(board)
            save(path, board)
        return report


def parser():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('folder')
    commands = cli.add_subparsers(dest='action', required=True)
    for name in ('status', 'verify'):
        commands.add_parser(name)
    for name in ('lock', 'check'):
        commands.add_parser(name).add_argument('report')
    return cli


if __name__ == '__main__':
    cli = parser()
    try:
        print(encode(run(cli.parse_args())))
    except (ValueError, OSError, KeyError, TypeError, ParseError) as exc:
        cli.error(str(exc))

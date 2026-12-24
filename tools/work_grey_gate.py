"""Check sealed greybox delivery, independent encounter review and explicit art permission."""
import argparse
from xml.etree.ElementTree import ParseError

from dispatch import digest, encode, hashes, load, local, require, save, single_writer, string
from work_duty import room_duties
import work_spatial as spatial
import work_production_review as production


def identity(value):
    return string(value, '人员身份').strip().casefold()


def submission(row, build):
    creators = row['creators']
    require(isinstance(creators, list) and creators and len(set(map(identity, creators))) == len(creators),
            '请列出本版全部创作者身份')
    traces = row['traces']
    require(isinstance(traces, list) and traces and len(set(traces)) == len(traces)
            and not set(traces).intersection(build['evidence']), '请另附同版实走日志')
    cast = row['cast']
    require(isinstance(cast, list) and cast, '缺少选用或原创行为依据')
    sources = []
    for member in cast:
        require(isinstance(member, dict), "需要对象及其行为依据")
        string(member['name'], '对象')
        string(member['behavior'], '行为与组合依据')
        sources.append(string(member['source'], '库来源或原创行为凭据路径'))
    return hashes([*traces, *sources])


def independent(state, report, creators):
    others = {identity(name) for name in creators}
    for build in state['builds']:
        for prior in [*build.get('first', []), *build['reviews'].values(), *build.get('earlier', [])]:
            others.add(identity(prior['reviewer']))
    require(identity(report['reviewer']) not in others, '职责复核须独立于创作者、首遇、总监及常规独审')


def review(row, duties, build, submitted):
    require(row['basis'] in ('play', 'realtime', 'frames') and row['verdict'] in ('pass', 'rework'),
            '标明观察方式与裁决')
    checks = row['checks']
    require(isinstance(checks, dict) and checks and checks.keys() <= duties.keys(), '核对本房硬职责')
    if row['verdict'] == 'pass':
        require(checks.keys() == duties.keys(), '通过前逐项复核全部硬职责')
    notes = set()
    traces = set(submitted['traces'])
    video = build['evidence'][1]
    for key, check in checks.items():
        require(isinstance(check, dict), key + "缺少独立观察")
        string(check['segment'], key + '可复查片段')
        observation = string(check['notes'], key + '观察与反例').strip()
        require(observation not in notes and observation != duties[key], '逐项记录独立实测观察')
        notes.add(observation)
        allowed = {video} if key == '战时镜头' else traces | {video}
        require(check['evidence'] in allowed, key + '须引用同版封存证据，战时镜头请定位录像')


def record(action, name, entry, build, duties, state, passed, scope):
    row = load(local(name))
    require(row['fingerprint'] == build['fingerprint'], '材料须对应当前灰盒指纹')
    files = hashes([name])
    if action == 'user':
        decision = row['decision']
        require(decision == 'hold' or (decision in ('approve_grey', 'approve_art') and passed),
                '灰盒通过且无整案退回后才能记录用户批准')
        reference = string(row['reference'], '用户消息定位').strip()
        string(row['quote'], '用户原话')
        require(all(event['reference'].strip() != reference for event in entry['user']), '请引用新的用户消息')
        entry['user'].append(row)
    elif action == 'production':
        require(action not in entry, '不可覆盖制前独审')
        additional = production.validate(row, build, scope)
        require(name not in additional, '报告不能代替实测')
        files.update({k: v for k, v in additional.items() if k not in entry['files']})
        entry['interfaces'] = scope
        entry[action] = row
    else:
        require(duties and action not in entry, '普通房沿用常规验收，专项成果或裁决不能覆盖')
        if action == 'submit':
            files.update(submission(row, build))
        else:
            # Older spatial records allowed a director pass before duty review.
            # Keep that signature intact while accepting the missing independent report.
            director = build['reviews'].get('director')
            require(entry.get('submit') and build['first'] and (not director or director['verdict'] == 'pass'),
                    '职责复核须在灰盒交付与首遇封存后完成，总监退回请重建')
            review(row, duties, build, entry['submit'])
            independent(state, row, entry['submit']['creators'])
        entry[action] = row
    require(not entry['files'].keys() & files.keys(), '请单独留存每份报告')
    entry['files'].update(files)


def checked_gate(path, state, build):
    """Read under the caller's spatial directory lock, without acquiring it twice."""
    gate = {}
    if path.exists():
        gate = load(path)
        require(gate.pop('seal') == digest(gate), '验收记录已变')
    entry = gate.setdefault(build['fingerprint'], dict(files={}, user=[]))
    require(hashes(entry['files']) == entry['files'], '灰盒、复核或用户材料已变')
    for name in ('submit', 'review', 'production'):
        if name in entry:
            require(entry[name]['fingerprint'] == build['fingerprint'], '材料须对应当前灰盒指纹')
    if 'review' in entry:
        independent(state, entry['review'], entry['submit']['creators'])
    return gate, entry


def run(args):
    require(args.folder.startswith('build/'), '须使用空间封存组目录')
    path = local(args.folder + '/grey_gate.json')
    with single_writer(path):
        # Same directory lock and checked state as work_spatial status.
        state = load(local(args.folder + '/spatial.json'))
        group, _, _ = spatial.check(path.parent, state)
        build = spatial.current_build(state)
        require(build and 'first' in build, '请先封存当前布局的动态灰盒')
        # spatial.check verifies the full projection against current sources,
        # including when this room originally had no duties. Historical groups
        # without that seal still need the independent encounter lookup.
        duties = group.get('duties', {}) if 'anonymous_space' in group else room_duties(group['room'])
        require(state.get('program', {}).get('duties', {}) == duties, '职责已变或旧版缺职责，请重新冻结')
        fingerprint = build['fingerprint']
        gate, entry = checked_gate(path, state, build)
        creative = spatial.verdict(build)
        veto = spatial.vetoed(state)
        scope = production.interfaces(group['room'])
        ready = production.verdict(build, entry, scope)
        passed = (ready == 'pass' and not veto and creative == 'pass'
                  and (not duties or entry.get('review', {}).get('verdict') == 'pass'))
        if args.action not in ('status', 'art'):
            record(args.action, args.report, entry, build, duties, state, passed, scope)
            ready = production.verdict(build, entry, scope)
            gate['seal'] = digest(gate)
            save(path, gate)
        duty = entry.get('review', {}).get('verdict', 'pending') if duties else 'n/a'
        decision = entry['user'][-1]['decision'] if entry['user'] else 'pending'
        allowed = passed and decision == 'approve_art'
        require(args.action != 'art' or not veto, '整案退回，须重新起稿')
        require(args.action != 'art' or allowed, '禁止开正式美术，请核对当前版本、独审和用户批准')
        return dict(room=group['room'], version=build['version'], fingerprint=fingerprint, creative=creative,
                    delivery='submitted' if not duties or 'submit' in entry else 'pending',
                    production=ready, interfaces=scope, duties=duties, review=duty,
                    user=decision, art='allowed' if allowed else 'blocked',
                    **({'veto': veto} if veto else {}))


def parser():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('folder')
    commands = cli.add_subparsers(dest='action', required=True)
    for name in ('submit', 'review', 'production', 'user'):
        commands.add_parser(name).add_argument('report')
    for name in ('status', 'art'):
        commands.add_parser(name)
    return cli


if __name__ == '__main__':
    cli = parser()
    try:
        print(encode(run(cli.parse_args())))
    except (ValueError, OSError, KeyError, TypeError, ParseError) as exc:
        cli.error(str(exc))

"""把一个已分类的问题交给专业负责人。结果仅供调度者使用，不生成或修改派工包。"""
import argparse

import dispatch
from work_roles import roles, route


# Owner, optional second opinion, independent retest, earliest affected work and observation.
ROUTES = {
    'reward': ('level', 'engineer', 'gameplay_review', '收益类别、取得条件与账本',
               '核对已有来源、面额和领取条件，实测应得、绕取、未捡、重进与重复领取。'),
    'layout': ('level', 'composition', 'gameplay_review', '通路、轮廓与碰撞',
               '同来向重走，记录首次选路、误判位置与折返能否恢复。'),
    'play': ('level', 'challenge', 'gameplay_review', '路线与行动后果',
             '同能力对照直走、绕行、失手和回访，核实多花时间换来了什么。'),
    'encounter': ('encounter', 'enemy', 'gameplay_review', '遭遇与地形配合',
                  '同入口复测预警、行动余地、失败恢复和整程节奏。'),
    'enemy': ('enemy', 'encounter', 'gameplay_review', '物种习性、感知与动作反馈',
              '初读后复测原反例。什么让人想观察？能主动利用所见吗？反馈和预期差在哪，换个做法还成立吗？'),
    'composition': ('composition', 'level', 'art_review', '取景与空间关系',
                    '同机位原速复看视野变化和遮挡，对照整房图。'),
    'visual': ('environment', 'art', 'art_review', '本房画面与绑定',
               '同镜头对照修改前后，检查角色、落点和危险轮廓。'),
    'region_art': ('art', 'composition', 'art_review', '受影响区域的视觉方向与试稿',
                   '跨房对照同尺度实机，区分局部取景与区域共性。'),
    'region': ('region_director', 'world', 'region_review', '区域方向与相邻衔接',
               '按真实邻接和能力状态复走受影响来向及去向。'),
    'style': ('art', 'global_director', 'art_review', '全局画风的小样与直接消费者',
              '跨区域对照代表性画面，检查新方向的适用范围和例外。'),
    'game': ('global_director', 'level', 'gameplay_review', '全局体验方向及受影响玩法',
             '用多个区域的真实走法验证改变的收益与代价。'),
    'bug': ('engineer', 'integration', 'quality', '最小复现与直接消费者',
            '固定输入、构建和端点，重放原故障并复查邻接路径。'),
    'evidence': ('integration', None, 'quality', '受污染或过期的证据',
                 '核指纹、入口与媒介，重采缺口，失效判断逐项另派。'),
    'mixed': ('director', None, 'quality', '原因未定，先分派相关专业各自定位',
              '对照同一段实机，区分地形、画面和动态行为，定因后逐项分流。'),
}


def plan(issue, lasting=False, authorized=False):
    owner, consult, review, start, retest = ROUTES[issue]
    scope = {'style': 'global', 'game': 'global', 'region_art': 'region',
             'region': 'region', 'mixed': 'room', 'layout': 'room',
             'play': 'room', 'visual': 'room', 'reward': 'room'}.get(issue)
    worker = {'role': owner}
    if scope:
        worker['scope'] = scope
    checks = [review] if issue in ('bug', 'evidence', 'mixed') else ['blind', review]
    if issue == 'region':
        checks.insert(1, 'gameplay_review')
    dispatch.require({owner, *checks, *([consult] if consult else [])} <= roles().keys(), '角色表缺少负责人或复核者')
    return dict(owner=worker, consult=consult, fresh=checks, rework=start, retest=retest,
                confirm='已确认该范围' if authorized else
                        '方向变更须用户确认，先试作' if issue in ('game', 'style', 'region', 'region_art')
                        else '仅在原授权内处理，越界、重大变更或最终验收需用户确认',
                memory='交 curator 留候选，附用户明确原意、来源与范围，经专业复核再入索引'
                       if lasting else '限本次，不推广到其他任务')


def impact(board, name=None, changed=()):
    """Project the existing reset boundary, never copy the board or the user's wording."""
    path = dispatch.local(board)
    data = dispatch.load(path)
    deps = dispatch.validate(data['plan'], path)
    dispatch.require(name in deps if name else changed, '队列没有该任务')
    roots = {name} if name else set()
    unmatched = set(changed)
    if changed:
        for n, t in data['plan']['tasks'].items():
            review = t['review']
            reviewer = 'blind' if review['mode'] == 'blind' else review.get('role', 'quality')
            paths = set(t['read'] + t['write'] + review['read'])
            paths.update(route(t['role'], t.get('skill'))['read'])
            paths.update(route(reviewer)['read'])
            if t.get('m8'):
                from m8.region import FILES
                paths.update(f'tools/m8/data/{key}.json' for key in FILES)
            if paths.intersection(changed):
                roots.add(n)
                unmatched -= paths
    affected = [n for n in deps if n in roots or deps[n] & roots]
    view = dispatch.status(data, deps)
    return dict(roots=[n for n in deps if n in roots and not deps[n] & roots],
                unmatched=sorted(unmatched),
                states={n: view['states'][n] for n in affected},
                stop=[n for n in affected if n in view['active']],
                next='先追查未匹配的消费者，再确定范围。' if unmatched else
                     '按声明依赖预览。核对隐式消费者，停受影响在途工作，退回走 reject，已结或过期走 reset。')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('issue', choices=ROUTES)
    parser.add_argument('--lasting', action='store_true', help='仅用于用户明确表达的长期偏好')
    parser.add_argument('--authorized', action='store_true', help='用户已明确授权本次具体范围')
    parser.add_argument('-b', '--board', help='指定 dispatch.json，预览返工范围')
    parser.add_argument('--task', help='最早受影响任务')
    parser.add_argument('--changed', action='append', default=[], help='变更的仓库相对文件，可重复')
    args = parser.parse_args()
    try:
        dispatch.require(bool(args.board) == bool(args.task or args.changed), '-b 需配 --task 或 --changed')
        result = plan(args.issue, args.lasting, args.authorized)
        if args.issue == 'reward':
            result['dispatch'] = {'rewards': True}
        if args.board:
            result['impact'] = impact(args.board, args.task, args.changed)
        print(dispatch.encode(result))
    except (ValueError, KeyError, OSError, TypeError) as exc:
        parser.error(str(exc))


if __name__ == '__main__':
    main()

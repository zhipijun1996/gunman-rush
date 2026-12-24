"""Serve bounded, versioned summaries. Source references are provenance, not reading grants."""
import argparse
import hashlib
import json
from pathlib import Path

from quality import read_json

ROOT = Path(__file__).resolve().parents[1]
INDEX = 'docs/project/knowledge/index.json'
SEALED = ('blind', 'first', 'selection')
PHASES = ('ideation', 'merge', 'production', 'review', 'resume', *SEALED)
WINDOW = {'experience': 4, 'visual': 2, 'lesson': 2}
# Blind observers get nothing, even after a reveal.
AUDIENCE = {
    'identity': '*',
    'engineering': {'ideation', 'level', 'challenge', 'encounter', 'player', 'enemy', 'engineer',
                    'integration', 'animation', 'gameplay_review', 'composition', 'environment'},
    'world': {'world', 'region_director', 'director', 'integration', 'engineer', 'story'},
    'visual': {'director', 'art', 'art_review', 'composition', 'environment', 'animation'},
    'experience': {'region_director', 'director', 'world', 'level', 'story', 'encounter'},
    'lesson': {'director', 'quality', 'gameplay_review', 'art_review', 'engineer', 'integration'},
}
LESSON_RECIPIENTS = AUDIENCE['lesson'] | {'art', 'environment', 'animation'}
# Only these canonical sources may supply initial facts. Do not follow links in them.
FOUNDATION = {
    'identity': {'docs/bible/game_design.md'},
    'engineering': {'production/config/player_tuning.json', 'production/config/world_camera.json'},
    'world': {'production/config/imported_world/current.lock.json',
              'production/config/imported_world/bindings.json'},
}


def require(valid, message):
    if not valid:
        raise ValueError(message)


def experience_summary(record):
    stages = record['accepted_stages']
    require('design' in stages, '缺少已接受设计')
    return f"{record['room']} {record['design']['goal']} 已接受阶段 {'、'.join(stages)}。"


def check_routes(row, role_ids):
    if 'routes' not in row:
        return
    routes = row['routes']
    require(row['category'] == 'lesson', '仅 lesson 可指定 routes')
    require(isinstance(routes, dict) and routes, 'routes 需为非空角色表')
    for role, phases in routes.items():
        require(role in role_ids and role in LESSON_RECIPIENTS, f'routes 不允许角色 {role}')
        require(isinstance(phases, list) and phases
                and all(phase in PHASES and phase not in ('ideation', *SEALED) for phase in phases)
                and len(set(phases)) == len(phases), f'routes 角色 {role} 的阶段无效或重复')


def check_source(row, role_ids):
    path = ROOT / row['source']
    require(row['source'].startswith(('docs/', 'production/')) and '..' not in path.parts
            and path.resolve() == path and path.is_file(), '来源缺失或越界')
    require(hashlib.sha256(path.read_bytes()).hexdigest() == row['sha256'], '来源已变，需复核')
    category, owner = row['category'], row['by']
    if category in FOUNDATION:
        require(owner == 'canonical' and row['source'] in FOUNDATION[category], '基础事实仅取权威来源')
    elif category == 'visual' or (category == 'experience' and owner == 'record'):
        rooms = ROOT / 'docs/project/worklines/room_rebuild/rooms'
        require(path.parent == rooms and row['region'] != '*', '房间参考需限定区域及房间记录')
        record = read_json(path)
        require(path.stem == record['room'] and path.stem.rstrip('0123456789') == row['region'],
                '房号或区域不符')
        if category == 'experience':
            require(row['summary'] == experience_summary(record), '体验与已接受设计不符')
        if category == 'visual':
            approval = record['approval'][row['approval_index']]
            require(owner == 'user' and approval.get('kind', 'user') == 'user'
                    and approval['scope'] == row['summary'] and '用户' in approval['source'],
                    '用户认可范围或来源不符')
    else:
        if category == 'experience':
            # Historical regional handoffs retain their signed director attribution.
            require(row['region'] != '*' and owner in ('region_director', 'director'),
                    '区域交接需总监维护且限区')
        require(owner in role_ids and owner not in ('coordinator', 'curator', 'blind'),
                '需由专业负责人确认')
        marker = f"确认 {row['id']} {owner} {row['summary']}"
        require(marker in path.read_text(encoding='utf-8').splitlines(), '未找到对应的专业确认记录')


def collect():
    """Outdated entries are excluded individually. Ambiguous identities fail closed."""
    from work_roles import roles
    role_ids = set(roles())
    records = read_json(ROOT / INDEX)
    seen, current, errors = set(), [], []
    for row in records:
        key = row['id']
        require(row['topic'].strip(), f'{key} 缺主题')
        require(key and key not in seen, f'重复或缺失 ID {key}')
        seen.add(key)
        require(row['category'] in AUDIENCE and row['region'].strip(), f'{key} 分类或作用域错误')
        require(row['status'] in ('current', 'candidate', 'retired'), f'{key} 未知状态')
        try:
            check_routes(row, role_ids)
        except ValueError as exc:
            errors.append(f'{key} {exc}')
            continue
        if row['status'] != 'current':
            continue
        summary = row['summary'].strip()
        require(0 < len(summary) <= 200, f'{key} 摘要须为 1–200 字')
        for prior in current:
            overlap = row['region'] == prior['region'] or '*' in (row['region'], prior['region'])
            if overlap and row['category'] == prior['category']:
                require(row['topic'] != prior['topic'] and summary != prior['summary'].strip(),
                        f'{key} 与 {prior["id"]} 主题冲突或重复')
        try:
            check_source(row, role_ids)
        except (ValueError, OSError, KeyError, IndexError, TypeError) as exc:
            errors.append(f'{key} {exc}')
        else:
            current.append(row)
    return current, errors


def select(role, phase, region=None):
    """Return current summaries only. A reference never implies permission to read a file."""
    from work_roles import roles
    require(role in roles() and phase in PHASES, '未知角色或阶段')
    if role in ('blind', 'coordinator') or phase in SEALED:
        return []
    current, _ = collect()
    allowed = {'identity', 'engineering'} if phase == 'ideation' or role == 'ideation' else set(AUDIENCE)
    result = []
    remaining = WINDOW.copy()
    for row in reversed(current):
        category = row['category']
        if row['region'] not in ('*', region) or category not in allowed:
            continue
        if role != 'curator':
            if 'routes' in row:
                if phase not in row['routes'].get(role, ()):
                    continue
            elif AUDIENCE[category] != '*' and role not in AUDIENCE[category]:
                continue
        if category in remaining:
            if remaining[category] == 0:
                continue
            remaining[category] -= 1
        result.append({key: row[key] for key in ('id', 'category', 'summary', 'source', 'sha256')})
    return result[::-1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command', required=True)
    sub.add_parser('check')
    query = sub.add_parser('select')
    query.add_argument('role')
    query.add_argument('phase', choices=PHASES)
    query.add_argument('--region')
    args = parser.parse_args()
    try:
        if args.command == 'check':
            rows, errors = collect()
            require(not errors, '\n'.join(errors))
            print(f'Knowledge OK ({len(rows)} current)')
        else:
            print(json.dumps(select(args.role, args.phase, args.region), ensure_ascii=False, indent=2))
    except (KeyError, TypeError, ValueError, OSError) as exc:
        parser.error(str(exc))


if __name__ == '__main__':
    main()

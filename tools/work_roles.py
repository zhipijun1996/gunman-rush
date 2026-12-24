"""Resolve one role, one flow and exactly one skill. No history or examples."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
REGISTRY = 'docs/project/roles.json'


def roles():
    def unique(pairs):
        if len(dict(pairs)) != len(pairs):
            raise ValueError('角色表存在重复的键')
        return dict(pairs)

    return json.loads((ROOT / REGISTRY).read_text(encoding='utf-8'), object_pairs_hook=unique)


def route(role, skill=None):
    spec = roles().get(role)
    if not spec or not re.fullmatch(r'[a-z_]+', role):
        raise ValueError(f'未知角色 {role}')
    if skill is None:
        skill = spec['skills'][0]
    if skill not in spec['skills'] or not re.fullmatch(r'[a-z0-9-]+', skill):
        raise ValueError(f'{role} 未获分配 {skill}')
    flow = f'docs/project/flows/{role}.md'
    read = [flow, f'.agents/skills/{skill}/SKILL.md']
    hashes, chars, size = {}, 0, 0
    for name in read:
        path = ROOT / name
        if path.resolve() != path or not path.is_file():
            raise ValueError(f'角色入口缺失或指向其他文件 {name}')
        raw = path.read_bytes()
        if not raw.strip():
            raise ValueError(f'角色入口为空 {name}')
        hashes[name] = sha256(raw).hexdigest()
        chars += len(raw.decode('utf-8'))
        size += len(raw)
    # A planning estimate only. Do not shorten the user's contract to fit a quota.
    return dict(role=role, skill=skill, flow=flow, budget=spec['budget'], read=read,
                sha256=hashes, chars=chars, tokens_estimate=(size + 2) // 3)


def validate_roles(registered):
    owners = {}
    for role, item in roles().items():
        budget = item['budget']
        if (len(budget) != 2 or any(type(v) is not int for v in budget)
                or not 0 < budget[0] <= budget[1] or not item['skills']):
            raise ValueError(f'角色预算或技能列表无效 {role}')
        for skill in item['skills']:
            if skill in owners:
                raise ValueError(f'重复分配 {skill}')
            if route(role, skill)['tokens_estimate'] > budget[1]:
                raise ValueError(f'角色入口超出上下文预算 {role}/{skill}')
            owners[skill] = role
    if owners.keys() != set(registered):
        raise ValueError(f'角色与仓库技能不一致 {sorted(owners.keys() ^ set(registered))}')
    return owners


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('role')
    parser.add_argument('--skill')
    args = parser.parse_args()
    try:
        print(json.dumps(route(args.role, args.skill), ensure_ascii=False, indent=2))
    except (OSError, KeyError, ValueError) as exc:
        parser.error(str(exc))

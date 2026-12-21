"""Report one commissioned experience after both rounds. Never select or approve."""
import argparse
import re

from dispatch import encode, local, require, string
from work_isolate import digest, read
from work_rounds import IDS, SIDES, run as rounds
from work_screen import parse


def judgment(note):
    note = note.strip()
    label = r'【(成立|退回|待证)】'
    match = re.match(label, note)
    require(match and len(re.findall(label, note)) == 1,
            '指定职责的动评须逐案以【成立】、【退回】或【待证】之一开头')
    string(note[match.end():], '职责判断依据')
    return match[1]


def summarize(motion, observations):
    require(observations.keys() <= set(IDS), '盲测仅按匿名编号记录')
    cases = {}
    for key in IDS:
        opinions = {side: judgment(motion[side][key]) for side in SIDES}
        tests = observations.get(key, [])
        if isinstance(tests, dict):
            tests = [tests]
        require(isinstance(tests, list), '盲测记录应为对象或数组')
        for test in tests:
            require(isinstance(test, dict) and set(test) == {'reached', 'evidence'}
                    and type(test['reached']) is bool, '逐人提供布尔值 reached 和原始记录依据 evidence')
            string(test['evidence'], '盲测依据')
        reached = any(test['reached'] for test in tests)
        if '退回' in opinions.values():
            status = '退回'
        elif '待证' in opinions.values() or not reached:
            status = '待证'
        else:
            status = '双评成立'
        cases[key] = dict(opinions=opinions, coverage='已到达' if reached else '未覆盖',
                          reports=tests, status=status)
    return cases


def run(base, folder):
    result = rounds(base, 'verify', folder=folder)
    path = local(base + '/duties.json')
    raw = read(path) if path.exists() else None
    motion = result['motion']
    return dict(batch=result['batch'], evidence_sha256=digest(raw) if raw is not None else None,
                picks={side: motion[side]['pick'] for side in SIDES},
                cases=summarize(motion, parse(raw) if raw is not None else {}),
                selected=False, approved=False)


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('base')
    cli.add_argument('folder', help='两轮评议的同版媒体绝对目录')
    args = cli.parse_args()
    try:
        print(encode(run(args.base, args.folder)))
    except (ValueError, OSError, KeyError, TypeError, RuntimeError) as exc:
        cli.error(str(exc))

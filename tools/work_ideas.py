"""Isolate regional writers, then shuffle individual ideas (never whole author blocks)."""
from hashlib import sha256
import argparse
import json
from pathlib import Path
import re
import secrets

from work_roles import ROOT, route


def check(test, why):
    if not test:
        raise ValueError(why)


def read(path):
    check(path.is_file() and not path.is_symlink(), '需独立文件')
    return path.read_bytes()


def emit(path, value):
    with path.open('x', encoding='utf-8') as out:
        json.dump(value, out, ensure_ascii=False, indent=2)


def prepare(batch, core, prompts):
    check(core.strip() and prompts, '缺委托或作者')
    role = b''.join(read(ROOT / name) for name in route('region_ideation')['read'])
    batch.mkdir(parents=True)
    (batch / 'brief').mkdir()
    (batch / 'authors').mkdir()
    receipt = {}
    for i, start in enumerate(prompts, 1):
        key = f's{i:02}'
        packet = core.rstrip() + b'\n' + (start.rstrip() + b'\n' if start.strip() else b'') + role
        (batch / 'brief' / (key + '.txt')).write_bytes(packet)
        receipt[key] = sha256(packet).hexdigest()
    emit(batch / 'issued.json', receipt)


def freeze(batch):
    issued = json.loads(read(batch / 'issued.json'))
    check(isinstance(issued, dict) and issued, '无投递记录')
    rows, proofs = [], {}
    for key, digest in issued.items():
        check(re.fullmatch('s[0-9]+', key), '作者编号不符')
        check(sha256(read(batch / 'brief' / (key + '.txt'))).hexdigest() == digest, '投递改变')
        data = read(batch / 'authors' / (key + '.json'))
        ideas = json.loads(data)
        check(isinstance(ideas, list) and ideas, '缺稿')
        proofs[key] = sha256(data).hexdigest()
        for i, entry in enumerate(ideas):
            check(isinstance(entry, dict) and set(entry) == {'title','hook','play','twist','risk','art'}
                  and all(isinstance(v, str) and v.strip() for v in entry.values()), '缺创意字段或夹带其他信息')
            rows.append((key, i, entry))
    secrets.SystemRandom().shuffle(rows)
    review = batch / 'review'
    review.mkdir()
    mapping, drafts = {}, []
    for n, (key, i, entry) in enumerate(rows, 1):
        code = f'{n:02}'
        mapping[code] = [key, i]
        drafts.append(dict(id=code, **entry))
    emit(batch / 'private.json', mapping)
    emit(review / 'raw.json', drafts)
    proofs['raw'] = sha256(read(review / 'raw.json')).hexdigest()
    emit(batch / 'submissions.json', proofs)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='cmd', required=True)
    p = sub.add_parser('prepare')
    p.add_argument('batch', type=Path)
    p.add_argument('core', type=Path)
    p.add_argument('prompts', type=Path, nargs='+')
    sub.add_parser('freeze').add_argument('batch', type=Path)
    args = parser.parse_args()
    if args.cmd == 'prepare':
        prepare(args.batch, read(args.core), [read(x) for x in args.prompts])
    else:
        freeze(args.batch)

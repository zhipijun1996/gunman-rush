"""Copy one work_lenses job for a fresh author. This checks delivery, not access.

Run on the coordinator side. Trust the issuer's sibling manifest and the current
role registry. Give only the three-file directory to a fork_turns=none session.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re

from dispatch import ROOT, encode, local, require
from work_roles import route


REQUIRED = {'只读入口', '游戏身份', '进程', '首访', '此前可能经历', '空间与动作', '落脚面',
            '说明', '交付', '可变跳', '游戏能力', '目标'}
OPTIONAL = {'可选问题', '硬职责', '房间意图', '区域自然'}
ENTRIES = ['flow.md', 'SKILL.md']


def digest(raw):
    return sha256(raw).hexdigest()


def read(path):
    require(path.resolve() == path and path.is_file() and path.stat().st_nlink == 1,
            f'需要独立普通文件 {path.name}')
    return path.read_bytes()


def serialize(data):
    return (encode(data) + '\n').encode('utf-8')


def document(raw):
    data = json.loads(raw)
    require(isinstance(data, dict) and serialize(data) == raw, '需要原生工作包格式，禁止重复键')
    return data


def materials(job):
    source = local(job)
    stem = source.parent.relative_to(ROOT).as_posix()
    # Read only the issuer's index and the selected job, never its siblings.
    issued = document(read(local(stem + '.manifest.json')))
    raw = read(source)
    require(set(issued) == {f'{stem}/{i}.json' for i in range(4)} and issued[job] == digest(raw),
            '派发路径或原包摘要不符')
    packet = document(raw)
    require(set(packet) == {'fork_turns', 'message'} and packet['fork_turns'] == 'none'
            and isinstance(packet['message'], str), '仅接受无历史的新会话盲包')
    message = json.loads(packet['message'])
    require(isinstance(message, dict) and REQUIRED <= message.keys() <= REQUIRED | OPTIONAL
            and encode(message) == packet['message'], '盲包材料字段异常')

    guide = route('ideation')
    require(message['只读入口'] == guide['read'], '只可使用整房作者的两个指定入口')
    message['只读入口'] = ENTRIES
    files = {'brief.json': serialize(message)}
    for name, original in zip(ENTRIES, guide['read'], strict=True):
        files[name] = read(ROOT / original)
        require(digest(files[name]) == guide['sha256'][original], '角色入口已变动')
    return files, {job: digest(raw), **guide['sha256']}


def run(command, job, folder):
    require(command in ('prepare', 'verify'), '未知操作')
    require(re.fullmatch(r'build/(?:[\w-][\w.-]*/)+[0-3]\.json', job), '须指定 build/ 下的作者编号包')
    require(Path(folder).parent == Path(job).parent.parent
            and re.fullmatch(r'[\w-]+', Path(folder).name), '材料目录须与原包目录同级')
    target = local(folder + '/brief.json').parent
    receipt = local(folder + '.manifest.json')
    files, sources = materials(job)
    manifest = dict(folder=folder, fork_turns='none', sources=sources,
                    files={name: digest(data) for name, data in files.items()})
    if command == 'prepare':
        require(not target.exists() and not receipt.exists(), '每次派发须用新目录和新清单')
        target.mkdir(mode=0o700)
        for name, data in files.items():
            with (target / name).open('xb') as f:
                f.write(data)
        with receipt.open('xb') as f:
            f.write(serialize(manifest))
    require(read(receipt) == serialize(manifest), '交付清单与本任务不符')
    require({p.name for p in target.iterdir()} == files.keys(), '交付目录存在多余或缺失的材料')
    for name, data in files.items():
        require(read(target / name) == data, f'交付副本已变动 {name}')
    return dict(folder=folder, manifest=receipt.relative_to(ROOT).as_posix(), files=list(files))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=('prepare', 'verify'))
    parser.add_argument('job')
    parser.add_argument('folder')
    args = parser.parse_args()
    try:
        print(encode(run(args.command, args.job, args.folder)))
    except (ValueError, OSError, KeyError, RuntimeError) as exc:
        parser.error(str(exc))

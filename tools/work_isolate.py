"""Copy one author job or the current anonymous selection stage. This checks delivery, not access.

Run on the coordinator side. Trust the issuer's sibling manifest and the current
role registry. Give only the three-file directory to a fork_turns=none session.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re

from dispatch import ROOT, encode, hashes, local, require
from work_roles import route


REQUIRED = {'只读入口', '游戏身份', '进程', '首访', '此前可能经历', '空间与动作', '落脚面',
            '说明', '交付', '可变跳', '游戏能力', '目标'}
OPTIONAL = {'条件说明', '可选问题', '硬职责', '房间意图', '区域自然'}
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
    issuer = stem + '.manifest.json'
    index = read(local(issuer))
    issued = document(index)
    required, optional = REQUIRED, OPTIONAL
    sources = {}
    count = 4
    if 'pair' in issued:
        require(issued.pop('pair') == 1, '未知双案版本')
        inputs = issued.pop('inputs', None)
        require(isinstance(inputs, dict) and inputs and hashes(inputs) == inputs, '双案依据有变')
        count = 2
        required = REQUIRED | {'区域自然', '共同事实'}
        optional = {'成熟事实', '条件说明'}
        sources = {issuer: digest(index), **inputs}
    elif 'inputs' in issued:
        inputs = issued.pop('inputs')
        require(isinstance(inputs, dict) and len(inputs) in (2, 3)
                and hashes(inputs) == inputs, '独立输入摘要不符')
        required = (REQUIRED - {'游戏能力'}) | {'区域自然'}
        optional = (OPTIONAL - {'房间意图'}) | {'游戏能力'}
        if len(inputs) == 3:
            required.add('共同事实')
        sources = {issuer: digest(index), **inputs}
    raw = read(source)
    require(set(issued) == {f'{stem}/{i}.json' for i in range(count)} and job in issued and issued[job] == digest(raw),
            '派发路径或原包摘要不符')
    packet = document(raw)
    require(set(packet) == {'fork_turns', 'message'} and packet['fork_turns'] == 'none'
            and isinstance(packet['message'], str), '仅接受无历史的新会话盲包')
    message = json.loads(packet['message'])
    require(isinstance(message, dict) and required <= message.keys() <= required | optional
            and encode(message) == packet['message'], '盲包材料字段异常')

    return deliver('ideation', message, {job: digest(raw), **sources})


def deliver(role, message, sources):
    guide = route(role)
    require(message['只读入口'] == guide['read'], '只可使用当前角色的两个指定入口')
    message['只读入口'] = ENTRIES
    files = {'brief.json': serialize(message)}
    for name, original in zip(ENTRIES, guide['read'], strict=True):
        files[name] = read(ROOT / original)
        require(digest(files[name]) == guide['sha256'][original], '角色入口已变动')
    return files, {**sources, **guide['sha256']}


def director_materials(group):
    import work_spatial
    packet = work_spatial.run(work_spatial.parser().parse_args([group, 'focus', 'director']))
    require('候选' in packet and '空间与动作' in packet, '仅供匿名选前投递')
    return deliver('director', packet, {group: digest(serialize(packet))})


def run(command, job, folder, director=False):
    require(command in ('prepare', 'verify'), '未知操作')
    if director:
        require(re.fullmatch(r'build/(?:[\w-][\w.-]*/)*[\w-][\w.-]*', job), '须指定匿名组目录')
        parent = Path(job).parent
    else:
        require(re.fullmatch(r'build/(?:[\w-][\w.-]*/)+[0-3]\.json', job), '须指定 build/ 下的作者编号包')
        parent = Path(job).parent.parent
    require(Path(folder).parent == parent
            and re.fullmatch(r'[\w-]+', Path(folder).name), '材料目录须与原包目录同级')
    target = local(folder + '/brief.json').parent
    receipt = local(folder + '.manifest.json')
    files, sources = director_materials(job) if director else materials(job)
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
    parser.add_argument('--director', action='store_true', help='从当步匿名组直接生成总监三件套')
    args = parser.parse_args()
    try:
        print(encode(run(args.command, args.job, args.folder, args.director)))
    except (ValueError, OSError, KeyError, RuntimeError) as exc:
        parser.error(str(exc))

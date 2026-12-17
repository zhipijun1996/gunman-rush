"""Archive P11's sealed queue inputs. Keep downloaded MP4s and PNGs out of Git."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import stat
import zipfile

ROOT = Path(__file__).resolve().parents[2]
PREFIX = 'build/m7-r1/'
BASE = ROOT / PREFIX
ARCHIVE = BASE / 'receipt.zip'
DIRECTION = 'docs/data/creative_direction/windchime_plains.json'
LIMIT = 16 * 1024 * 1024
# Only these supplemental inputs can enter via a files map.
TEXT = re.compile(r'(?:(?:layout|feasibility|direction|space|play)\d*\.md|'
                  r'review/(?:first|quality|director|gameplay|art|gameplay_review|art_review|'
                  r'delivery|ruling|user|submit|review)\d*\.json|group/(?:revision\.svg|spatial\.json))')
MEDIA = re.compile(r'proof/(?:run\d*\.mp4|P11\d*\.png)')
SOURCE = re.compile(r'proof/source\d*\.zip')


def check(ok, message):
    if not ok:
        raise ValueError(message)


def regular(path):
    check(path.resolve() == path, f'拒绝重定向 {path}')
    info = path.lstat()
    check(stat.S_ISREG(info.st_mode) and info.st_nlink == 1, f'须为独立文件 {path}')
    return info.st_size


def read(path):
    check(0 < regular(path) <= LIMIT, f'文件大小异常 {path}')
    return path.read_bytes()


def sha(data):
    return hashlib.sha256(data).hexdigest()


def digest(row):
    # Same serialization as dispatch.digest, without loading the dispatch pipeline.
    return sha(json.dumps(row, ensure_ascii=False, sort_keys=True, indent=2).encode())


def collect(fetch, exists):
    """Use the same allowlist and verify referenced hashes in both directions."""
    files = {}
    external = {}

    def add(name):
        if name not in files:
            data = fetch(name)
            if not SOURCE.fullmatch(name):
                data.decode('utf-8')
            files[name] = data
            check(sum(map(len, files.values())) <= LIMIT, '凭据超过 16 MiB')
        return files[name]

    def sealed(name):
        row = json.loads(add(name))
        seal = row.pop('seal')
        check(digest(row) == seal, f'封存已变 {name}')
        return row

    def references(record):
        for path, expected in record['files'].items():
            name = path.removeprefix(PREFIX)
            if path == DIRECTION or (path.startswith(PREFIX) and MEDIA.fullmatch(name)):
                external[path] = expected
                check(regular(ROOT / path), f'缺少原件 {path}')
                with (ROOT / path).open('rb') as stream:
                    actual = hashlib.file_digest(stream, 'sha256').hexdigest()
            else:
                check(path.startswith(PREFIX) and (TEXT.fullmatch(name) or SOURCE.fullmatch(name)),
                      f'清单外引用 {path}')
                actual = sha(add(name))
            check(actual == expected, f'原件不匹配 {path}')

    queue = sealed('queue/queue.json')
    check(len(queue['done']) == 1 and queue['done'][0]['room'] == 'P11', '请先完成 P11 的 next')
    record = queue['done'][0]
    check(re.fullmatch('[a-f0-9]{64}', record['seal']), '回执编号错误')
    name = 'queue/receipts/' + record['seal'] + '.json'
    check(record['receipt'] == PREFIX + name, '回执路径错误')
    item = json.loads(add(name))
    check(digest(item) == record['seal'], '回执已变')
    check(item['folder'] == PREFIX + 'regional', '须使用区域组')
    for version in item['versions'].values():
        if 'files' in version:
            references(version)
    if exists('regional/grey_gate.json'):
        for entry in sealed('regional/grey_gate.json').values():
            references(entry)

    for folder in ('group', 'regional'):
        state = sealed(folder + '/spatial.json')
        check(set(state['packets']) == {'outline', 'composition', 'challenge'}, '匿名材料目录不符')
        if folder == 'group':
            check('region' not in state, '首轮封存组不应重定向')
        references(state)
    check(state['region']['selection'] == PREFIX + 'group/group.json', '入选记录路径不符')
    check(state['builds'][-1]['fingerprint'] == item['fingerprint'], '回执指纹不符')
    for name in ('source.zip', 'run.mp4', 'P11.png'):
        check(PREFIX + 'proof/' + name in state['files'], f'缺少证据 {name}')

    group = sealed('group/group.json')
    check(group['room'] == 'P11' and set(group['codes']) == {'01', '02', '03', '04'}, '稿件不符')
    for code in group['codes']:
        add(f'group/private/{code}.json')
        add(f'group/details/{code}.md')
        for folder in ('outline', 'composition', 'challenge'):
            for suffix in ('md', 'svg'):
                add(f'group/{folder}/{code}.{suffix}')
    for name in ('composition/facts.json', 'challenge/facts.json', 'selected.json',
                 'revision.md', 'revision.svg', 'author.md'):
        add('group/' + name)
    return files, external


def seal():
    files, external = collect(lambda name: read(BASE / name),
                              lambda name: (BASE / name).exists() or (BASE / name).is_symlink())
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, 'w') as archive:
        for name, data in sorted(files.items()):
            archive.writestr(zipfile.ZipInfo(name), data, compress_type=zipfile.ZIP_DEFLATED)
    data = buffer.getvalue()
    check(len(data) <= LIMIT and ARCHIVE.resolve() == ARCHIVE, '凭据过大或输出路径重定向')
    with ARCHIVE.open('xb') as stream:
        stream.write(data)
    print(ARCHIVE, sha(data))
    for name, digest in sorted(external.items()):
        print(name, digest)


def restore(expected):
    data = read(ARCHIVE)
    check(sha(data) == expected, '请核对可信交接记录中的凭据 SHA-256')
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        names = archive.namelist()
        check(len(set(names)) == len(names) <= 256 and
              sum(i.file_size for i in archive.infolist()) <= LIMIT, '重复条目或凭据过大')
        files, _ = collect(archive.read, lambda name: name in names)
        check(files.keys() == set(names), '凭据含清单外条目')
    # Targets come exclusively from collect(), never ZIP member paths. Check all
    # collisions, even dangling links and extra files in the blind packet folders.
    for name in [*files, 'queue', 'group', 'regional', 'review']:
        path = BASE / name
        check(path.resolve() == path and not path.exists() and not path.is_symlink(),
              f'拒绝覆盖或重定向 {name}')
    for name, data in files.items():
        path = BASE / name
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open('xb') as stream:
            stream.write(data)
    print('请复核 python3 tools/work_room_queue.py build/m7-r1/queue receipt P11')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    actions = cli.add_subparsers(dest='action', required=True)
    actions.add_parser('seal')
    actions.add_parser('restore').add_argument('sha256')
    args = cli.parse_args()
    try:
        if args.action == 'seal':
            seal()
        else:
            restore(args.sha256)
    except (ValueError, KeyError, IndexError, TypeError, OSError, RuntimeError, zipfile.BadZipFile) as exc:
        cli.error(str(exc))

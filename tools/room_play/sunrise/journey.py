"""Validate the plains route list or record a fresh batch with sunrise/film.py."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
from bisect import bisect_right

from film import GAME, HERE, ROOM, ROOT, digest, encoding, encoding_options, read, require, verify, write

PLAN = HERE / 'journey.json'
PLAINS = {f'P{i:02}' for i in range(1, 23)}
FIELDS = {'key', 'room', 'entry', 'input', 'flags', 'ticks', 'route', 'starts', 'crossings',
          'maps', 'samples', 'atlas', 'large', 'clips', 'keys_sha256', 'gameplay'}


def maps(job):
    return [(room, int(t)) for room, t in
            (item.split(':') for item in job.get('maps', '').split(',') if item)]


def ranges(clips, ticks):
    spans = []
    for clip in clips:
        left, right = clip.split(':')
        a, b = int(left or 0), int(right or ticks)
        require(0 <= a < b <= ticks and a % 2 == 0 and (not spans or a >= spans[-1][1]), clip)
        spans.append((a, b))
    return spans


def validate(job):
    """Times are physical ticks in the original, uncut route."""
    key = job['key']
    require(not set(job)-FIELDS, (key, 'Unknown fields', set(job)-FIELDS))
    require(re.fullmatch(r'[a-z][a-z0-9_-]*', key), key)
    path = ROOM / job['input']
    require(path.resolve().is_relative_to(ROOM.resolve()) and digest(path) == job['keys_sha256'],
            f'{key} input changed: {path}')
    raw = read(path)
    if isinstance(raw, dict):
        require(raw['entry'] == job['entry'], key)
        raw = raw['keys']
    ticks = job['ticks']
    require(sum(cmd[0] for cmd in raw) == ticks > 0, key)
    require(set(job['flags']) <= {'W', 'D', 'H', 'Q'}, key)
    route, starts = job['route'].split(','), job['starts']
    require(route[0] == job['room'] and len(route) == len(starts) and starts[0] == 0
            and starts == sorted(set(starts)) and starts[-1] < ticks, key)
    require(all(0 <= a < b <= ticks for a, b in job['crossings']), key)
    require(job['samples'] == sorted(set(job['samples']))
            and all(type(t) is int and 0 <= t < ticks for t in job['samples']), key)
    require(re.fullmatch('[a-f0-9]{64}', job['gameplay']), key)
    require(512 <= job.get('large', 4000) <= 6000 and job.get('clips', ['0:']), key)
    ranges(job.get('clips', []), ticks)
    targets = maps(job)
    for room, t in targets:
        require(0 <= t < ticks and route[bisect_right(starts, t)-1] == room and
                not any(a <= t < b for a, b in job['crossings']), (key, room, t))
    if 'atlas' in job:
        atlas = job['atlas'].split(',')
        require(len(set(atlas)) == len(atlas) and set(atlas) <= {r for r, _ in targets},
                f'{key} invalid atlas target')


def select(plan, names, args):
    keys = [j['key'] for j in plan]
    require(len(keys) == len(set(keys)) and len(names) == len(set(names)) and set(names) <= set(keys),
            ('Unknown or duplicate route', names))
    targets = [r for job in plan for r, _ in maps(job)]
    require(len(targets) == 22 and set(targets) == PLAINS, 'Expected one map per plains room')
    require(not args.clip or len(names) == 1, 'Use --clip with one route')
    chosen = []
    for entry in plan:
        job = entry.copy()
        # Only the view's explicit declaration enables the opt-in callback.
        if isinstance(job.get('atlas'), list):
            job['atlas'] = ','.join(job['atlas'])
        validate(job)
        if names and job['key'] not in names:
            continue
        if args.maps_only:
            if not maps(job):
                continue
            job['samples'] = []
        if args.stills or args.maps_only:
            job.pop('clips', None)
            job['stills'] = True
        if args.clip:
            spans = ranges(args.clip, job['ticks'])
            def inside(t):
                return any(a <= t < b for a, b in spans)
            job['clips'] = args.clip
            job['samples'] = [t for t in job['samples'] if inside(t)]
            wanted = [(r, t) for r, t in maps(job) if inside(t)]
            job.pop('maps', None)
            if wanted:
                job['maps'] = ','.join(f'{r}:{t}' for r, t in wanted)
            custom = job.pop('atlas', '').split(',')
            atlas = [r for r, _ in wanted if r in custom]
            if atlas:
                job['atlas'] = ','.join(atlas)
        chosen.append(job)
    require(chosen, 'No matching captures')
    print('PLAN', len(chosen), 'routes', sum(j['ticks'] for j in chosen), 'ticks',
          sum(len(j['samples']) for j in chosen), 'samples', sum(len(maps(j)) for j in chosen), 'maps', flush=True)
    return chosen


def head():
    if not Path('.git').exists():
        return 'snapshot'
    return subprocess.check_output(['git', 'rev-parse', 'HEAD'], text=True).strip()


def inventory(extra):
    """Check the path set and file identities between the two full source reads."""
    files = set(extra)
    for p in GAME.rglob('*'):
        if len(p.parts) > 2 and p.parts[1] == '.godot' and p.parts[2] not in (
                'uid_cache.bin', 'global_script_class_cache.cfg', 'imported'):
            continue
        if p.is_file():
            files.add(p)
    result = {}
    for p in sorted(files):
        st = p.stat()
        result[p] = st.st_dev, st.st_ino, st.st_size, st.st_mtime_ns, st.st_ctime_ns
    return result


def seal(path, files, base=Path.cwd()):
    with path.open('x') as log:
        for p in files:
            print(digest(p), ' ' + os.path.relpath(p, base), file=log)


def source_lock(batch, files):
    # The small lock binds every film to one full, content-addressed source list.
    manifest = batch / 'source.sha256'
    seal(manifest, files)
    shared = ROOT / '.sunrise' / (digest(manifest) + '.sha256')
    shared.parent.mkdir(exist_ok=True)
    try:
        os.link(manifest, shared)
    except FileExistsError:
        require(digest(shared) == digest(manifest), shared)
    lock = batch / 'source.lock'
    seal(lock, [shared, GAME/'project.godot', GAME/'game/room_play/run.gd', HERE/'film.py', HERE/'watch.gd'])
    return digest(lock)


def capture(job, batch, args):
    key = job['key']
    cmd = [sys.executable, '-B', HERE/'film.py', batch/key, job['room'], job['entry'],
           (ROOM/job['input']).resolve(), *job['flags'], '--source', batch/'source.lock',
           '--preset', args.preset, '--crf', str(args.crf),
           '--display', args.display, '--route', job['route'], '--samples',
           ','.join(map(str, job['samples'])) or 'none']
    for name, option in [('atlas', '--atlas'), ('maps', '--maps'), ('large', '--long-edge')]:
        if name in job:
            cmd += [option, str(job[name])]
    for clip in job.get('clips', []):
        cmd += ['--clip', clip]
    if job.get('stills'):
        cmd.append('--stills')
    if not args.keep_raw:
        cmd.append('--release')
    subprocess.run(cmd, check=True)


def receipt(job, folder, lock, args):
    verify(folder)
    r = read(folder/'report.json')
    key = job['key']
    rows = read(folder/'live/trace.json')
    starts = [i for i, row in enumerate(rows) if not i or row['room'] != rows[i-1]['room']]
    crossings = [i for i, row in enumerate(rows) if row['crossing']]
    require(starts == job['starts'] and crossings == [i for a,b in job['crossings'] for i in range(a,b)],
            f'{key} transfers differ from the reference')
    normalized = [{k:v for k, v in row.items() if k != 'view'} for row in rows]
    gameplay = hashlib.sha256(json.dumps(normalized, sort_keys=True, separators=(',', ':')).encode()).hexdigest()
    require(gameplay == job['gameplay'], f'{key} gameplay differs from the reference')
    require(r['source_lock_sha256'] == lock and r['keys_sha256'] == job['keys_sha256']
            and r['x264'] == encoding(args) and r['retained_raw'] == args.keep_raw, f'{key} wrong source or settings')
    require((r['start'], r['entry'], r['flags'], r['ticks'], r['route']) ==
            (job['room'], job['entry'], job['flags'], job['ticks'], job['route'].split(',')), key)
    require(sorted((m['room'], m['tick']) for m in r['maps']) == sorted(maps(job))
            and all(max(m['width'], m['height']) == job.get('large', 4000) for m in r['maps']), key)
    require([s['tick'] for s in r['samples']] == job['samples'], key)
    spans = [] if job.get('stills') else ranges(job.get('clips', ['0:']), job['ticks'])
    require([(c['from_tick'], c['until_tick']) for c in r['clips']] == spans, key)
    return dict(dir=str(folder), name=key, report=digest(folder/'report.json'), revision=r['version'],
                ticks=r['ticks'], rooms=r['route'], gameplay=gameplay)


def record(batch, jobs, plan, args):
    revision = head()
    require(not args.revision or revision.startswith(args.revision), ('Unexpected revision', revision))
    inputs = [ROOM/j['input'] for j in plan]
    if revision != 'snapshot':
        subprocess.run(['git', '--no-optional-locks', 'diff', '--quiet', revision, '--', GAME, *inputs,
                        ROOM/'p08/capture.gd', ROOM/'sunrise/film.py', ROOM/'sunrise/watch.gd'], check=True)
        extra = subprocess.check_output(['git', 'ls-files', '--others', '--exclude-standard', '--',
                                         'production', ':(exclude)production/.godot/**'])
        require(not extra, ('Untracked production files', extra[:200]))
    files = inputs + [args.plan, Path(__file__), HERE/'film.py', HERE/'watch.gd', ROOM/'p08/capture.gd']
    initial = inventory(files)
    write(batch/'plan.json', jobs)
    lock = source_lock(batch, initial)
    guards = [batch/n for n in ['source.lock', 'source.sha256', 'plan.json']]
    fixed = [digest(f) for f in guards]
    def guard():
        require(head() == revision and inventory(files) == initial and [digest(f) for f in guards] == fixed,
                'Source or plan changed. Do not combine these takes.')

    old = (ROOT/args.retry_from).resolve() if args.retry_from else None
    if old:
        require(old.is_relative_to(ROOT) and old != batch and digest(old/'source.lock') == lock
                and read(old/'plan.json') == jobs, 'Retry requires the same locked sources and plan')
    reused, evidence = [], list(guards)
    for job in jobs:
        key = job['key']
        folder, check = batch/key, batch/(key+'.check.json')
        guard()
        if old and (old/check.name).is_file():
            # Reuse only a completed, independently verified capture. Never edit its originals.
            require(receipt(job, old/key, lock, args) == read(old/check.name), key)
            shutil.copytree(old/key, folder, copy_function=os.link, symlinks=True)
            reused.append(key)
        else:
            capture(job, batch, args)
        row = receipt(job, folder, lock, args)
        require(revision == 'snapshot' or row['revision'] == revision, key)
        guard()
        write(check, row)
        evidence += [check, folder/'DONE', folder/'report.json']
    subprocess.run(['sha256sum', '--quiet', '-c', batch/'source.sha256'], check=True)
    guard()
    write(batch/'batch.json', dict(revision=revision, source_lock_sha256=lock, completed=True,
          x264=encoding(args),
          command=shlex.join([sys.executable, '-B', *sys.argv]), root=str(ROOT), reused=reused))
    seal(batch/'checks.sha256', [*evidence, batch/'batch.json'], batch)
    seal(batch/'DONE', [batch/'checks.sha256'], batch)
    print('COMPLETE', batch, lock, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('items', nargs='*', help='fresh batch directory then optional route keys')
    parser.add_argument('--plan', type=Path, default=PLAN)
    parser.add_argument('--check', action='store_true', help='input check only, no batch or Godot')
    parser.add_argument('--display', default=':459')
    parser.add_argument('--revision')
    parser.add_argument('--keep-raw', action='store_true')
    parser.add_argument('--retry-from', type=Path)
    encoding_options(parser)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--stills', action='store_true')
    mode.add_argument('--maps-only', action='store_true')
    mode.add_argument('--clip', action='append')
    args = parser.parse_args()
    if args.revision:
        require(re.fullmatch('[0-9a-f]{7,40}', args.revision) and head().startswith(args.revision),
                ('Unexpected revision', head()))
    plan = read(args.plan)
    if args.check:
        select(plan, args.items, args)
        return
    require(args.items, 'Supply a fresh batch directory or --check')
    batch = (ROOT / args.items.pop(0)).resolve()
    require(batch.is_relative_to(ROOT) and batch != ROOT and not batch.is_relative_to(GAME.resolve()), batch)
    jobs = select(plan, args.items, args)
    os.umask(0o077)
    batch.mkdir(parents=True)
    record(batch, jobs, plan, args)


if __name__ == '__main__':
    main()

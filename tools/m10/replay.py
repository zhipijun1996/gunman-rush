"""Re-run the recorded inputs against a private copy of the production player."""
import argparse
from contextlib import contextmanager
import time
from hashlib import sha256
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
LAB = HERE / 'lab'
GAME = HERE.parents[1] / 'production'


def prepare(folder, godot):
    target = folder / 'game'
    shutil.copytree(GAME, target, ignore=shutil.ignore_patterns('.godot'))
    for source in LAB.iterdir():
        if source.is_dir():
            shutil.copytree(source, target / source.name)
    execute([godot, '--headless', '--path', str(target), '--import'], folder/'import.log')
    return target


def execute(command, log):
    with log.open('w') as f:
        result = subprocess.run(command, stdout=f, stderr=subprocess.STDOUT, timeout=480)
    text = log.read_text()
    if result.returncode or 'SCRIPT ERROR:' in text or 'ERROR:' in text:
        raise RuntimeError(text[-2000:])


@contextmanager
def session(folder, target, godot):
    request = folder / 'job.json'
    log = folder / 'runtime.log'

    def issue(args):
        part = request.with_suffix('.tmp')
        part.write_text(json.dumps(args))
        part.replace(request)

    with log.open('w') as f:
        process = subprocess.Popen([godot, '--headless', '--path', str(target),
                                    '--fixed-fps','60','-s','res://study/boot.gd',
                                    '--','server='+str(request)], stdout=f, stderr=subprocess.STDOUT)
        def play(keys, room, output):
            deadline = time.monotonic() + 180
            issue(['left', str(keys), str(output), 'room='+str(room)])
            while not output.exists():
                if process.poll() is not None or time.monotonic() > deadline:
                    raise RuntimeError(log.read_text()[-2000:] or 'Godot timeout')
                time.sleep(.02)
        try:
            yield play
            issue(['quit'])
            if process.wait(timeout=15) or 'ERROR:' in log.read_text():
                raise RuntimeError(log.read_text()[-2000:])
        finally:
            if process.poll() is None:
                process.kill()
                process.wait()


def replay(folder, godot, selected):
    target = prepare(folder, godot)
    with session(folder, target, godot) as play:
        return collect(folder, target, selected, play)


def collect(folder, target, selected, play):
    facts = {}
    for path in sorted(LAB.glob('*/routes.json')):
        scene = path.parent.name
        inputs = json.loads(path.read_text())
        probes = path.with_name('probes.json')
        if probes.is_file():
            inputs.update(json.loads(probes.read_text()))
        for name, (room, controls) in inputs.items():
            key = scene+'-'+name
            if selected and key not in selected:
                continue
            trace = folder / (key + '.json')
            source = target / scene
            play(source / controls, source / room, trace)
            rows = json.loads(trace.read_bytes())
            ticks = sum(x[0] for x in json.loads((source/controls).read_bytes()))
            if len(rows) != ticks or any(t != r['t'] for t, r in enumerate(rows)):
                raise ValueError(key + ': incomplete replay')
            events = [(r['t'], e) for r in rows for e in r['extra'].get('events', [])]
            facts[key] = dict(frames=ticks, hp=rows[-1]['hp'], x=rows[-1]['x'], y=rows[-1]['y'],
                              first_coin=next((r['t'] for r in rows if r['coins']), None),
                              contacts=[[t, *event] for t, event in events
                                        if event[0] in ('step','board','ring','takeoff','hit')],
                              sha256=sha256(trace.read_bytes()).hexdigest())
    if not facts or set(selected) - facts.keys():
        raise ValueError('No such replay')
    return facts


if __name__ == '__main__':
    p = argparse.ArgumentParser()
    p.add_argument('routes', nargs='*')
    p.add_argument('--godot', default='godot')
    p.add_argument('--report', action='store_true', help='show checksums without comparing the reference')
    args = p.parse_args()
    with tempfile.TemporaryDirectory() as folder:
        result = replay(Path(folder), args.godot, args.routes)
    print(json.dumps(result, indent=2))
    if not args.report:
        baseline = json.loads((HERE / 'traces.json').read_text())
        if not args.routes and result.keys() != baseline.keys():
            raise SystemExit('Changed route set')
        for route, outcome in result.items():
            if outcome != baseline[route]:
                raise SystemExit(route + ': different trace, verify engine and player version')

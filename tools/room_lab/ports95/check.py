#!/usr/bin/env python3
"""Exercise actual lab geometry, with optional physics replays against a staged host."""
import argparse
import json
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
SIDES = {
    2: [('left', 'L', 695.7655, 'd001'), ('right', 'R', 737.7655, 'd002')],
    3: [('p02', 'L', 2278, 'd002'), ('p04', 'L', 268, 'd003'), ('p13', 'R', 1468, 'd017')],
}


def geometry(tmp, host):
    (tmp / 'project.godot').write_text('config_version=5\n')
    for i in SIDES:
        folder = tmp / f'm{i}'
        folder.mkdir()
        for filename, source in [('shell.gd', f'm{i}_shell.gd'), ('ports.gd', 'ports.gd')]:
            if host:
                assert (host / folder.name / filename).read_bytes() == (HERE / source).read_bytes()
            shutil.copyfile(HERE / source, folder / filename)
    shutil.copyfile(HERE / 'geometry.gd', tmp / 'geometry.gd')
    p = subprocess.run(['godot', '--headless', '--path', tmp, '-s', 'res://geometry.gd'],
                       capture_output=True, text=True, timeout=30)
    assert p.returncode == 0 and 'PASS geometry' in p.stdout, p.stdout + p.stderr
    print(p.stdout.strip().splitlines()[-1])


class Server:
    def __init__(self, tmp, host, i):
        self.tmp = tmp
        self.pipe = tmp / 'request.json'
        self.log = tmp / f'godot{i}.log'
        self.count = 0
        with self.log.open('w') as log:
            self.proc = subprocess.Popen(
                ['godot', '--headless', '--path', host, '--fixed-fps', '60', '-s',
                 f'res://m{i}/boot.gd', '--', f'server={self.pipe}'], stdout=log, stderr=log)

    def send(self, request):
        part = self.pipe.with_suffix('.part')
        part.write_text(json.dumps(request))
        part.rename(self.pipe)

    def run(self, room, entry, commands, *flags):
        self.count += 1
        data, keys, out = [self.tmp / (name + '.json') for name in ('room', 'keys', 'trace')]
        out.unlink(missing_ok=True)
        data.write_text(json.dumps(room))
        keys.write_text(json.dumps(commands))
        self.send([entry, str(keys), str(out), f'room={data}', *flags])
        deadline = time.monotonic() + 45
        while not out.exists():
            if self.proc.poll() is not None or time.monotonic() > deadline:
                raise RuntimeError(self.log.read_text())
            time.sleep(.01)
        frames = json.loads(out.read_text())
        assert [f['t'] for f in frames] == list(range(sum(c[0] for c in commands)))
        return frames

    def close(self):
        if self.proc.poll() is None:
            self.send(['quit'])
            try:
                self.proc.wait(15)
            except subprocess.TimeoutExpired:
                self.proc.kill()
                self.proc.wait()
        report = self.log.read_text()
        assert self.proc.returncode == 0 and 'ERROR:' not in report, report
        print(f'PASS {self.count} replays, {self.log.stem}')


def physics(s, i):
    width = 2750 if i == 2 else 1400
    for entry, key, y, door in SIDES[i]:
        def slab(inset, top, length, depth):
            return [inset if key == 'L' else width-inset-length, top, length, depth]

        room = {'solids': [slab(0, y, 220, 24)]}
        for motion in [key, key+'J']:
            trace = s.run(room, entry, [[4,''], [24, motion]])
            assert trace[2]['floor'] and abs(trace[2]['y']+18-y)<.15
            first = next((f for f in trace if f['exit']), None)
            assert first and first['exit']==door and first['floor']==(motion==key), (door, first)
            assert sum('exit:'+door in f['events'] for f in trace)==1
        # Deliberately weaker than an authored room. Even if the entire landing
        # is a droppable ledge, pushing outward below the sill must never exit.
        room = {'ledges':[slab(0, y, 250, 8)], 'solids':[slab(0, y+110, 250, 24)]}
        trace = s.run(room, entry, [[6,''],[15,'D'],[30,key]])
        assert trace[-1]['y'] > y+80 and not any(f['exit'] for f in trace)
        target = 36 if key=='L' else width-36
        assert abs(trace[-1]['x']-target)<.2, trace[-1]
        # Drop beside a solid sill and jump toward its underside.
        room = {'solids':[slab(0,y,96,20),slab(0,y+110,250,24)],
                'ledges':[slab(96,y,154,8)]}
        trace = s.run(room, entry, [[4,''],[15,'R' if key=='L' else 'L'],
                                    [24,'D'],[26,key],[23,key+'J']])
        assert any('jump' in f['events'] for f in trace) and not any(f['exit'] for f in trace)
        assert abs(trace[-1]['x']-target)<.2 and min(f['y'] for f in trace[-23:])>y+36
        print(f'PASS M{i} {entry}: walk, jump, drop below sill, jump below sill')
    if i==2:
        for entry, door, y in [('p16','d009',1266),('p19','d330',1366)]:
            trace = s.run({},entry,[[5,''],[15,'L'],[20,'']])
            assert abs(trace[4]['y']+18-y)<.15 and trace[4]['floor']
            assert trace[-1]['exit']==door
            trace = s.run({},entry,[[5,''],[25,'D']])
            assert trace[-1]['floor'] and trace[-1]['y']>y and not trace[-1]['exit']
    y = SIDES[i][0][2]
    room = {'solids':[[0,y,270,30]], 'coins':[68,y], 'enemies':[
        {'id':'plains_sentry', 'uid':'guard', 'x':245,'y':y-18}]}
    for opts in [('W','discovered','coins=5','gear=1','hp=2','ammo=0'), ()]:
        trace = s.run(room,'left',[[5,''],[2,'E']],*opts)
        end=trace[-1]
        assert end['W']==end['discovered']==bool(opts)
        assert end['gear']==int(bool(opts))
        assert ('coins' in trace[-2]['events'] or 'coins' in end['events'])==bool(not opts)
        assert end['enemies'][0]['uid']=='guard' and end['enemies'][0]['hp']==14
        if opts:
            assert end['hp']==2 and end['coins']==5
        assert end['ammo']==1  # the real grounded controller replenishes the shot


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--host', type=Path, help='staged Godot lab project containing m2/ and m3/')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as work:
        tmp = Path(work)
        geometry(tmp,args.host)
        if args.host:
            for i in SIDES:
                s = Server(tmp,args.host,i)
                try:
                    physics(s,i)
                finally:
                    s.close()


if __name__=='__main__':
    main()

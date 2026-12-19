"""Godot 4.7 isolated host regressions. No prior room document or saved profile."""
from contextlib import contextmanager
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time


@contextmanager
def host(game, work):
    request = work / 'request'
    log = work / 'godot.log'
    command = [os.environ.get('GODOT', 'godot'), '--headless', '--fixed-fps', '60',
               '--path', str(game), '--script', 'res://lab/boot.gd', '--', f'server={request}']
    def send(args):
        part = work / 'request.part'
        part.write_text(json.dumps(args))
        part.replace(request)
    def run(name, room, commands, side='left'):
        level, inputs, trace = [work / f'{name}.{suffix}.json' for suffix in ['room','input','trace']]
        level.write_text(json.dumps(room))
        inputs.write_text(json.dumps(commands))
        trace.unlink(missing_ok=True)
        send([side, str(inputs), str(trace), f'room={level}'])
        deadline = time.monotonic() + 45
        while not trace.exists():
            if process.poll() is not None or time.monotonic() > deadline:
                raise RuntimeError(name+'\n'+log.read_text()[-3000:])
            time.sleep(.01)
        frames = json.loads(trace.read_text())
        assert len(frames) == sum(x[0] for x in commands), name
        return frames
    with log.open('w') as sink:
        process = subprocess.Popen(command, stdout=sink, stderr=subprocess.STDOUT,
                                   env=dict(os.environ, HOME=str(work)))
        try:
            yield run
        finally:
            send(['quit'])
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
    if process.returncode or 'ERROR:' in log.read_text():
        raise RuntimeError(log.read_text()[-4000:])


def check(run):
    terrain = [[0,500,525,400],[525,600,110,300],[635,700,500,200],[155,350,45,150]]
    beetle = dict(id='shell_beetle', uid='bug', x=400, y=500,
                  escape_path=[[100,0],[150,100],[210,100],[270,200]])
    room = dict(solids=terrain, enemies=[beetle], entrance={'left':[215,482]}, coins=[])
    def bug(frame):
        return frame['enemies'][0]
    def first(frames,event):
        return next(f for f in frames if event in f['events'])
    alarm = run('alarm',room,[[180,'']])
    assert [bug(first(alarm,'bug:'+k))['state'] for k in ('rear','run','hop','land','drop','rest')] == [
        'rear','run','hop','dash','drop','rest']
    assert bug(alarm[-1])['startled'] and bug(alarm[-1])['y'] == 700
    guard = run('guard',room,[[8,''],[100,'F',1,-.10]])
    assert bug(first(guard,'bug:block'))['hp'] == bug(guard[-1])['hp'] == 9
    exposed = run('tuck',room,[[8,''],[20,'F',1,0],[100,'F',1,0]])
    assert bug(first(exposed,'bug:tuck'))['hp'] == 8
    assert bug(first(exposed,'bug:block'))['tuck'] > 0
    assert bug(first(exposed,'bug:emerge'))['hp'] == 8
    shots = [[8,'']]+[[74,'F',1,0]]*9+[[120,'']]
    death = run('death',room,shots)
    assert bug(first(death,'bug:empty'))['dead']
    assert (bug(death[-1])['x'],bug(death[-1])['y'],bug(death[-1])['hp']) == (670,700,0)
    assert alarm == run('repeat',room,[[180,'']]), 'server leaked memory or state'
    pin = run('pin',dict(room, entrance={'left':[400,390]}),[[100,'']])
    assert bug(pin[-1])['pinned'] and pin[-1]['floor'] and abs(pin[-1]['y']-440)<.2
    revisit = dict(room, entrance={'left':[670,502]}, enemies=[dict(beetle, dead=True)])
    empty = run('empty',revisit,[[95,''],[5,'D'],[30,'']])
    assert bug(empty[0])['state'] == 'empty' and empty[94]['floor'] and abs(empty[94]['y']-640)<.2
    assert empty[-1]['floor'] and abs(empty[-1]['y']-682)<.2 and empty[-1]['hp']==5
    live = run('settled',dict(revisit, enemies=[dict(beetle, settled=True)]),[[60,'']])
    assert bug(live[0])['state'] == 'rest' and bug(live[0])['hp']==9 and live[-1]['floor']
    print('beetle: raised shell, escape, blocked shot, tuck and death, live and empty support, drop-through, memory isolation')

    def deck(frame):
        return frame['devices']['deck']
    seed = dict(id='platform.windchime_dandelion',uid='deck',x=400,y=500,
                params=dict(platform_size=[160,24],route=[[90,0],[160,-60]]))
    room = dict(entrance={'left':[400,470]},devices=[seed])
    drift = run('drift',room,[[100,''],[15,'JR'],[65,'R']])
    assert all(deck(f)['loaded'] for f in drift[:100])
    assert drift[99]['x']>460 and 39 < deck(drift[99])['sink'] < 41
    assert 'jump' in drift[100]['events'] and not deck(drift[100])['loaded']
    assert deck(drift[120])['sink'] < 30 and deck(drift[-1])['sink']==0
    lift = dict(seed,params=dict(platform_size=[160,24],endpoint=[0,-180],period=4))
    roof = run('roof',dict(room,devices=[lift],solids=[[150,350,500,20]]),[[200,'']])
    assert deck(roof[110]) == deck(roof[-1]) and deck(roof[-1])['loaded']
    assert min(f['y'] for f in roof)>=388 and roof[-1]['y']<400
    spikes = dict(id='hazard.spikes',params=dict(bounds=[520,350,80,300]))
    reset = run('reset',dict(room,devices=[seed,spikes]),[[60,''],[40,'R'],[30,'']])
    respawn = first(reset,'return')
    assert deck(respawn)['sink']==deck(respawn)['clock']==0 and respawn['hp']==4
    print('dandelion: loaded drift, sink, jump, rise, overhead obstruction and section reset')

    rail = dict(id='platform.shot_rail',uid='deck',x=400,y=500,
                params=dict(platform_size=[320,24],stations=[[0,0],[192,0]]))
    room = dict(room,devices=[rail])
    trip = run('trip',room,[[15,''],[24,'F',1,0],[74,'F',-1,0],[24,'F',1,0],[100,'F',-1,0]])
    hits = [f for i,f in enumerate(trip) if i>0 and deck(f)['hits']>deck(trip[i-1])['hits']]
    assert [deck(f)['destination'] for f in hits]==[1,1,1,0] and all(deck(f)['flash']>0 for f in hits)
    assert 0<deck(hits[1])['progress']<1 and deck(hits[2])['station']==1
    assert all(deck(f)['loaded'] for f in trip) and abs(trip[108]['x']-592)<.2
    assert deck(trip[-1])['station']==0 and abs(trip[-1]['x']-400)<.2
    wall = run('wall',dict(room,solids=[[647,460,60,100]]),[[15,''],[150,'F',1,0]])
    assert 400 < deck(wall[-1])['x'] <= 487 and deck(wall[90])==deck(wall[-1])
    assert wall[-1]['floor'] and wall[-1]['hp']==5
    settle = run('settle',room,[[15,''],[78,'F',1,0],[30,'F',-1,0]])
    second = next(f for f in settle if deck(f)['hits']==2)
    assert deck(second)['settle']>0 and deck(settle[-1])['destination']==1
    print('rail: directional hit, moving and settling lock, end stop, return trip, rider, side obstruction')

    sticky = dict(id='surface.motion',params=dict(bounds=[0,500,165,40]))
    ice = dict(id='surface.motion',params=dict(surface_mode='ice',bounds=[165,500,250,40]))
    room = dict(devices=[sticky,ice],entrance={'bottom':[100,482]})
    seam = run('seam',room,[[5,''],[45,'R'],[10,''],[7,'R'],[10,'L']],'bottom')
    assert all(f['floor'] for f in seam) and seam[0]['vy']==0
    assert seam[15]['vx']==130 and seam[45]['vx']==260
    assert seam[50]['vx']>seam[51]['vx']>seam[54]['vx']>seam[55]['vx']==0
    assert seam[67]['vx']>0 and seam[69]['vx']<0
    jump = run('jump',room,[[5,''],[15,'R'],[10,'JR']],'bottom')
    assert jump[19]['vx']==130 and jump[20]['vx']==260 and not jump[20]['floor']
    print('motion: bottom spawn, sticky, ice, braking, reversal and takeoff')

    spawn = run('bottom',dict(solids=[[230,1110,96,24]],coins=[]),[[10,'']],'bottom')
    assert spawn[0]['x']==278 and abs(spawn[0]['y']-1092)<.2 and spawn[0]['vy']==0
    floor = [[0,1043,1920,128]]
    chime = dict(solids=floor,enemies=[dict(id='chime_target',x=72,y=1000)],coins=[])
    response = run('chime',chime,[[15,''],[20,'J'],[1,'F',0,1],[17,''],[1,'F',0,1],[95,'']])
    assert [f['t'] for f in response if 'shot' in f['events']]==[35,53]
    wind = dict(id='zone.environment',params=dict(bounds=[620,250,560,900],wind_acceleration=3200,wind_speed_cap=1020))
    fall = run('wind',dict(devices=[wind]),[[60,'']],'top')
    assert fall[40]['wind_y']==-1020 and fall[40]['vy']==-220
    print('legacy: left and top default spawns, chime and wind')


if __name__=='__main__':
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument('game',type=Path,help='isolated Godot project with lab/ installed')
    parser.add_argument('--out',type=Path,help='keep fixtures, traces and log in this folder')
    args=parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        work=(args.out or Path(tmp)).resolve()
        work.mkdir(exist_ok=True,parents=True)
        with host(args.game.resolve(),work) as run:
            check(run)

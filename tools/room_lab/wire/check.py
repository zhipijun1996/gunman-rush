"""Replay independent probes through the lab's Godot host. No imported rooms."""
from pathlib import Path
import json, os, subprocess, time
HERE = Path(__file__).resolve().parent
GAME = Path(os.getenv("M88_GAME", HERE.parents[1]/"game"))
P = HERE/"fixtures"
P.mkdir(exist_ok=True)
R = HERE/"results"
R.mkdir(exist_ok=True)
REQUEST = R/"next"
FLOOR = [[0,1043,1920,128],[0,820,56,223]]
SHOT = [[20,""],[1,"F",1,0],[110,""]]
def dev(name,uid,x=0,y=0,**params):
    return dict(id=name,uid=uid,x=x,y=y,params=params)
def crate(weight=True):
    return dev("terrain.push_crate","box",160,1011,pressure_weight=weight)
def press(x,w,hold=0.6):
    sinks=[{"target":uid,"input":"set_active","output":port}
           for uid,port in (("held","active"),("now","occupied"))]
    return [dev("switch.pressure","pad",x,1049,plate_size=[w,12],accepted_load="player_and_marked_weight",release_hold_s=hold,links=sinks),
            dev("hazard.retracting_spikes","held",mode="signal",bounds=[670,1019,96,24]),
            dev("hazard.retracting_spikes","now",mode="signal",bounds=[800,1019,96,24])]
def bomb(uid,x,**params):
    return dev("hazard.explosive_container",uid,x,1019,**params)
def mist(uid,x,w,k,factions):
    return dev("zone.projectile_drag",uid,bounds=[x,920,w,120],speed_scale=k,factions=factions)
def lure(**params):
    return dev("interaction.sound_lure","charm",260,986,**params)
def enemy(name,x,y=1025):
    return dict(id=name,x=x,y=y)
def put(path, value):
    tmp=path.with_suffix(".tmp")
    tmp.write_text(json.dumps(value,ensure_ascii=False))
    tmp.replace(path)
def replay(name, devices, commands=SHOT, enemies=(), solids=FLOOR):
    room, keys, output = P/(name+".room.json"), P/(name+".input.json"), R/(name+".trace.json")
    put(room,dict(solids=solids,devices=devices,enemies=enemies))
    put(keys,commands)
    output.unlink(missing_ok=True)
    put(REQUEST,["left",str(keys),str(output),"room="+str(room)])
    start=time.monotonic()
    while not output.exists():
        if host.poll() is not None or time.monotonic()-start > 35:
            raise RuntimeError(f"{name}: inspect {R/'godot.log'}")
        time.sleep(.01)
    trace=json.loads(output.read_text())
    assert len(trace)==sum(cmd[0] for cmd in commands)
    print(name, len(trace), flush=True)
    return trace
def probes():
    split=[[0,1043,140,128],[300,1043,1620,128]]
    replay("release",press(220,160),[[20,""],[31,"R"],[60,""],[50,"R"],[100,""]],solids=split)
    replay("repress",press(220,160,1),[[20,""],[31,"R"],[35,""],[5,"J"],[65,""]],solids=split)
    for weighted in [True,False]:
        replay("push" if weighted else "unmarked",[crate(weighted),*press(300,80)],[[20,""],[78,"R"],[60,""]],solids=[[0,1043,260,128],[340,1043,1580,128]])
    replay("reset_neutral",[crate(),*press(300,80),dev("hazard.spikes","danger",bounds=[230,1019,24,24])],[[20,""],[73,"R"],[70,""]],solids=[[0,1043,260,128],[340,1043,1580,128]])
    replay("reset",[crate(),*press(300,80),dev("hazard.spikes","danger",bounds=[230,1019,24,24])],[[20,""],[78,"R"],[65,""]],solids=[[0,1043,260,128],[340,1043,1580,128]])
    replay("stop",[crate()],[[20,""],[160,"R"],[30,""]],solids=FLOOR+[[340,890,48,153]])
    replay("fall",[crate()],[[20,""],[115,"R"],[40,""]],solids=[[0,1043,230,128],[230,1200,800,128]])
    for chain in [True,False]:
        replay("chain" if chain else "isolated",[bomb("a",145),bomb("b",235,chain_enabled=chain)],enemies=[enemy("chime_target",303,1020)])
    replay("shared",[bomb("a",145),bomb("b",165,fuse_s=0.01)],enemies=[enemy("chime_target",215,1020)])
    for actors in [["player"],["enemy"]]:
        replay("mist_"+actors[0],[mist("a",150,120,.5,actors),mist("b",190,48,.25,actors)],[[20,""],[1,"F",1,0],[60,""]])
    for actors in [["enemy"],["player"]]:
        replay("sentry_"+actors[0],[mist("a",202,127,.5,actors)],[[20,""],[25,"R"],[180,""]],enemies=[enemy("plains_sentry",410)])
    patrol = [enemy("plains_patrol",405)]
    lure_cmd=[[20,""],[1,"F",188,-39],[20,""],[1,"F",188,-39],[25,""],[1,"F",1,0],[140,""]]
    replay("combined",[lure(),mist("fog",115,70,.5,["player"]),bomb("a",302),dev("terrain.push_crate","box",522,1011,pressure_weight=True),*press(599,56)],
           [[20,""],[1,"F",188,-39],[22,""],[1,"F",1,0],[52,""],[128,"R"],[55,""]],patrol,solids=[[0,1043,571,128],[627,1043,1300,128],FLOOR[1]])
    replay("investigate",[lure()],lure_cmd,patrol)
    replay("hold",[lure(investigation_s=0.5)],[[20,""],[1,"F",188,-39],[210,""]],patrol)
    replay("quiet",[lure(audible_radius=60)],lure_cmd,patrol)
    replay("gap",[lure()],lure_cmd,patrol,solids=[[0,1043,290,128],[390,1043,1400,128],FLOOR[1]])
    replay("mat",[dev("interaction.sound_lure","charm",220,1043,bounds=[140,1043,160,16],trigger_mode="ground_contact")],[[20,""],[32,"R"],[60,""]],patrol,solids=split)
if __name__=="__main__":
    REQUEST.unlink(missing_ok=True)
    os.environ["HOME"]=str(HERE/"home")
    Path(os.environ["HOME"]).mkdir(exist_ok=True)
    with (R/"godot.log").open("w") as log:
        host=subprocess.Popen([os.getenv("GODOT","godot"),"--headless","--fixed-fps","60","--path",str(GAME),"-s","res://lab/boot.gd","--","server="+str(REQUEST)],stdout=log,stderr=log)
        try:
            probes()
        finally:
            put(REQUEST,["quit"])
            try: host.wait(timeout=5)
            except subprocess.TimeoutExpired: host.kill(); host.wait()
    assert host.returncode==0 and "ERROR" not in (R/"godot.log").read_text()
    from verify import verify
    verify(R)

"""Physics assertions for check.py, independent of trace field ordering."""
import json, math
from pathlib import Path

def verify(folder):
    def run(name):
        result=json.loads((folder/(name+".trace.json")).read_text())
        assert all(row["t"]==t for t,row in enumerate(result)),name
        return result
    def parts(name):
        return [i["devices"] for i in run(name)]
    def first(seq,condition):
        return next(i for i,x in enumerate(seq) if condition(x))
    def near(x,y):
        return abs(x-y) < 0.05

    info={}
    release=parts("release")
    for name in ("release","repress","push","unmarked","combined","reset","reset_neutral"):
        for i in parts(name):
            assert i["pad"]["active"] == i["pad"]["sent_active"] == i["held"]["target"]
            assert i["pad"]["occupied"] == i["pad"]["sent_occupied"] == i["now"]["target"]
    off=max(t for t,d in enumerate(release) if d["pad"]["occupied"])+1
    held_off=max(t for t,d in enumerate(release) if d["pad"]["active"])+1
    assert held_off-off in (35,36)
    assert release[off+15]["now"]["extension"]==0 and release[off+15]["held"]["extension"]==1
    assert release[-1]["held"]["extension"]==0
    jump=parts("repress")
    assert jump[82]["pad"]["occupied"] and not jump[93]["pad"]["occupied"] and jump[110]["pad"]["occupied"]
    assert all(d["held"]["extension"]==1 for d in jump[82:])
    info["pad"]={"unloaded_frame":off,"deactivated_frame":held_off,"seam_contacts":[t for t in range(1,off) if release[t]["pad"]["occupied"]!=release[t-1]["pad"]["occupied"]]}

    push=parts("push")
    assert all(i["x"]+12<260 for i in run("push"))
    assert first(push,lambda d:d["pad"]["occupied"])<first(push,lambda d:d["held"]["extension"]==1)
    assert push[-1]["pad"]["active"] and not any(d["pad"]["active"] for d in parts("unmarked"))
    assert all(a["box"]==b["box"] for a,b in zip(push,parts("unmarked")))
    assert all(near(d["box"]["x"],push[-1]["box"]["x"]) for d in push[98:])
    assert near(push[70]["box"]["x"]-push[40]["box"]["x"],50)
    assert near(parts("stop")[-1]["box"]["x"],308)
    assert all(i["x"]+44<i["devices"]["box"]["x"]+.05 for i in run("stop"))
    fall=parts("fall")
    assert any(not d["box"]["grounded"] and d["box"]["fall_speed"]>0 for d in fall)
    assert near(fall[-1]["box"]["y"],1168) and fall[-1]["box"]["grounded"]
    info["box"]={"press":first(push,lambda d:d["pad"]["occupied"]),"exposed":first(push,lambda d:d["held"]["extension"]==1),"stop_x":push[-1]["box"]["x"]}
    for name in ("reset","reset_neutral"):
        t=first(run(name),lambda i:"return" in i["events"])
        reset=parts(name)
        assert reset[t-1]["pad"]["active"] and not reset[t]["pad"]["active"]
        assert reset[t]["box"]["x"]==160 and reset[t]["held"]["phase"]=="retracted"
        assert reset[-1]["box"]["x"]==reset[t+1]["box"]["x"]
        assert near(reset[-1]["box"]["x"],160 if name=="reset_neutral" else 160+100/60)
        info[name]={"frame":t,"next_x":reset[t+1]["box"]["x"]}

    for name,expected in [("chain",8),("isolated",9),("shared",7)]:
        r=run(name)
        def phase(uid,stage):
            return first(r,lambda x:x["devices"][uid]["stage"]==stage)
        lit,spent=phase("a","warning"),phase("a","spent")
        assert "shot" in r[20]["events"] and lit>20 and 27<=spent-lit<=28
        assert all(row["hp"]==5 for row in r[:spent]) and all(row["hp"]==4 for row in r[spent:])
        assert r[0]["enemies"][0]["hp"]==9 and r[-1]["enemies"][0]["hp"]==expected
        second=None
        if name=="isolated":
            assert all(row["devices"]["b"]["stage"]=="intact" for row in r)
        else:
            second=phase("b","spent")
            if name=="shared": assert second==spent
            else: assert phase("b","warning")==spent and second-spent in (26,27,28)
            assert all(row["enemies"][0]["hp"]==9 for row in r[:second])
            assert all(row["enemies"][0]["hp"]==expected for row in r[second:])
        info[name]={"ignited":lit,"spent":spent,"second":second,"player_hp":4,"target_hp":expected}

    for name,idx,speeds in [("mist_player",[22,25,32,38,43],[20,10,5,10,20]),("mist_enemy",[22,25,32],[20]*3),
                            ("sentry_enemy",[80,112,155],[4,2,4]),("sentry_player",[80,95,125],[4]*3)]:
        r=parts(name)
        def xy(t):
            s=r[t]["a"]["rounds"][0]
            assert s["faction"]==("enemy" if name.startswith("sentry") else "player")
            return (s["x"],s["y"])
        measured=[math.dist(xy(t),xy(t-1)) for t in idx]
        assert all(near(v,a) for v,a in zip(measured,speeds)), (name,measured)
        info[name]={"frames":idx,"step_px":[round(v,3) for v in measured]}

    inv=run("investigate")
    def investigating(row):
        return bool(row["devices"]["charm"]["investigating"])
    hit=first(inv,lambda i:i["enemies"][0]["hp"]<9)
    start=first(inv,investigating)
    assert inv[start]["enemies"][0]["x"]>inv[hit-1]["enemies"][0]["x"]
    assert investigating(inv[hit-1]) and not investigating(inv[hit])
    assert inv[55]["devices"]["charm"]["hits"]==2 and inv[-1]["devices"]["charm"]["serial"]==1
    for name in ("quiet","gap"):
        assert parts(name)[-1]["charm"]["serial"]==1 and not any(map(investigating,run(name)))
    hold=run("hold")
    assert abs(hold[170]["enemies"][0]["x"]-260)<=1 and investigating(hold[170]) and not investigating(hold[190])
    assert parts("mat")[-1]["charm"]["hits"]==0 and any(map(investigating,run("mat")))
    info["investigate"]={"start":start,"direct_hit_cancels":hit}
    joint=run("combined")
    ring=first(joint,investigating)
    blast=first(joint,lambda row:row["devices"]["a"]["stage"]=="spent")
    active=first(joint,lambda row:row["devices"]["pad"]["active"])
    exposed=first(joint,lambda row:row["devices"]["held"]["extension"]==1)
    assert start<ring<blast<active<exposed
    assert joint[blast-1]["enemies"][0]["hp"]==9 and joint[blast]["enemies"][0]["hp"]==8
    assert investigating(joint[blast]) and investigating(joint[blast+10])
    assert joint[active]["x"]+12<571 and joint[active]["devices"]["box"]["x"]+32>571
    info["combined"]={"ring":ring,"blast":blast,"investigation_survives_blast":True,"active":active,"exposed":exposed}
    (folder/"summary.json").write_text(json.dumps(info,indent=2)+"\n")
    print("PASS",folder/"summary.json")
if __name__=="__main__":
    verify(Path(__file__).resolve().parent/"results")

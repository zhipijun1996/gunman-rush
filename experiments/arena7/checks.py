"""Run against a boundary.sh output folder, using only trace and slot evidence."""
import hashlib
import json
import sys
from pathlib import Path

folder = Path(sys.argv[1])
room_file = folder / 'room.json'
room = json.loads(room_file.read_text())
ident = hashlib.sha256(room_file.read_bytes()).hexdigest()
assert ident.startswith(folder.parent.name)
waves = room['sites']['enc_P07']['waves']
flag = 'encounter_P07_clear'
rows, slots = [], {}
for t, (trace, extra) in enumerate(zip((folder/'trace.ndjson').open(), (folder/'events.ndjson').open(), strict=True)):
    a, b = json.loads(trace), json.loads(extra)
    assert a['t'] == b['t'] == t and a['room'] == b['room']
    r = {**a, **b}
    rows.append(r)
    if 'save' in r:
        data = (folder/f'slot-{t}.json').read_bytes()
        assert hashlib.sha256(data).hexdigest() == r['save']
        slots[t] = json.loads(data)['payload']

def first(test, start=0):
    return next(r for r in rows[start:] if test(r))

def gates(r, opened):
    return len(r['gates']) == 2 and all(
        gate['open'] == opened and bool(gate['layer']) != opened for gate in r['gates'].values())

def first_wave(start):
    seal = first(lambda r:r.get('sealed'),start)
    assert seal['active'] and seal['wave']==0 and not seal['enemies']
    spawn = first(lambda r:r['wave']==1, seal['t'])
    assert set(spawn['enemies']) == set(waves[0])
    assert all(not e['dead'] for e in spawn['enemies'].values())
    assert all(gates(r,False) and r['active'] and r['warning']>0 for r in rows[seal['t']:spawn['t']])
    assert gates(spawn,False)
    return seal['t'],spawn['t']

def death():
    assert any(r["phase"]=="back" and r["wall"] and r["input"]["x"]<0 and r["sealed"] for r in rows)
    seal, spawn = first_wave(0)
    dead = first(lambda r:r['hp']==0)
    assert dead['t']>spawn and dead['abandon'] and not dead['active'] and gates(dead,True)
    assert all(r['sealed'] and gates(r,False) for r in rows[seal:dead['t']])
    respawn = first(lambda r:r['phase']=='respawn')
    assert respawn['room']==rows[0]['rest']['room'] and respawn['hp']==rows[0]['hp']
    retry = first(lambda r:r['phase']=='retry')
    assert retry['room']=='P07' and retry['entry']=='d006' and retry['gun']
    assert retry['gates']==rows[0]['gates'] and not retry['enemies'] and not retry['wave']
    again, spawn2 = first_wave(retry['t'])
    assert all(not r['clear'] and r['gold']==rows[0]['gold'] for r in rows)
    for p in slots.values():
        assert flag not in p['flags'] and flag not in p['receipts']
        assert p['services']['gold']==slots[0]['services']['gold']
        assert not set(p['enemies']).intersection(sum(waves,[]))
    assert slots[max(slots)]['cycle']==slots[0]['cycle']+1
    return dict(seal=seal,first=spawn,dead=dead['t'],respawn=respawn['t'],rest=respawn['room'],
                retry=retry['t'],reseal=again,restart=spawn2)


def phase(name):
    return [r for r in rows if r['phase']==name]

def win():
    seal, spawn = first_wave(0)
    warning = first(lambda r:r['wave']==1 and r['warning']>0)
    spawn2 = first(lambda r:r['wave']==2)
    release = first(lambda r:r.get('released'))
    assert all(r['active'] and gates(r,False) for r in rows[seal:release['t']])
    assert all(e['dead'] for e in warning['enemies'].values())
    assert all(r['warning']>0 and not r['clear'] and r['wave']==1 for r in rows[warning['t']:spawn2['t']])
    touchdown = first(lambda r:r['wall'] and r['input']['x']<0, warning['t'])
    assert touchdown['t'] < spawn2['t']
    assert any(r['input']['use'] for r in rows[warning['t']:spawn2['t']])
    assert set(spawn2['enemies'])==set(sum(waves,[]))
    assert all(not spawn2['enemies'][key]['dead'] for key in waves[1])
    assert all(e['dead'] for e in release['enemies'].values())
    assert not release['pending'] and not release['active'] and gates(release,True)
    assert any(r['prompt'] and r['ground'] for r in phase('decline'))
    assert all(not r['input']['use'] and r['room']=='P07' and gates(r,True)
               for r in rows[release['t']:phase('accept')[0]['t']])
    bypass = phase('bypass')
    assert max(r['x'] for r in bypass)>=room['exits']['d007']['point'][0]
    blocked = bypass[-1]
    assert blocked['error']=='passage_requirements_unmet' and not blocked['crossing']
    assert blocked['attempts'] == release['attempts']+1
    assert phase('return')[-1]['prompt'] and phase('return')[-1]['ground']
    assert phase('accept')[0]['input']['use']
    commit = first(lambda r:r['clear'])
    assert commit['phase']=='accept'
    assert all(r['gold']==0 for r in rows[:commit['t']])
    assert all(r['clear'] and r['gold']==35 for r in rows[commit['t']:])
    assert commit['t'] in slots
    receipt = slots[commit['t']]['receipts'][flag]
    for t,p in slots.items():
        assert p['services']['gold']==(0 if t<commit['t'] else 35)
        assert p['flags'].count(flag)==int(t>=commit['t'])
        assert p['receipts'].get(flag)==(receipt if t>=commit['t'] else None)
    assert phase('exit')[-1]['room']=='P08' and phase('exit')[-1]['entry']=='d007'
    for name in ['repeat','visit','load']:
        assert sum(r['input']['use'] for r in phase(name))==3
        assert all(not r.get('prompt') and abs(r['x']-1878)<6 and r['ground']
                   for r in phase(name) if r['input']['use'])
    for name in ['visit','load']:
        visit = [r for r in phase(name) if r['room']=='P07']
        assert visit[0]['entry']=='d007' and abs(visit[-1]['x']-1150)<6
        assert all(not r['active'] and not r['wave'] and not r['enemies'] and gates(r,True)
                   and r['carrier']['east_lift']['sink']==0 for r in visit)
    return dict(seal=seal,first=spawn,warning=warning['t'],blocked_west=touchdown['t'],
                second=spawn2['t'],released=release['t'],blocked_east=blocked['t'],
                accept=commit['t'],exit=phase('exit')[-1]['t'],revisit=phase('visit')[-1]['t'],
                reload=phase('load')[0]['t'],receipt=receipt)

result = {'death':death,'win':win}[folder.name]()
summary = dict(room_sha256=ident,case=folder.name,ticks=len(rows),slots=list(slots),**result)
(folder/'result.json').write_text(json.dumps(summary, indent=2)+'\n')
print(json.dumps(summary))

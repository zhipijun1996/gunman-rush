"""Audit actual controller traces, challenge states and three exported cuts."""
import csv
import hashlib
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'build/crosswind'


def read(path):
    with path.open() as file:
        return list(csv.DictReader(file))


def events(path):
    return json.loads((path/'events.json').read_text())


def actor_samples(folder):
    return [json.loads(line) for line in (folder/'frames.ndjson').read_text().splitlines()]


def validate():
    if not __debug__:
        raise RuntimeError("Validation requires assertions")
    data = {}
    for name, target in dict(show=2, skip=0, recover=2, miss=2, retry=2, low=1, **{'return':2}).items():
        folder = OUT / f'grey-{name}-sim'
        seq = read(folder/'trace.csv')
        data[name] = seq
        assert [int(row['tick']) for row in seq] == list(range(len(seq))), name
        assert int(seq[-1]['exit']) == target, name
        records = events(folder)
        clears = [ev['tick'] for ev in records if ev['kind']=='confirm']
        defeats = [ev['tick'] for ev in records if ev['kind']=='defeat']
        if target:
            assert len(clears)==1 and len(defeats)==2 and defeats[-1]<clears[0], name
        else:
            assert not clears and len(defeats)==1 and seq[-1]['cleared']=='0'
        controls = read(folder/'inputs.csv')
        hp = min(float(r['hp']) for r in controls)
        if name in ('miss','low','retry'):
            assert hp < 5, name
        print(name, len(seq), 'frames, defeated at', defeats, 'confirm', clears,
              'min hp', hp, 'exit', target)
    assert data['recover'][:len(data['skip'])]==data['skip']
    assert {'1','2'} <= {r['exit'] for r in data['return']}
    art = OUT/'art-show-film'
    grey = OUT/'grey-show-film'
    keys = OUT/'art-show-keys'
    low = OUT/"art-low-film"
    for folder in (grey,art,keys,low):
        route = "low" if folder == low else "show"
        assert 'ERROR:' not in (folder/'run.log').read_text()
        assert read(folder/'trace.csv')==data[route]
        assert events(folder)==events(OUT/f'grey-{route}-sim')
        assert all(row['actor']['formal'] and not row['actor']['marker_visible']
                   for row in actor_samples(folder))
    for folder in (art,grey,low,keys,OUT/'art-probe-atlas',OUT/'grey-probe-atlas'):
        subprocess.run(['sha256sum','--quiet','-c',str(folder/'source.sha')],cwd=ROOT,check=True)
    for folder in (grey,art,low):
        route = 'low' if folder == low else 'show'
        assert [r['tick'] for r in actor_samples(folder)]==list(range(0,len(data[route]),2))
        stream,=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams',
            '-of','json',str(folder/'take.mp4')]))['streams']
        assert (stream['width'],stream['height'])==(1280,720)
        assert stream['codec_name']=='h264' and stream['r_frame_rate']=='30/1'
        assert int(stream['nb_frames'])==len(actor_samples(folder))
    print('identical motion, camera and encounter events. SHA-256',
          hashlib.sha256((art/'trace.csv').read_bytes()).hexdigest())


if __name__=='__main__':
    validate()

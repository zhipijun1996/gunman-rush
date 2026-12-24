"""Transcode an uninterrupted frame range from Godot, retaining M51's timeline checks.
python3 tools/m56/render.py build/m56/capture/take1/beetle
Tick ranges are half open. Tick zero is the first M5 input. Never overwrite media.
"""
import csv
import hashlib
import json
import re
import shlex
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

take = Path(sys.argv[1])
lo, hi = 98, 698
name = take.name
assert name == 'beetle' and lo%2 == hi%2 == 0
root = take.parent.parent.parent
dest = take / 'render'
dest.mkdir()
media = root/'media'
media.mkdir(exist_ok=True)
blind = root/'anon'
log = (take/'log').read_text()
source = Path((take/'avi').read_text().strip())
film = dest/f'{name}.mp4'
source_check = dict(s.split('=',1) for s in (take/'verified.txt').read_text().splitlines())
assert source_check['exact_match'] == 'True'
assert (take/'before.sha256').read_bytes() == (take/'after.sha256').read_bytes()
records = {'source_check':source_check,
           'verify_command':shlex.join(['python3','tools/m55/verify_source.py',source_check['commit'],str(take)])}
assert (take/'status').read_text().strip() == '0'
assert 'ERROR:' not in log and 'SCRIPT ERROR' not in log
assert 'Done recording movie' in log


def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def run(*cmd):
    with (dest/'commands.log').open('a') as f:
        print(shlex.join(map(str, cmd)), file=f)
        result = subprocess.run(cmd, stdout=subprocess.PIPE)
        print(f'Exit {result.returncode}', file=f)
        result.check_returncode()
        return result.stdout


def ffmpeg(*cmd):
    return run('ffmpeg', '-v', 'error', '-n', '-threads', '2', *cmd)


def probe(path):
    data = json.loads(run('ffprobe', '-v', 'error', '-count_frames', '-show_entries',
                          'stream=codec_type,codec_name,start_time,duration,width,height,avg_frame_rate,nb_read_frames,channels,sample_rate',
                          '-of', 'json', path))['streams']
    v, a = data
    n = int(v['nb_read_frames'])
    assert v['width'] == 1280 and v['height'] == 720 and v['avg_frame_rate'] == '30/1'
    assert a['sample_rate'] == '48000' and a['channels'] == 2
    assert all(float(track['start_time']) == 0 for track in data)
    assert abs(float(v['duration']) - n/30) < 1e-5
    pts = json.loads(run('ffprobe', '-v', 'error', '-show_entries',
                         'packet=stream_index,pts_time,duration_time', '-of', 'json', path))['packets']
    times = sorted(float(p['pts_time']) for p in pts if p['stream_index'] == 0)
    assert len(times) == n and all(abs(t-i/30) < 1e-5 for i, t in enumerate(times))
    audio = [p for p in pts if p['stream_index'] == 1]
    for last, p in zip(audio, audio[1:]):
        assert abs(float(last['pts_time']) + float(last['duration_time']) - float(p['pts_time'])) < 1e-4
    assert abs(float(audio[-1]['pts_time']) + float(audio[-1]['duration_time']) - n/30) <= 1/30
    records[path.name] = data
    return n


def samples(path, offset):
    buf = ffmpeg('-ss', f'{offset/30:.8f}', '-i', path, '-t', str(count/30),
                 '-vn', '-ac', '1', '-f', 'f32le', '-')
    return np.frombuffer(buf, dtype='<f4')


def extract(path, offset):
    expr = '+'.join(f'eq(n\\,{i})' for i in chosen)
    buf = ffmpeg('-ss', f'{offset/30:.8f}', '-i', path,
                 '-vf', 'select='+expr, '-vsync', '0', '-frames:v', str(len(chosen)),
                 '-threads', '1', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-')
    stride = 1280*720*3
    assert len(buf) == len(chosen)*stride
    return {i:Image.frombytes('RGB',(1280,720),buf[j*stride:(j+1)*stride])
            for j,i in enumerate(chosen)}


route = json.loads((take/'route.json').read_text())
with (take/'trace.csv').open() as f:
    trace = list(csv.DictReader(f))
assert hi <= len(trace) == sum(row['n'] for row in route)
origin = int(trace[0]['frame'])
for i, row in enumerate(trace):
    assert int(row['tick']) == i and int(row['frame']) == origin+i//2 and row['room']=='P06'
gold = [(i, int(row['gold'])) for i, row in enumerate(trace)
        if not i or row['gold'] != trace[i-1]['gold']]
events = re.findall(r'^(?:CUE|SHOT|EVENT) .+$', log, re.M)
cues = re.findall(r'^CUE tick=(\d+) frame=(\d+) (\w+)$', log, re.M)
assert [item[2] for item in cues if item[2] != 'step'] == [
    'rear','run','hop','land','drop','rest','block','tuck','block','peek','emerge','empty']
assert all(float(row['hp']) == 5 for row in trace)
assert 'empty shell_hp=0.0 support=true' in log and float(trace[-1]['y']) < 1250
assert 'rest shell_hp=4.0' in log and 'watch shell_hp=9.0' in log
assert len(re.findall(r'^SHOT ',log,re.M)) == sum('fire' in row for row in route)
initial = take/'observed.json'
if not initial.is_file():
    initial, = (take/'data').rglob('m5_preview_*.json.backup')
entry = json.loads(initial.read_text())['payload']
assert entry['entry'] == 'd005' and entry['room'] == 'P06' and entry['hp'] == 5
assert entry['flags'] == ['p01_awake','gun'] and not entry['services']['equipped']
records['entry'] = {key:entry[key] for key in ('entry','room','flags','hp','content_version')}
ticks = [98,162,268,298,316,340,350,364,404,430,440,460,510,548,566]
cover = lo
start, count = origin + lo//2, (hi-lo)//2
points = sorted({(t-lo)//2 for t in ticks})
poster = (cover-lo)//2
assert 10 <= len(points) <= 15 and points == sorted(set(points)), points
chosen = sorted({0,count-1,poster,*points})
assert chosen[0] == 0 and chosen[-1] == count-1
draws = list(map(int, re.findall(r'^DRAW (\d+)', log, re.M)))
assert all(i in draws for i in range(start,start+count))
assert digest(source) == (take/'avi.sha256').read_text().split()[0]
records.update(source=str(source), start=start, frames=count, seconds=count/30, origin=origin,
               ticks=[lo,hi], stills=points, poster=poster, events=events, currency=gold,
               draw_range=[draws[0],draws[-1]], raw_seconds=[start/30,(start+count)/30],
               method='M5 WorldShell P06, fresh save, scripted touch input at 60 Hz. Default follow camera, HUD and original stereo game sound. First render delayed for preroll. No internal cuts, no mobile device.',
               frame_guide='Half-open interval of zero-based ticks from first input. Stills and poster are MP4 frame indices. Start is the AVI frame index at the cut.',
               capture_command=(take/'replay').read_text(), capture_status=0,
               render_command=shlex.join(['python3']+sys.argv),
               engine=json.loads((take/'identity.json').read_text()),
               commit=source_check['commit'], head_before=(take/'before.commit').read_text().strip(),
               head_after=(take/'after.commit').read_text().strip(), changes=(take/'changes.diff').read_text())
records['cue_times'] = [
    dict(cue=cue,tick=int(tick),avi_frame=int(frame),avi_seconds=int(frame)/30,mp4_seconds=(int(frame)-start)/30)
    for tick, frame, cue in cues]
records['coverage'] = "One P06 take. No respawn, player damage, retry or room transition. No other rooms, trial or chest demos."
print(start, count, records['cue_times'],flush=True)
assert probe(source) >= start+count
ffmpeg('-ss', f'{start/30:.8f}', '-i', source, '-t', str(count/30),
       '-vf', 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p',
       '-colorspace', 'bt709', '-c:v', 'libx264', '-crf', '15', '-threads', '2', '-preset', 'veryfast',
       '-maxrate', '11500k', '-bufsize', '8500k', '-g', '60',
       '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', film)
assert probe(film) == count and film.stat().st_size < 22000000
a,b = samples(source,start), samples(film,0)
assert len(a) == len(b) == count*1600
records['audio'] = dict(correlation=float(np.corrcoef(a,b)[0,1]), peak=float(np.abs(b).max()))
assert records['audio']['correlation'] > .95 and records['audio']['peak'] > 1e-4
raw, encoded = extract(source,start), extract(film,0)
records['frame_mae_rgb'] = {}
for i in chosen:
    error = float(np.abs(np.asarray(raw[i],dtype=np.int16)-np.asarray(encoded[i])).mean())
    records['frame_mae_rgb'][i] = round(error,4)
    assert error < 12, (i,error)
still = dest/f'{name}.jpg'
raw[poster].save(still,quality=96,subsampling=0)
blind.mkdir()
for j,i in enumerate(points,1):
    raw[i].save(blind/f'{j:02}.jpg',quality=96,subsampling=0)
for p in [film,still]:
    (media/p.name).hardlink_to(p)
records['sha256'] = {str(p):digest(p) for p in [source,Path(__file__),Path('tools/m55/verify_source.py'),film,still,*sorted(blind.iterdir()),
                      *sorted(take.glob('*')), *sorted((take/'data').rglob('*.json*'))] if p.is_file()}
records['sha256'].update({str(media/p.name):digest(media/p.name) for p in [film,still]})
records['complete'] = True
(dest/'review.json').write_text(json.dumps(records, indent=2)+'\n')
print('Complete',name,records['audio'],film.stat().st_size)

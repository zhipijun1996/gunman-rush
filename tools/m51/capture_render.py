"""Render a fresh take, verify the audio/video timeline and keep source frames."""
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

take, dest = map(Path, sys.argv[1:])
dest.mkdir(parents=True)
name = take.name
nest = name in ('nest', 'full')
log = (take/'log').read_text()
source = take/'full.avi'
film = dest/f'{name}.mp4'
records = {}
assert (take/'status').read_text().strip() == '0'
assert 'ERROR:' not in log and 'SCRIPT ERROR' not in log
assert 'Done recording movie' in log


def run(*cmd):
    with (dest/'commands.log').open('a') as f:
        print(shlex.join(map(str, cmd)), file=f)
        result = subprocess.run(cmd, stdout=subprocess.PIPE)
        print(f'Exit {result.returncode}', file=f)
        result.check_returncode()
        return result.stdout


def save(image, path):
    image.save(path, quality=96, method=5)


def ffmpeg(*cmd):
    return run('ffmpeg', '-v', 'error', '-n', '-threads', '2', *cmd)


def frame(path, i):
    rgb = ffmpeg('-ss', f'{i/30:.8f}', '-i', path, '-frames:v', '1',
                 '-threads', '1', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-')
    return Image.frombytes('RGB', (1280, 720), rgb)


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


if nest:
    route = json.loads((take/'route.json').read_text())
    with (take/'trace.csv').open() as f:
        trace = list(csv.DictReader(f))
    assert len(trace) == sum(row['n'] for row in route) == 2238
    origin = int(trace[0]['frame'])
    for i, row in enumerate(trace):
        assert int(row['tick']) == i and int(row['frame']) == origin+i//2
    gold = [(i, int(row['gold'])) for i, row in enumerate(trace)
            if not i or row['gold'] != trace[i-1]['gold']]
    rooms = [(i, row['room']) for i, row in enumerate(trace)
             if not i or row['room'] != trace[i-1]['room']]
    assert [g for i, g in gold] == [0, 5] and [room for i, room in rooms] == ['P06', 'P05']
    assert gold[-1][0] < rooms[-1][0] and 'M5 END 2238 ticks, P05' in log
    start, count = (origin+735, 300) if name == 'nest' else (origin, 1119)
    gift = int(trace[gold[-1][0]]['frame'])-start
    points = [gift+i for i in (-75, -44, -22, 3, 11, 21, 36, 55)]
    records.update(origin=origin, currency=gold, rooms=rooms, gift_frame=gift,
                   phases=re.findall(r'^PHASE .+$', log, re.M), stills=points, poster=gift+21)
    print(records, flush=True)
    blind = dest/'frames'
    blind.mkdir()
    for j, i in enumerate(points):
        shot = frame(source, start+i)
        save(shot, blind/f'{j+1:02}.webp')
        if i == gift+21:
            shot.save(dest/'poster.png')
            save(shot, dest/f'{name}.webp')
else:
    start, count = int(re.search(r'CHESTS START (\d+)', log)[1]), 90
    assert int(re.search(r'CHESTS END (\d+)', log)[1]) == start+count-1
    poses = [int(i)-start for i in re.findall(r'POSE \w+ (\d+)', log)]
    opening = [int(i)-start for i in re.findall(r'OPEN \d+ (\d+)', log)]
    assert poses == [10, 81] and opening == [18, 36, 54]
    records.update(poses=poses, opening=opening, roi=[352,330,576,180], zoom=2)
    montage = Image.new('RGB', (576,360))
    for j, pose in enumerate(('closed', 'opened')):
        key = Image.open(take/f'{pose}.png').convert('RGB')
        if not j:
            save(key, dest/f'{name}.webp')
        montage.paste(key.crop((352,330,928,510)), (0,180*j))
    save(montage.resize((1152,720), Image.Resampling.NEAREST), dest/f'{name}-detail.webp')
    points = poses + [i+4 for i in opening]
draws = list(map(int, re.findall(r'^DRAW (\d+)', log, re.M)))
assert all(i in draws for i in range(start, start+count))
records.update(source=str(source), start=start, frames=count, seconds=count/30,
               draw_range=[draws[0],draws[-1]], raw_seconds=[start/30,(start+count)/30])
assert probe(source) >= start+count
ffmpeg('-ss', f'{start/30:.8f}', '-i', source, '-t', str(count/30),
       '-vf', 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p',
       '-colorspace', 'bt709', '-c:v', 'libx264', '-crf', '16', '-threads', '2', '-preset', 'veryfast',
       '-maxrate', '1960k', '-bufsize', '1760k', '-g', '60',
       '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', film)
assert probe(film) == count and film.stat().st_size <= 3000000
a, b = samples(source, start), samples(film, 0)
assert len(a) == len(b) == count*1600
records['audio'] = dict(correlation=float(np.corrcoef(a,b)[0,1]), peak=float(np.abs(b).max()))
assert records['audio']['correlation'] > .95 and records['audio']['peak'] > 1e-4
# Compare decoded frames directly, including first/last and each action.
checks = Image.new('RGB', (800, 225*(len(points)+2)))
records['frame_mae_rgb'] = {}
for row, i in enumerate([0]+points+[count-1]):
    raw, out = frame(source,start+i), frame(film,i)
    error = float(np.abs(np.asarray(raw,dtype=float)-np.asarray(out,dtype=float)).mean())
    records['frame_mae_rgb'][i] = round(error, 4)
    assert error < 12, (i,error)
    checks.paste(raw.resize((400,225)), (0,row*225))
    checks.paste(out.resize((400,225)), (400,row*225))
checks.save(dest/'decoded.jpg', quality=93)
records['render_script_sha256'] = hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
records['complete'] = True
(dest/'review.json').write_text(json.dumps(records, indent=2)+'\n')
print(records)

"""Encode an uncut run, score with in-game music and cues at their recorded ticks."""
from pathlib import Path
import re
import subprocess
import sys

source = Path(sys.argv[1]).resolve()
target = Path(sys.argv[2]).resolve()
bank = Path(__file__).parent / 'bell'
log = (source / 'log').read_text()
result = re.search(r'AFTERWIND \w+ ok=true t=(\d+)', log)
assert result and 'ERROR:' not in log, log[-300:]
frames = (int(result[1])-1)//2
duration = frames / 30
assert all((source / f'{n:05d}.jpg').is_file() for n in range(1, frames+1))
args = ['ffmpeg', '-v', 'error', '-y', '-framerate', '30', '-start_number', '1',
        '-i', str(source / '%05d.jpg')]
layers = []
names = []
def sound(name, start, length, gain, fade=.04):
    args.extend(['-i',str(bank/(name+'.ogg'))])
    n=len(layers)+1
    fadeout=min(.7,length*.33)
    layers.append(f'[{n}:a]atrim=duration={length},asetpts=PTS-STARTPTS,volume={gain},afade=t=in:d={fade},afade=t=out:st={length-fadeout}:d={fadeout},adelay={int(start*1000)}:all=1[a{n}]')
    names.append(f'[a{n}]')

times = [int(n)/60 for n in re.findall(r'^ROOM \d (\d+)',log,re.M)]
sound('lake',0,31.98,.5)
sound('glass',0,times[0]+.8,.86)
sound('barley',times[0]-.3,times[1]-times[0]+.9,.95,.45)
sound('courtyard',times[1]-.6,duration-times[1]+.6,1,.55)
for kind, n in re.findall(r'^(EVENT|HIT|DEAD) \d (\d+)',log,re.M):
    sound(dict(EVENT='bell',HIT='drop',DEAD='note')[kind],int(n)/60,4 if kind=='EVENT' else 1,.57)
for n in re.findall(r'^LAND (?:vane|bed|loft|nest|hush|echo) (\d+)',log,re.M):
    sound('note',int(n)/60,1.35,.28)
layers.append(''.join(names)+f'amix=inputs={len(names)}:normalize=0,alimiter=limit=0.88,afade=t=out:st={duration-.6}:d=0.6[mix]')
subprocess.run(args+['-filter_complex',';'.join(layers),'-map','0:v','-map','[mix]','-t',str(duration),
                '-vf','scale=in_range=full:out_range=tv,format=yuv420p','-c:v','libx264','-g','30',
                '-threads','3','-preset','veryfast','-crf','18','-maxrate','4750k','-bufsize','6200k',
                '-c:a','aac','-ar','44100','-b:a','128k','-movflags','+faststart',str(target)], check=True)
print(frames, target, target.stat().st_size)

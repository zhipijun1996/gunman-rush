"""Decode every frame at low resolution to flag stalls, cuts and empty frames.

This checks the exports, not aesthetic or perceptual quality. Frame comparisons
are diagnostics, never an automatic approval.
"""
from pathlib import Path
import subprocess
import json
import statistics

OUT = Path(__file__).resolve().parents[2] / 'build/art15'


def read_luma(movie, rows):
    args = ['ffmpeg','-v','error','-xerror','-threads','1','-i',str(movie),'-an',
            '-filter_threads','1','-vf',f'scale=96:{54*rows}:flags=area,format=gray',
            '-f','rawvideo','-']
    samples = subprocess.check_output(args)
    size = 96 * 54
    if len(samples) != 1088 * rows * size:
        raise ValueError(f'Missing decoded frames in {movie}')
    return [[samples[i:i+size] for i in range(row*size,len(samples),size*rows)]
            for row in range(rows)]


def delta(a,b):
    return sum(abs(x-y) for x,y in zip(a,b))/len(a)


def describe(frames):
    levels = [sum(frame)/len(frame) for frame in frames]
    changes = [delta(a,b) for a,b in zip(frames,frames[1:])]
    return {'mean_luma_range':[round(min(levels),2),round(max(levels),2)],
            'identical_adjacent_samples':changes.count(0),
            'max_mean_change':round(max(changes),2),
            'strongest_tick':2*(1+changes.index(max(changes)))}


def compare(main, triple):
    # Only score positions after alignment is known. Ignore the small top-left label.
    def err(i,offset):
        return delta(main[i][96*6:], triple[i+offset][96*6:])
    checkpoints = range(110,975,5)
    errors = {offset:round(statistics.mean(err(i,offset) for i in checkpoints),3)
              for offset in [-2,-1,0,1,2]}
    if min(errors,key=errors.get) != 0:
        raise ValueError(f'Sync offset suspected: {errors}')
    return errors


if __name__ == '__main__':
    rows = read_luma(OUT/'sync.mp4',3)
    results = {}
    for i,name in enumerate(['v1','v2','v4']):
        frames = read_luma(OUT/name/'film/rescue.mp4',1)[0]
        results[name] = dict(describe(frames), triple_error_by_offset=compare(frames,rows[i]))
    print(json.dumps(results,indent=2))

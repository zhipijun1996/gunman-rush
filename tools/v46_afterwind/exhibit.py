"""Build the mobile field notes from two 60 Hz Godot traces and their footage."""
from pathlib import Path
import json, csv, sys, shutil
here=Path(__file__).resolve().parent
out, high, low = map(Path,sys.argv[1:])
layout=(here/'bell/layout.gd').read_text()
decks=json.loads(layout.split('const DECKS=')[1].split('const SEEDS=')[0])
paths=[]
for tag,folder,frame in [('sunset',high,162),('channel',low,610)]:
    shutil.copy(folder/f'{frame:05d}.jpg',out/f'{tag}.jpg')
    trace=next(folder.glob('home/**/trace.csv'))
    with trace.open() as f:
        data=[[round(float(r[2])),round(float(r[3])),int(r[1])] for r in csv.reader(f)]
    paths.append(data[::5])
(out/'trace.js').write_text('const trails='+json.dumps(paths,separators=(',',':'))+',decks='+json.dumps(decks)+';\n')
for file in ['index.html','play.html','guide.js','theme.css']:
    shutil.copy(here/'shell'/file,out/file)

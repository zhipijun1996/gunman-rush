# Build the runtime-only dependency set, including GDScript global classes.
import re,sys
from pathlib import Path
project=Path(sys.argv[1])
classes={}
for f in project.rglob("*.gd"):
    m=re.search(r"^class_name\s+(\w+)",f.read_text(),re.M)
    if m:classes[m[1]]=f
queue=list((project/"bell").glob("*"))+[project/"game/presentation/actors/art/player_presentation_runtime.gd",project/"game/player/player.tscn"]
seen=set()
while queue:
    f=queue.pop()
    if f in seen or not f.is_file() or f.suffix in ['.import','.uid','.md','.txt']: continue
    seen.add(f)
    if f.suffix not in ['.tscn','.gd','.tres','.gdshader','.json']:continue
    s=f.read_text()
    if f.suffix==".gd":s=re.sub(r"#.*","",s)
    queue.extend(classes[k] for k in set(re.findall(r'\b[A-Z]\w+\b',s)) if k in classes)
    for p in re.findall((r'preload\(\s*["\']' if f.suffix==".gd" else "")+r'res://([\w./-]+)',s):
        if not '..' in p:queue.append(project/p)
names=sorted(f.relative_to(project).as_posix() for f in seen)
(project.parent/'afterwind-files.txt').write_text('\n'.join(names))
print(len(names),sum(f.stat().st_size for f in seen)/1e6)
config=Path("export_presets.cfg").read_text().replace('WEB_TEMPLATE',str(Path(sys.argv[2]).resolve())).replace('include_filter="','include_filter="'+','.join(names)+',')
(project/'export_presets.cfg').write_text(config)

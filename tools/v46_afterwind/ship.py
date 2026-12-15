import gzip,json,shutil,re,hashlib,sys
from pathlib import Path
root=Path(__file__).resolve().parent
src=Path(sys.argv[1])
dist=Path(sys.argv[2])
d=dist/'game'
d.mkdir(exist_ok=True,parents=True)
cfg=re.search('const GODOT_CONFIG = (.*?);',(src/'index.html').read_text()).group(1)
files={}
for t in ('wasm','pck'):
    plain=(src/('index.'+t)).read_bytes()
    data=gzip.compress(plain,compresslevel=7,mtime=0)
    tag=hashlib.sha256(data).hexdigest()[:10]
    parts=[]
    for i in range(0,len(data),6000000):
        name=f'{t}-{tag}-{len(parts)}.bin'
        (d/name).write_bytes(data[i:i+6000000])
        parts.append(name)
    files[t]=dict(parts=parts,bytes=len(data))
    assert gzip.decompress(b''.join((d/x).read_bytes() for x in parts))==plain
for f in d.glob('*.bin'):
    if not any(f.name in q['parts'] for q in files.values()):f.unlink()
loader=(src/'index.js').read_text()
assert loader.count('return fetch(file).then(')==1
(d/'runtime.js').write_text(loader.replace('return fetch(file).then(', 'return bellLoad(file).then('))
(d/'boot.js').write_text((root/'shell/boot.js').read_text().replace('__GODOT_CONFIG__',cfg).replace('__FILES__',json.dumps(files)))
for p in src.glob('index.audio*.js'):shutil.copy(p,d)
shutil.copy(root/'credits.txt', d/'credits.txt')
shutil.copy(root/'Noto-license.txt', d/'Noto-license.txt')
print(files)

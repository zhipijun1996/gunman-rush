"""Compare capture SHA-256 files to the actual Git blobs, independent of current HEAD."""
import hashlib
from pathlib import Path
import subprocess
import sys

base = subprocess.check_output(['git','rev-parse',sys.argv[1]+'^{commit}']).decode().strip()
takes = list(map(Path,sys.argv[2:]))
scope = ['production','tools/m5/rescue.json']
tree = subprocess.check_output(['git','ls-tree','-rz',base,'--',*scope]).rstrip(b'\0').split(b'\0')
files = {}
with subprocess.Popen(['git','cat-file','--batch'],stdin=subprocess.PIPE,stdout=subprocess.PIPE) as git:
    for row in tree:
        desc, path = row.split(b'\t',1)
        oid = desc.split()[2]
        git.stdin.write(oid+b'\n')
        git.stdin.flush()
        h, kind, size = git.stdout.readline().split()
        assert h == oid and kind == b'blob'
        data = git.stdout.read(int(size))
        assert len(data) == int(size) and git.stdout.read(1) == b'\n'
        files[path.decode()] = hashlib.sha256(data).hexdigest()
    git.stdin.close()
    assert git.wait()==0
manifest = ''.join(f'{files[f]}  {f}\n' for f in sorted(files))
for take in takes:
    expected = ''.join(s+'\n' for s in (take/'before.sha256').read_text().splitlines()
                       if s[66:].startswith('production/') or s[66:] in scope)
    assert expected==manifest,take
    verified = dict(commit=base, scope=','.join(scope), files=len(files),
                    sha256=hashlib.sha256(manifest.encode()).hexdigest(),
                    capture='before.sha256', exact_match=True)
    (take/'verified.txt').write_text(''.join(f'{k}={v}\n' for k,v in verified.items()))
    print(take,verified)

"""Seal independently captured batches. Paths are relative to build/m51.
python3 tools/m51/capture_manifest.py capture1 capture2 capture2 capture1
Arguments identify nest, chest-old, chest-new and atlas, respectively.
"""
import hashlib
import json
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path('build/m51')
destination = ROOT/'media'
manifest = ROOT/'manifest.json'
batches = dict(zip(('nest', 'chest-old', 'chest-new', 'atlas'), sys.argv[1:], strict=True))
assert not destination.exists() and not manifest.exists()


def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def source(take, stage='before'):
    files = {}
    for row in (take/f'{stage}.sha256').read_text().splitlines():
        h, fn = row.split('  ', 1)
        files[fn] = h
    return files


def differences(a, b):
    return sorted(p for p in a.keys() | b.keys() if a.get(p) != b.get(p))


def evidence(path):
    return {str(p.relative_to(ROOT)): digest(p) for p in sorted(path.rglob('*'))
            if p.is_file() and 'data' not in p.parts}


report = dict(
    method='Godot Movie Maker, Linux X11 :187, GL compatibility. 1280x720, 30 fps, 60 physics ticks/s. 48 kHz stereo, original speed and gain.',
    entry='Each take starts a separate temporary M5 save. P01 ground gun via start input, world shell direct entry at P06 d005. No imported progress.',
    scope='nest uses viewport touch replay rescue.json with follow camera. P06 trace ticks [1470,2070) shown. Entire 2238 ticks logged through P05. No human or device test.',
    timebase='Frame numbers are zero-based. raw_seconds is a half-open interval. stills and pose frames are relative to MP4, currency and room transitions are physics ticks relative to route start. Pre/post-roll outside draw_range was simulated with rendering off, including audio and blank/frozen video.',
    chests='P06 west grass at (375,1545), (495,1545), (615,1545), camera (495,1475), zoom 1.6. Three WorldCoinChest.Art sprites, values 5/20/40, test placement only. HUD hidden. play_open and chest_reveal cued at frames 18/36/54. No chest interaction, reward, coin drops or map edit.',
    stills='nest poster and anonymous sequence decoded from AVI. Chest PNGs from viewport, closed in full frame. Detail sheets are closed above open, 576x180 at (352,330), 2x nearest. Atlas is an independent paused M5 whole-room view without HUD.',
    coverage='No visual record of the full route, no mobile measurements, no retry. Review is limited to the named windows.',
    takes={}, publish={}, sha256={}, commands=sys.argv)
outputs = []
for kind, batch in batches.items():
    take = ROOT/batch/kind
    assert (take/'status').read_text().strip() == '0'
    entry = dict(directory=str(take.relative_to(ROOT)), status=0,
                 command=f'bash tools/m51/capture.sh {kind} {batch}',
                 engine=json.loads((take/'identity.json').read_text()),
                 commit=(take/'before.commit').read_text().strip(),
                 source_sha256=digest(take/'before.sha256'),
                 after_sha256=digest(take/'after.sha256'),
                 changes=(take/'changes.diff').read_text())
    report['takes'][kind] = entry
    report['sha256'].update(evidence(take))
    if kind == 'atlas':
        assert (take/'atlas.png').stat().st_size > 0
        continue
    rendered = take.parent/f'render-{kind}'
    entry['render_command'] = f'python3 tools/m51/capture_render.py {take} {rendered}'
    entry['render'] = json.loads((rendered/'review.json').read_text())
    assert entry['render']['complete']
    report['sha256'].update(evidence(rendered))
    if kind.startswith('chest'):
        expected = 'motion' if kind == 'chest-old' else 'dawn'
        assert (take/'log').read_text().count(f'coin_chest_{expected}.png') >= 3
    outputs.extend(rendered.glob(f'{kind}*.mp4'))
    outputs.extend(rendered.glob(f'{kind}*.webp'))

refs = {k: source(ROOT/b/k) for k, b in batches.items()}
report['source_differences_from_nest'] = {
    k: differences(r, refs['nest']) for k, r in refs.items()}
# Source changes during the initial capture must be accounted for explicitly.
chest_files = {
    'production/assets/objects/chests/coin_chest_dawn.png',
    'production/assets/objects/chests/coin_chest_dawn.png.import',
    'production/game/presentation/effects/art/coin_chest_sprite.gd',
    'production/tests/world_coin_chests.gd',
    'production/tests/plains_p06.gd',
}
source_notes = []
for kind, batch in batches.items():
    changed = differences(refs[kind], source(ROOT/batch/kind, 'after'))
    report['takes'][kind]['source_changes'] = changed
    start_diff = report['source_differences_from_nest'][kind]
    assert set(changed) <= (chest_files if kind in ('nest', 'atlas') else set()), changed
    assert set(start_diff) <= chest_files, start_diff
    if start_diff:
        source_notes.append(f'{kind} at start vs nest: {", ".join(start_diff)}.')
    if changed:
        source_notes.append(f'{kind} before vs after: {", ".join(changed)}.')
assert refs['chest-old'] == refs['chest-new']
report['source_check'] = (' '.join(source_notes) if source_notes else
                          'All four takes started with identical source hashes. No source changes were detected during any take.')
report['pose_comparison'] = {}
for pose in ('closed', 'opened'):
    old, new = [Image.open(ROOT/batches[k]/k/(pose+'.png')).convert('RGB') for k in ('chest-old','chest-new')]
    diff = ImageChops.difference(old,new)
    bbox = diff.getbbox()
    assert bbox and bbox[0]>=352 and bbox[1]>=330 and bbox[2]<=928 and bbox[3]<=510
    for i in range(3):
        assert diff.crop((352+192*i,330,544+192*i,510)).getbbox()
    report['pose_comparison'][pose] = dict(changed_bounds=bbox, outside_roi_identical=True)
frames = ROOT/batches['nest']/'render-nest'/'frames'
blind = ROOT/'sequence-a'
if not blind.exists():
    shutil.copytree(frames, blind)
assert len(list(blind.iterdir())) == 8
for path in frames.iterdir():
    assert digest(blind/path.name) == digest(path)
assert len(outputs) == 8 and len(set(p.name for p in outputs)) == 8
destination.mkdir()
for path in outputs:
    published = destination/path.name
    shutil.copyfile(path, published)
    assert digest(published) == digest(path)
    report['publish'][path.name] = dict(bytes=published.stat().st_size, source=str(path.relative_to(ROOT)))
report['sha256'].update(evidence(destination))
report['sha256'].update(evidence(ROOT/'sequence-a'))
report['tools_sha256'] = {str(p): digest(p) for p in sorted(Path('tools/m51').glob('capture*')) if p.is_file()}
report['complete'] = True
manifest.write_text(json.dumps(report, indent=2, ensure_ascii=False)+'\n')
print(digest(manifest), manifest)

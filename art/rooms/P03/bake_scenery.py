"""Bake the ravine timberwork, dry wash, and native alluvial material."""
import json
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
source = Image.open(ROOT / 'production/assets/scenery/plains_trail/longbridge_crane.png').convert('RGBA')
bracket = Image.new('RGBA', (168, 60))
# Bottom centre in the room is (300,1000). The crossbeam's native pulley
# lands at (359,956), on the upper terminus of the actual moving platform.
brace = source.crop((30, 0, 160, 11)).rotate(16, Image.Resampling.NEAREST, expand=True)
bracket.alpha_composite(brace, (13, 11))
bracket.alpha_composite(source.crop((34, 0, 198, 15)), (0, 9))
# Two pivot straps reuse ironwork from the grounded gantry's vertical post.
for x, y in [(23, 35), (52, 27)]:
    bracket.alpha_composite(source.crop((117, 72, 131, 84)), (x, y))
bracket.save(ROOT / 'production/assets/scenery/p03/haul_headstock.png', optimize=True)

# The same field grain grows in small patches along the dry wash and the eastern
# rest shelf. Leave the soil and the walkable edge to the registered tile set.
grain = Image.open(ROOT / 'assets/plains_v07/native/concealing_grass.png').convert('RGBA')
grain = grain.crop(grain.getbbox())
sedge = Image.new('RGBA', (98, 45))
for x, height, width, flip in [(0,26,47,False),(20,38,65,True),(42,30,56,False)]:
    tuft = grain.resize((width,height),Image.Resampling.LANCZOS)
    if flip:
        tuft = tuft.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    sedge.alpha_composite(tuft,(x,45-height))
sedge.save(ROOT / 'production/assets/scenery/p03/gully_sedge.png', optimize=True)

# The alluvial face is recessed behind the collision silhouette. Its contour
# cuts down into the body of the dry wash and rises inside the eastern cleft.
# Mirror native sediment on a broad fold so the same stone retains its grain
# size throughout the different depths of the gully.
section = Image.open(ROOT / 'art/rooms/P04/earth_section_master.webp').convert('RGB')
sediment = np.asarray(section.crop((65, 103, 860, 564)))
height, width = 990, 1400
yy, xx = np.mgrid[:height,:width]
def reflected(a, length):
    return np.abs((a + length - 1) % (2 * length - 2) - length + 1)
grain = sediment[reflected(yy+xx//16, sediment.shape[0]),reflected(xx-yy//7, sediment.shape[1])].astype(float)
# A low far bank across the wash, catching the same warm daylight as the valley.
# Restrict this layer to the foot of the cut. Landmarks and fields above remain open.
color = (grain * .48 + np.array([149,141,111]) * .52).astype('uint8')
face = Image.fromarray(color).convert('RGBA')
silhouette = np.interp(xx[0], [0,265,410,610,760,900,1060,1140,1399],
                      [725,758,817,879,915,886,811,603,460])
breaks = 5*np.sin(xx*.061) + 3*np.cos(xx*.18)
silt_height = yy - silhouette[None,:] - breaks
alpha = np.clip(silt_height / 5, 0, 1) * 219
face.putalpha(Image.fromarray(alpha.astype('uint8')))
face.save(ROOT/'production/assets/scenery/p03/wash_cutbank.webp',lossless=True, method=6)

# Keep the region atlas' grass, roots, rock rims, holes, custom masks and tile phase.
# Tint only the cold buried soil. This small sediment sample comes from the
# original cut bank and wraps at the same 32-pixel interval as the regional atlas.
earth = np.asarray(section.convert('L').crop((198, 356, 230, 388)), dtype=float)
# Keep the fine grit, discard the donor's directional lighting gradient. A
# 32-pixel repeat of that gradient reads as a seam across a large solid wall.
neighbours = [np.roll(earth, (dy, dx), axis=(0, 1)) for dy, dx in
              ((-2, -1), (-1, 2), (1, -2), (2, 1))]
grain_detail = earth - np.mean(neighbours, axis=0)
grain_detail = np.clip(grain_detail, -8, 12)
grain_detail -= grain_detail.mean(axis=1, keepdims=True)
grain_detail -= grain_detail.mean(axis=0, keepdims=True)
def sediment_tile(source_path, output):
    data = np.array(Image.open(ROOT/source_path).convert('RGBA'))
    rgb = data[:,:,:3].astype(float)
    y, x = np.indices(data.shape[:2])
    red, green, blue = rgb.transpose(2,0,1)
    soil = np.clip((blue-red-4)/12,0,1) * np.clip((53-green)/18,0,1)
    pattern = grain_detail[y%32,x%32] * .36
    # Silt on this exposed face remains darker than sunlit limestone and turf.
    tone = (green-20)*.72 + pattern
    pigments = np.array([34,35,43]) + tone[:,:,None] * [1,.94,.82]
    data[:,:,:3] = (rgb*(1-soil[:,:,None]) + pigments*soil[:,:,None]).clip(0,255).astype('uint8')
    if output == 'alluvial_47.png':
        masks = json.loads((ROOT/'production/terrain47/manifest.json').read_text())['maskToAtlas']
        for mask, (column, row) in masks.items():
            if not int(mask) & 1:
                crown = np.s_[row*32:row*32+8, column*32:(column+1)*32, :3]
                data[crown] = rgb[crown]
    Image.fromarray(data).save(ROOT/'production/assets/scenery/p03'/output, optimize=True)

# Preserve Godot's alpha-border bleed from the original imported atlas, including
# the semitransparent tips. A second import-time bleed would sample new soil
# from neighboring atlas cells into these same grass pixels.
with tempfile.TemporaryDirectory() as directory:
    imported = Path(directory)/'native-import.png'
    subprocess.run(['bash', str(ROOT/'tools/godot.sh'), '--headless', '--path',
                    str(ROOT/'production'), '--script', str(Path(__file__).with_name('read_native_atlas.gd')),
                    '--', str(imported)], check=True)
    sediment_tile(imported, 'alluvial_47.png')
sediment_tile('production/assets/underworld_plains/terrain/fine_32/source.png', 'alluvial_source.png')
sediment_tile('production/assets/underworld_plains/terrain/fine_32/terrain.png', 'alluvial_tiled.png')
atlas_template = (ROOT/'production/terrain47/windchime_plains.tres').read_text()
(ROOT/'production/assets/scenery/p03/alluvial_47.tres').write_text(
    atlas_template.replace('res://terrain47/textures/windchime_plains.png',
                           'res://assets/scenery/p03/alluvial_47.png'))

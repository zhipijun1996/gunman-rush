"""Build the high-station timberwork and the middle-distance prairie ridge."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance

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

# Restore the earlier plains mid-distance plate independently from the terrain.
# The far ridge should remain visible at the freight quay and sink below the
# skyline as the player climbs. Fade its two margins back into the shared
# panorama at the physical gates.
ridge = Image.open(ROOT / 'assets/underworld_plains/backgrounds/parallax_fine_space_05/ridge_landmarks.png').convert('RGBA')
crest = ridge.crop((336, 480, 1336, ridge.height))
depth = 432
plane = Image.new('RGBA', (crest.width, crest.height + depth))
plane.alpha_composite(crest)
skirts = crest.crop((0, crest.height - 36, crest.width, crest.height))
plane.paste(skirts.resize((crest.width, depth), Image.Resampling.BILINEAR), (0, crest.height))
tinted = Image.blend(ImageEnhance.Color(plane.convert('RGB')).enhance(.49), Image.new('RGB',plane.size,'#929b89'),.55).convert('RGBA')
xx = np.arange(plane.width)
margin = np.clip(np.minimum((xx - 82) / 135, (920 - xx) / 135), 0, 1)
bottom = np.clip((plane.height - 1 - np.arange(plane.height)) / 180, 0, 1)
alpha = np.asarray(plane.getchannel('A')) * margin[None,:] * bottom[:,None] * .84
tinted.putalpha(Image.fromarray(alpha.astype('uint8')))
tinted.save(ROOT / 'production/assets/scenery/p03/windcut_distance.webp', lossless=True, method=6)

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
color = (grain * .70 + np.array([120,111,86]) * .30).astype('uint8')
face = Image.fromarray(color).convert('RGBA')
crown = np.interp(xx[0], [0,230,420,605,775,900,988,1060,1140,1399],
                 [518,565,650,790,864,800,675,465,198,90])
# Feathered earth belongs to the distant cut. All sharp playable edges come
# from the actual TerrainComposer silhouettes in front of it.
natural_edge = 10*np.sin(xx*.022) + 5*np.cos((xx+yy)*.044)
alpha = np.clip((yy-crown[None,:]-natural_edge)/48,0,1)*202
face.putalpha(Image.fromarray(alpha.astype('uint8')))
face.save(ROOT/'production/assets/scenery/p03/wash_cutbank.webp',lossless=True, method=6)

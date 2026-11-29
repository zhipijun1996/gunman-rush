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
alpha = np.asarray(plane.getchannel('A')) * margin.reshape(1,-1) * .84
tinted.putalpha(Image.fromarray(alpha.astype('uint8')))
tinted.save(ROOT / 'production/assets/scenery/p03/windcut_distance.webp', lossless=True, method=6)

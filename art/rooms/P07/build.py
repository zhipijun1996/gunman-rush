from pathlib import Path
from PIL import Image,ImageEnhance,ImageOps
import argparse

parser = argparse.ArgumentParser(description="Build the native freight-crib and gatehouse details for the P07 draft.")
parser.add_argument("--project", type=Path, required=True, help="Godot project directory, e.g. production/")
root = parser.parse_args().project / "assets/scenery"
src=root/'plains_trail'
out=root/'p07';out.mkdir(exist_ok=True)
stalls=Image.open(src/'market_stalls.png').convert('RGBA')
crates=Image.open(src/'storage_crates.png').convert('RGBA')
bent=Image.open(src/'mill_timber_bent.png').convert('RGBA')
mill=Image.open(src/'mill_drive_frame.png').convert('RGBA')
# The solid is [1074,536,72,80]. The sprite starts at (1068,535):
# x=6..77 is the working edge; only the footings and loose grass project.
# Re-use the local loading counter's planks behind two courses of freight.
crib = Image.new('RGBA', (84,83))
back = ImageEnhance.Brightness(stalls.crop((44,105,92,139))).enhance(.78)
for left in [8,51]:
    for top in [8,40]:
        width = min(back.width,76-left)
        crib.alpha_composite(back.crop((0,0,width,back.height)),(left,top))
# Crates include their own native joinery, nail heads and differences in wear.
upper = crates.crop((14,1,48,23))
crib.alpha_composite(upper,(10,8))
crib.alpha_composite(stalls.crop((150,109,185,145)),(42,8))
crib.alpha_composite(stalls.crop((21,126,64,149)),(10,28))
crib.alpha_composite(crates,(4,24))
# The load rests on a full-width timber sill. Two strapped uprights carry
# the walking board on either side, outside the stacked goods.
post = bent.crop((16,100,23,169))
for left in [8,69]:
    crib.alpha_composite(post,(left,8))
    crib.alpha_composite(bent.crop((10,193,24,217)),(left-3,58))
crib.alpha_composite(bent.crop((61,28,133,36)),(6,1))
crib.save(out/'toll_crib.png',optimize=True)
# Native solid lintel and its recessed posts. Clear central opening, no false
# shutter in the open pose. The moving shutter is drawn by gate.masonry.
house=Image.new('RGBA',(100,184))
for x in (8,72):
 post=bent.crop((11,94,36,160))
 for y in (28,90,136):house.alpha_composite(post,(x,y))
 house.alpha_composite(bent.crop((10,178,37,217)),(x-1,145))
for x in (0,50):house.alpha_composite(bent.crop((73,27,123,43)),(x,16))
house.alpha_composite(mill.crop((9,6,47,42)),(6,12))
house.alpha_composite(ImageOps.mirror(mill.crop((9,6,47,42))),(57,12))
house.save(out/'capstan_house.png',optimize=True)

# Fixed hangers transfer the inclined trolley rail into the vault above it.
# The left and right hangers have different drops; neither is a second deck.
suspension = Image.new("RGBA", (275, 241))
for x, ceiling, rail in [(17, 31, 235), (259, 14, 179)]:
    strap = mill.crop((14, 77, 22, 107))
    for y in range(ceiling, rail-6, strap.height):
        lower = min(rail-6-y, strap.height)
        suspension.alpha_composite(strap.crop((0, 0, strap.width, lower)), (x-4,y))
    suspension.alpha_composite(bent.crop((70,26,100,37)), (x-15,ceiling-5))
    suspension.alpha_composite(mill.crop((8,72,24,85)), (x-8,rail-7))
ImageEnhance.Brightness(suspension).enhance(.76).save(out/'rail_hangers.webp',lossless=True)

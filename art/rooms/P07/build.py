from pathlib import Path
from PIL import Image,ImageOps
import argparse

parser = argparse.ArgumentParser(description="Build the native freight-crib and gatehouse details for the P07 draft.")
parser.add_argument("--project", type=Path, required=True, help="Godot project directory, e.g. production/")
root = parser.parse_args().project / "assets/scenery"
src=root/'plains_trail'
out=root/'p07';out.mkdir(exist_ok=True)
gallery=Image.open(src/'opening_guard_gallery.png').convert('RGBA')
bent=Image.open(src/'mill_timber_bent.png').convert('RGBA')
mill=Image.open(src/'mill_drive_frame.png').convert('RGBA')
# Full-height opaque goods plinth and a level, colliding cap.
crib=Image.new('RGBA',(72,80))
crib.alpha_composite(gallery.crop((44,112,116,162)),(0,30))
crib.alpha_composite(gallery.crop((90,116,162,151)),(0,2))
crib.alpha_composite(bent.crop((63,27,135,39)),(0,0))
for x in (3,62):
 for y in (9,37):
  crib.alpha_composite(mill.crop((15,61,22,96)),(x,y))
 crib.alpha_composite(mill.crop((7,73,20,82)),(x-2,63))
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

"""Export the regional artwork used by P02 at its native in-game pixel scale."""
import argparse
import json
from pathlib import Path
from shutil import copyfile

import numpy as np
from PIL import Image, ImageDraw, ImageOps

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
NATIVE = ROOT / "assets/plains_v07/native"
REGIONAL = ROOT / "art/world-art-v2/assets/pixel"


def irrigation_panorama(output):
    # Retain the furrows and skyline but keep sunlit distant fields below foreground contrast.
    image = Image.open(HERE / "irrigation_panorama_master.webp").convert("RGB")
    image = image.resize((1392, 662), Image.Resampling.LANCZOS)
    palette = np.asarray(image, dtype=float)
    y = np.arange(image.height)[:, None, None] / (image.height - 1)
    haze = .09 + .18 * np.clip((y - .18) / .60, 0, 1)
    luminance = palette @ np.array([.27, .57, .16])
    local = palette * .82 + luminance[:, :, None] * .18
    air = np.array([168, 174, 154]) * (1 - y * .25) + np.array([155, 147, 122]) * y * .25
    image = Image.fromarray(np.uint8(np.clip(local * (1-haze) + air*haze, 0, 255)))
    image.quantize(144, dither=Image.Dither.NONE).convert("RGB").save(output / "irrigation_panorama.webp", lossless=True, method=6)


def field_grasses(output):
    # Its seed heads reach over the passage while the entire root grows from the right-hand bank.
    native = Image.open(NATIVE / "concealing_grass.png").convert("RGBA")
    native = ImageOps.mirror(native.resize((76, 41), Image.Resampling.LANCZOS))
    # Soften the master cutout's one-pixel fringe without moving the roots.
    native.putalpha(native.getchannel("A").point(lambda value: 0 if value < 30 else value))
    native.save(output / "p02_reed_screen.png", optimize=True)

def grass_cutaway(output):
    """Native ground cover for G34, baked at P02 world phase, one pixel per unit."""
    library = ROOT / "production/terrain47"
    manifest = json.loads((library / "manifest.json").read_text())
    source = np.asarray(Image.open(library / "textures/windchime_plains.png").convert("RGBA"))
    left, top, width, height = 192, 720, 448, 692
    ys, xs = np.indices((height, width))
    world_x, world_y = xs + left, ys + top
    # Inside the west bank the cutaway has no exposed roof. Continue the
    # undisturbed soil across both the transverse recess and its vertical shaft.
    profile = [(192,776),(490,776),(505,779),(530,792),(548,806),(557,820),
               (564,833),(570,852),(576,868),(585,880),(598,889),(640,889)]
    crest = np.rint(np.interp(world_x,*zip(*profile))).astype(int)
    depth = world_y - crest
    turf = manifest["maskToAtlas"]["124"]
    core = manifest["maskToAtlas"]["255"]
    side = manifest["maskToAtlas"]["241"]
    trim = manifest["regions"]["windchime_plains"]["surfaceY"]
    pixels = source[core[1]*32+world_y%32, core[0]*32+world_x%32].copy()
    # The right face follows the vertical lay of the atlas. Only the very
    # bottom turns into a grass crown adjoining the open lower field.
    side_x = np.rint(np.interp(world_y, *zip(*[(y,x) for x,y in profile[5:11]]))).astype(int)
    inset = side_x - world_x
    edge = (world_y>=820)&(world_y<880)&(inset>=0)&(inset<12)
    side_px = source[side[1]*32+world_y%32,side[0]*32+31-np.clip(inset,0,31)]
    pixels[edge] = side_px[edge]
    crown = (world_x>=585)&(depth<16)
    turf_px = source[turf[1]*32+np.clip(depth+trim,0,31),turf[0]*32+world_x%32]
    pixels[crown] = turf_px[crown]
    solid = depth>=0
    alpha = np.where(crown, pixels[:,:,3]*(depth>=-trim), 255*solid)
    overlap = np.minimum(np.clip((world_x-left)/12,0,1),np.clip((left+width-1-world_x)/12,0,1))
    pixels[:,:,3] = np.uint8(alpha*overlap)
    cover = Image.fromarray(pixels)
    # A few wind-bent leaf tips give the closed bank a clue at actor scale.
    # Their base is buried in the existing grass crown, not outlined as a portal.
    herb = Image.open(NATIVE/"concealing_grass.png").convert("RGBA")
    herb = ImageOps.mirror(herb.resize((34,18),Image.Resampling.LANCZOS))
    herb.putalpha(herb.getchannel("A").point(lambda v: 0 if v<32 else v))
    cover.alpha_composite(herb,(576-left,888-18-top))
    cover.save(output/"p02_grass_cutaway.png",optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=ROOT / "production/assets/scenery/p02")
    output = parser.parse_args().out
    output.mkdir(parents=True, exist_ok=True)
    irrigation_panorama(output)
    field_grasses(output)
    grass_cutaway(output)
    bell = "windchime_plains_v2_chime_span.png"
    copyfile(REGIONAL / "v2" / bell, output / bell)

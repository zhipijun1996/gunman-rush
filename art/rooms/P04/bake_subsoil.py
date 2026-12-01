"""Expose a weathered gravel shelf from the windchime plains' native rock faces."""
import json
from pathlib import Path

import numpy as np
from PIL import Image

PRODUCTION = Path(__file__).resolve().parents[3] / "production"
OUT = PRODUCTION / "assets/scenery/p04"
NATIVE = PRODUCTION / "terrain47"


def clay(pixels):
    # Preserve the shared dark soil in cell interiors. Lift the rock fragments
    # into the grey-brown of exposed alluvium, including former inside corners.
    result = pixels.copy()
    red, green, blue = pixels[:, :, :3].astype(float).transpose(2, 0, 1)
    mineral = np.clip((green - 19) / 24, 0, 1)
    mineral = np.maximum(mineral, np.clip((green - blue - 3) / 13, 0, 1))
    luminance = np.minimum(green, 88)
    dry = np.stack((luminance * 1.46 + 10, luminance * 1.29 + 8, luminance * 1.06 + 7), axis=2)
    result[:, :, :3] = np.clip(pixels[:, :, :3] * (1-mineral[:, :, None]) + dry*mineral[:, :, None], 0, 255)
    return result


def build():
    lookup = json.loads((NATIVE / "manifest.json").read_text())["maskToAtlas"]
    native = np.asarray(Image.open(NATIVE / "textures/windchime_plains.png").convert("RGBA"))
    gravel = clay(native)
    bx, by = lookup["199"]
    underside = native[by*32:by*32+32, bx*32:bx*32+32]
    y, x = np.indices((32,32))
    # Overturn the native rock face. The atlas' collision row is 8; keep the
    # highest pebbles within two pixels of the player's actual soles.
    lip = np.rint(np.interp(x,[0,3,8,12,16,21,26,31],[8,7,7,8,9,8,6,8])).astype(int)
    depth = y - lip
    donor = clay(underside[np.clip(31-depth,0,31),x])
    lit = np.clip(1-depth/6,0,1) * np.clip((donor[:,:,1].astype(float)-8)/30,.15,1)
    donor[:,:,:3] = np.clip(donor[:,:,:3] + lit[:,:,None]*[51,44,30],0,255)
    donor[:,:,3] *= depth >= 0
    for mask, (col,row) in lookup.items():
        if int(mask) & 1:
            continue
        cell = gravel[row*32:row*32+32,col*32:col*32+32]
        # Side edges retain their ragged outline right down to the next shelf.
        side = np.ones((32,32))
        if not int(mask) & 64:
            side[:,:3] = np.min(native[by*32+12:by*32+13,bx*32:bx*32+3,3])/255
        if not int(mask) & 4:
            side[:,-3:] *= np.clip((32-x[:,-3:])/3,.45,1)
        cell[:20] = donor[:20]
        cell[:20,:,3] = cell[:20,:,3]*side[:20]
    Image.fromarray(gravel).save(OUT/"exposed_subsoil_47.png",optimize=True)
    source = PRODUCTION / "assets/underworld_plains/terrain/fine_32"
    for name, dest in [("source","source"),("terrain","tiled")]:
        legacy = np.asarray(Image.open(source/(name+".png")).convert("RGBA"))
        Image.fromarray(clay(legacy)).save(OUT/("exposed_subsoil_"+dest+".png"),optimize=True)
    tiles = (NATIVE/"windchime_plains.tres").read_text()
    (OUT/"exposed_subsoil_47.tres").write_text(tiles.replace("res://terrain47/textures/windchime_plains.png",
                                                           "res://assets/scenery/p04/exposed_subsoil_47.png"))


if __name__ == "__main__":
    build()

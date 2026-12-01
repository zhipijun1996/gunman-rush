"""Bake the P04 culvert cover in the same world phase as the visible plains terrain."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter, ImageOps

PRODUCTION = Path(__file__).resolve().parents[3] / "production"


def crest_by_x(x):
    # The only false crown crosses open air. It meets the actual eastern tread
    # exactly at world (947,958), with the same atlas phase and elevation.
    profile = [(820,950), (840,949), (868,952), (894,956), (920,958),
               (947,958), (1108,958)]
    return np.rint(np.interp(x, *zip(*profile))).astype(int)


def build():
    atlas = PRODUCTION / "terrain47"
    manifest = json.loads((atlas / "manifest.json").read_text())
    texture = np.asarray(Image.open(atlas / "textures/windchime_plains.png").convert("RGBA"))
    left, top, width, height = 820, 902, 288, 427
    rows, columns = np.indices((height, width))
    x, y = columns + left, rows + top
    crest = crest_by_x(x)
    depth = y - crest
    crown = manifest["maskToAtlas"]["124"]
    interior = manifest["maskToAtlas"]["255"]
    trim = manifest["regions"]["windchime_plains"]["surfaceY"]
    atlas_x = 32 * np.where(depth < 16, crown[0], interior[0]) + x % 32
    atlas_y = np.where(depth < 16, 32 * crown[1] + np.clip(depth+trim, 0, 31),
                       32 * interior[1] + y % 32)
    pixels = texture[atlas_y, atlas_x].copy()
    pixels[:, :, 3] *= depth >= -trim
    # Right of the joint, the physical bank draws its own turf from x947.
    # Below its tooth only a hidden opening between the two banks needs paint.
    inside = np.zeros_like(depth, dtype=bool)
    room = json.loads((PRODUCTION / "rooms/world/P04.json").read_text())
    for wall in ("west_field", "east_meadow_road"):
        verts = room["entities"][wall]["properties"]["points"]
        solid = np.zeros_like(inside)
        for (x1,y1), (x2,y2) in zip(verts, verts[1:]+verts[:1]):
            if y1 != y2:
                solid ^= ((y1>y+.5) != (y2>y+.5)) & (x+.5 < (x2-x1)*(y+.5-y1)/(y2-y1)+x1)
        inside |= solid
    # A narrow core band covers the real ledge silhouette while the mouth is sealed.
    inset = np.asarray(Image.fromarray(inside.astype("uint8")*255).filter(ImageFilter.MinFilter(35))) > 0
    pixels[inset | (inside & (depth < 16)), 3] = 0
    pixels[(x>=947) & (depth<16), 3] = 0
    image = Image.fromarray(pixels)

    # Individual wind-bent leaves sit on the ground silhouette; the opaque
    # earth behind them closes the original exposed shaft all the way down.
    herb = Image.open(PRODUCTION / "assets/scenery/p02/p02_reed_screen.png").convert("RGBA")
    for x, y, w, h, mirror in [(867,952,38,19,True), (904,957,45,23,False)]:
        tuft = herb.resize((w,h), Image.Resampling.LANCZOS)
        if mirror:
            tuft = ImageOps.mirror(tuft)
        image.alpha_composite(tuft, (x-left-w//2, y-top-h+2))
    image.save(PRODUCTION / "assets/scenery/p04/grass_bank.png", optimize=True)


if __name__ == "__main__":
    build()

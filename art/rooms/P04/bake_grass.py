"""Bake the P04 culvert cover in the same world phase as the visible plains terrain."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

PRODUCTION = Path(__file__).resolve().parents[3] / "production"


def crest_by_x(x):
    profile = [(803,900), (836,901), (879,911), (925,933), (944,947),
               (965,955), (1001,955), (1033,935), (1060,916), (1094,892),
               (1126,890), (1154,891), (1198,906), (1229,906)]
    return np.rint(np.interp(x, *zip(*profile))).astype(int)


def build():
    atlas = PRODUCTION / "terrain47"
    manifest = json.loads((atlas / "manifest.json").read_text())
    texture = np.asarray(Image.open(atlas / "textures/windchime_plains.png").convert("RGBA"))
    left, top, width, height = 803, 842, 426, 487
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
    image = Image.fromarray(pixels)

    # Individual wind-bent leaves sit on the ground silhouette; the opaque
    # earth behind them closes the original exposed shaft all the way down.
    herb = Image.open(PRODUCTION / "assets/scenery/p02/p02_reed_screen.png").convert("RGBA")
    for x, y, w, h, mirror in [(884,913,39,22,True), (943,946,61,32,False),
                               (972,954,49,27,True), (1002,954,47,26,False),
                               (1112,891,29,16,False)]:
        tuft = herb.resize((w,h), Image.Resampling.LANCZOS)
        if mirror:
            tuft = ImageOps.mirror(tuft)
        image.alpha_composite(tuft, (x-left-w//2, y-top-h+2))
    image.save(PRODUCTION / "assets/scenery/p04/grass_bank.png", optimize=True)


if __name__ == "__main__":
    build()

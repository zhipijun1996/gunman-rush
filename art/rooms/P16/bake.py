"""Build the lit clay bank and hanging root ends from native plains artwork."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageOps

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "production/assets/scenery/p16"
SOURCE = ROOT / "art/rooms/P04/earth_section_master.webp"
ROOTS = ROOT / "assets/plains_v4/ground/soil_root_bands.png"
FIELD = ROOT / "production/assets/scenery/p02/irrigation_panorama.webp"


def write_earth():
    # Fixed near wall follows the slope. A shaft of skylight starts in the
    # actual roof opening and grazes the western bench before dying in clay.
    earth = Image.open(SOURCE).convert("RGB")
    base = np.array(ImageOps.fit(ImageOps.mirror(earth), (750, 484)), dtype=float)
    yy, xx = np.mgrid[-2:482, 0:750]
    shaft = np.exp(-((xx-(490-.74*yy))/(52+.28*np.maximum(0, yy)))**2)
    shaft *= np.exp(-np.maximum(0, yy)/350)
    reflected = np.exp(-((xx-162)/147)**2-((yy-249)/98)**2)
    light = (.41+.54*shaft+.32*reflected)[:, :, None]
    lit = base*light + np.array([9, 10, 15])
    lit += shaft[:, :, None]*np.array([63, 51, 29])
    lit += reflected[:, :, None]*np.array([21, 13, 6])
    sky = Image.open(FIELD).convert("RGB")
    field = np.array(sky.crop((220, 100, 970, 584)), dtype=float)
    taper = np.clip(1-yy/100, 0, 1)**1.7
    air = (taper*np.exp(-((xx-493)/64)**6))[:, :, None]
    lit = lit*(1-air) + field*(.82*air)
    Image.fromarray(np.clip(lit, 0, 255).astype("uint8")).save(OUT/"cellar_face.png", optimize=True)

    # Beyond the native-width near wall, the backdrop continues in the same soil.
    margin = earth.crop((295, 295, 895, 595)).resize((432, 216), Image.Resampling.LANCZOS)
    margin = ImageEnhance.Color(margin).enhance(.65)
    ImageEnhance.Brightness(margin).enhance(.50).save(OUT/"loam.webp", quality=89)


def write_roots():
    sheet = Image.open(ROOTS).convert("RGBA")
    roots = Image.new("RGBA", (524, 270))
    doc = json.loads((ROOT/"production/rooms/world/P16.json").read_text())
    section = doc["entities"]["loam_arch"]["properties"]["points"]
    roof = sorted(section[2:-1])  # Actual exposed roof from the left bank to the shaft.
    roof_x, roof_y = zip(*roof)
    piece = next(item for item in doc["scenery"]["pieces"] if item["name"] == "RootEnds")
    left, top = piece["at"][0]-roots.width//2, piece["at"][1]-roots.height
    # The top of each donor root stays a few pixels inside a solid roof. Only
    # its hanging strands project into the room; the topsoil crop is excluded.
    cuts = [
        ((374, 287, 578, 396), (61, 37), 33, 8),
        ((112, 491, 472, 596), (97, 32), 79, 8),
        ((612, 278, 922, 400), (79, 36), 129, 7),
        ((1155, 280, 1325, 395), (50, 32), 239, 10),
        ((1395, 276, 1595, 405), (46, 35), 298, 10),
        ((1758, 275, 1928, 402), (44, 32), 361, 10),
    ]
    for box, size, start_x, embed in cuts:
        part = sheet.crop(box).resize(size, Image.Resampling.LANCZOS)
        part = ImageEnhance.Color(part).enhance(.65)
        part = ImageEnhance.Brightness(part).enhance(.79)
        # Bend each piece along the bank: even at the curve into the entry
        # shaft, its existing cut edge stays buried under collidable soil.
        for u in range(part.width):
            x = left+start_x+u
            y = round(np.interp(x, roof_x, roof_y))-embed
            strip = part.crop((u, 0, u+1, part.height))
            roots.alpha_composite(strip, (x-left, y-top))
    roots.save(OUT/"hanging_roots.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    write_earth()
    write_roots()

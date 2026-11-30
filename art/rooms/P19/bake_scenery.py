"""Bake layered irrigation masonry and hardware from the project's native art library."""
from pathlib import Path

import numpy as np

from PIL import Image, ImageOps

ROOM = Path(__file__).resolve().parent
ROOT = ROOM.parents[2]
OUT = ROOT / "production/assets/scenery/p19"
NATIVE = ROOT / "assets/plains_v07/native"
WATERWORKS = ROOT / "assets/visual_director/waterworks_v1"
NEAREST = Image.Resampling.NEAREST


def native(name):
    return Image.open(NATIVE / (name + ".png")).convert("RGBA")


def tint(image, shadow, light):
    rgb = ImageOps.colorize(image.convert("L"), shadow, light).convert("RGBA")
    rgb.putalpha(image.getchannel("A"))
    return rgb


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # The blue-green interior is adapted to damp clay. The broad central bay
    # stays dim behind the scattering of playable mud shelves.
    wall = Image.open(ROOT / "assets/plains_v07/source/well_curved_wall-generated.png")
    wall = wall.convert("RGBA").resize((1120, 750), NEAREST)
    wall = tint(wall, "#141e20", "#788176")
    wall.convert("RGB").save(OUT / "canal_cut.webp", lossless=True)

    recess = Image.open(WATERWORKS / "waterworks_recess_v1.png").convert("RGBA")
    recess = recess.crop(recess.getbbox()).resize((885, 427), NEAREST)
    recess = tint(recess, "#18241f", "#9b936d")
    # The rear dam recedes into sediment below the irregular rubble foot. Its
    # two abutments extend behind the real side banks rather than stopping in air.
    alpha = np.asarray(recess.getchannel("A"), dtype=np.float32)
    yy,xx = np.indices(alpha.shape)
    toe = 410 + 16*np.sin(xx/61) + 7*np.sin(xx/23)
    alpha *= np.clip((toe-yy)/78,0,1)
    recess.putalpha(Image.fromarray(alpha.astype("uint8")))
    recess.save(OUT / "storage_apron.png", optimize=True)

    # The patrol gallery crosses the lower channel on a footed pier behind the
    # player's lane. Bury its flared base in the natural right bank.
    pier = Image.open(WATERWORKS / "well_abutment_left_v1.png").convert("RGBA")
    pier = tint(pier.crop(pier.getbbox()), "#202724", "#8d8d72")
    pier.resize((98,180), NEAREST).save(OUT / "gallery_buttress.png", optimize=True)

    # The sun reaches the upper sluice winch but loses its warmth at the toe.
    winch = native("well_winch_mount")
    winch.save(OUT / "winch.png", optimize=True)
    # The masonry lining has eroded where the lower tailrace opens into P20.
    # Use the same exposed sediment at both ends of the real drain.
    strata = Image.open(ROOT / "art/rooms/P20/strata_master.webp").convert("RGB")
    strata = strata.crop((386, 116, 943, 656)).resize((303,292), NEAREST)
    yy,xx = np.indices((strata.height, strata.width))
    ridge = 33 + 14*np.sin(xx/43) + 5*np.sin(xx/16)
    top = np.clip((yy-ridge)/76, 0, 1)
    east = np.clip((294-xx+12*np.sin(yy/37))/46, 0, 1)
    strata = strata.convert("RGBA")
    strata.putalpha(Image.fromarray((225*top*east).astype("uint8")))
    strata.save(OUT / "outlet_strata.png", optimize=True)

    # A thin, damp slipway moss is attached to fixed surfaces. Hardware on the
    # crumbling maintenance board is drawn by its own runtime component.
    post = native("mill_post_segment")
    post = tint(post,"#18211c","#8a7752")
    knee = Image.new("RGBA",(146,223))
    for y in (0,58,116,174):
        knee.alpha_composite(post.resize((16,60),NEAREST),(90,y))
    brace = tint(native("mill_corbel"),"#1a221c","#8d7a54")
    knee.alpha_composite(brace.resize((102,39),NEAREST),(6,10))
    knee.save(OUT / "inspection_knee.png",optimize=True)
    grass = native("bank_moss")
    grass.save(OUT / "silt_grass.png", optimize=True)


if __name__ == "__main__":
    main()

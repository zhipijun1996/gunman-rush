"""Build the P05 parallax coppice and native field marker from their masters."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUT = ROOT / "production/assets/scenery/p05"


def coppice():
    source = Image.open(HERE / "coppice_master.webp").convert("RGBA")
    native = source.resize((1320, 440), Image.Resampling.LANCZOS)
    alpha = native.getchannel("A")
    native = Image.blend(native, Image.new("RGBA", native.size, "#b8b7a5"), .17)
    native.putalpha(alpha)
    # The camera can descend another half-screen when walking into the lower wood.
    # Continue the nearest turf below its existing opaque edge so the sky never
    # cuts through the foot of the distant hillside.
    landscape = Image.new("RGBA", (1320, 700))
    landscape.paste(native, (0, 0))
    underside = ImageOps.flip(native.crop((0, 280, 1320, 440))).resize((1320, 260))
    landscape.paste(underside, (0, 440))
    landscape.save(OUT / "wood_edge.webp", lossless=True, method=4)


def lower_wood():
    """The clearing's tree line bends into the western cut, below the real headland."""
    scene = ROOT / "production/assets/scenery/forest"
    inner = Image.open(ROOT / "production/assets/world_elements/forest_stage/thorn_forest_v2.png").convert("RGBA").resize((410,231), Image.Resampling.LANCZOS)
    colour = np.array(inner)
    x = np.arange(inner.width)[None, :]
    y = np.arange(inner.height)[:, None]
    # The right end tapers into the outdoor glade, along the crowns rather
    # than creating a doorway or a cut vertical image border.
    edge = 382 - .26*(231-y) + 8*np.sin(y/28)
    fade = np.clip((edge-x)/105,0,1)
    colour[..., 3] = np.rint(245 * fade)
    Image.fromarray(colour).save(OUT / "western_underwood.webp", lossless=True, method=4)

    pods = np.array(Image.open(scene / "thorn_forest_v2_seed_pods.png").convert("RGBA"))
    # Only the luminous seed coats take on the cool flank light of the wood;
    # their bark and moss keep the forest palette shared with the other side.
    red, green, blue = (pods[...,i].astype(float) for i in range(3))
    light = np.clip((red-green+6)/38,0,1)*np.clip((green-blue-34)/45,0,1)
    pods[...,0] = (red*(1-.54*light)).astype(np.uint8)
    pods[...,1] = np.minimum(255,green*(1+.16*light)).astype(np.uint8)
    pods[...,2] = np.minimum(255,blue+100*light).astype(np.uint8)
    Image.fromarray(pods).save(OUT / "seed_light.png", optimize=True)


def summit_tread():
    """Use the same native sawn surface as the outdoor exit above the old bridge."""
    plank = Image.open(ROOT / "assets/plains_v07/native/mill_walkway.png").convert("RGBA")
    # P06 uses the full strip. P05 crops its eastern 80px, with the west
    # end buried in grass. Keep the saw cuts and native grain by removing
    # four inner rows to fit the 12px thick collision surfaces.
    face = Image.new("RGBA", (137, 12))
    for x, begin, width in ((0, 0, 8), (8, 32, 121), (129, plank.width - 8, 8)):
        face.paste(plank.crop((begin, 0, begin + width, 6)), (x, 0))
        face.paste(plank.crop((begin, 10, begin + width, 16)), (x, 6))
    face.save(OUT / "summit_tread.png", optimize=True)


def field_marker():
    # One fence post with its original grass foot, set on the road above the chest.
    fence = Image.open(ROOT / "production/assets/scenery/plains_trail/orchard_fence.png").convert("RGBA")
    stake = fence.crop((15, 0, 79, 73)).resize((29, 33), Image.Resampling.NEAREST)
    stake.save(OUT / "road_stake.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    coppice()
    field_marker()
    summit_tread()
    lower_wood()

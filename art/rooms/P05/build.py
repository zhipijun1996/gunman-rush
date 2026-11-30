"""Build the P05 parallax coppice and native field marker from their masters."""
from pathlib import Path

import math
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


def ridge_walk():
    timber = Image.open(ROOT / "production/assets/scenery/plains_trail/mill_timber_bent.png").convert("RGBA")
    # Width 164, world x481..645. Its sole y165..171 engages the actual y155
    # beam; both feet enter the y342 grass shelf. A second raked leg carries
    # the end towards the east and leaves the open route visible between legs.
    panel = Image.new("RGBA",(164,178))
    shaft = timber.crop((160,41,183,191))
    def oak(top,foot,width,shade):
        length = round(math.dist(top,foot))
        member = shaft.resize((width,length),Image.Resampling.NEAREST)
        px = np.array(member)
        px[...,:3] = (px[...,:3]*shade).astype(np.uint8)
        # Rotate about the midpoint so both saw cuts meet the prescribed seats.
        angle = math.degrees(math.atan2(foot[0]-top[0],foot[1]-top[1]))
        member = Image.fromarray(px).rotate(angle,Image.Resampling.NEAREST,expand=True)
        x = round((top[0]+foot[0]-member.width)*.5)
        y = round((top[1]+foot[1]-member.height)*.5)
        panel.alpha_composite(member,(x,y))

    # The east leg meets the post of the actual pass header above the deck.
    oak((157,3),(103,177),12,.79)
    oak((115,4),(62,71),9,.87)
    oak((31,4),(60,43),8,.83)
    oak((60,3),(56,178),15,.87)
    sole = timber.crop((37,21,153,37)).resize((127,7),Image.Resampling.NEAREST)
    panel.alpha_composite(sole,(14,0))
    shoe = timber.crop((148,183,194,217)).resize((25,16),Image.Resampling.NEAREST)
    panel.alpha_composite(shoe,(44,162))
    panel.save(OUT / "ridge_pier.png",optimize=True)

    # One half of the native bent, with the diagonal tenoned into its post.
    # The tie and walking surface are already rendered by platform.beam.
    stay = timber.crop((108,36,185,147)).resize((46,67),Image.Resampling.NEAREST)
    stay.save(OUT / "upper_stay.png",optimize=True)


def pass_timber():
    """Road headwall and short frame, shared across the P05/P06 vertical seam."""
    wood = Image.open(ROOT / "production/assets/scenery/plains_trail/mill_timber_bent.png").convert("RGBA")
    panel = Image.new("RGBA", (98, 187))
    # Two courses of retained wood are set under the grass lip on the town side.
    for y, source, height in [(0, (34, 22, 144, 41), 27), (27, (59, 21, 161, 41), 28)]:
        board = wood.crop(source).resize((98, height), Image.Resampling.NEAREST)
        panel.alpha_composite(board, (0, y))
    # The existing sawn diagonal joins the shorter cantilever to its bearing.
    stay = wood.crop((114, 41, 161, 91)).resize((38, 39), Image.Resampling.NEAREST)
    panel.alpha_composite(stay, (12, 53))
    post = wood.crop((159, 33, 185, 196)).resize((21, 139), Image.Resampling.NEAREST)
    panel.alpha_composite(post, (47, 48))
    strap = wood.crop((161, 27, 181, 52)).resize((18, 24), Image.Resampling.NEAREST)
    panel.alpha_composite(strap, (49, 34))
    panel.save(OUT / "pass_timber.png", optimize=True)


def field_marker():
    kit = ROOT / "art/world-art-v2/assets/pixel/v2"
    marker = Image.open(kit / "windchime_plains_v2_bell_wheel.png").convert("RGBA")
    marker.save(OUT / "ridge_chime.png", optimize=True)
    # One fence post with its original grass foot, set on the road above the chest.
    fence = Image.open(ROOT / "production/assets/scenery/plains_trail/orchard_fence.png").convert("RGBA")
    stake = fence.crop((15, 0, 79, 73)).resize((29, 33), Image.Resampling.NEAREST)
    stake.save(OUT / "road_stake.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    coppice()
    field_marker()
    lower_wood()
    ridge_walk()
    pass_timber()

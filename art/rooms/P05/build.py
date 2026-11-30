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
    # Use the real leaf silhouette from the P05 tree line. Sunlit crowns are
    # from the plain; the cooler forest interior appears beneath their boughs.
    grove = Image.open(HERE / "coppice_master.webp").convert("RGBA")
    crowns = np.array(grove.crop((60, 120, 1060, 710)).resize(inner.size, Image.Resampling.LANCZOS))
    treetop = np.argmax(crowns[..., 3] > 90, axis=0)
    canopy_mix = np.clip((y - treetop - 10) / 48, 0, 1)[..., None]
    crown_rgb = crowns[..., :3] * .85 + np.array([165, 169, 147]) * .15
    colour[..., :3] = np.rint(crown_rgb * (1 - canopy_mix) + colour[..., :3] * canopy_mix)
    edge = 382 - .26 * (231 - y) + 8 * np.sin(y / 28)
    glade = np.clip((edge - x) / 105, 0, 1)
    colour[..., 3] = np.rint(crowns[..., 3] * glade * .96)
    forest = Image.fromarray(colour)
    forest.alpha_composite(wooded_cutbank())
    forest.save(OUT / "western_underwood.webp", lossless=True, method=4)

    pods = np.array(Image.open(scene / "thorn_forest_v2_seed_pods.png").convert("RGBA"))
    # Only the luminous seed coats take on the cool flank light of the wood;
    # their bark and moss keep the forest palette shared with the other side.
    red, green, blue = (pods[...,i].astype(float) for i in range(3))
    light = np.clip((red-green+6)/38,0,1)*np.clip((green-blue-34)/45,0,1)
    pods[...,0] = (red*(1-.54*light)).astype(np.uint8)
    pods[...,1] = np.minimum(255,green*(1+.16*light)).astype(np.uint8)
    pods[...,2] = np.minimum(255,blue+100*light).astype(np.uint8)
    Image.fromarray(pods).save(OUT / "seed_light.png", optimize=True)


def wooded_cutbank():
    """A fixed, recessed field bank where the low road cuts into the wooded slope."""
    width, height = 410, 231
    earth = Image.open(ROOT / "art/rooms/P04/earth_section_master.webp").convert("RGB")
    native = earth.resize((540, 360), Image.Resampling.LANCZOS)
    soil = np.asarray(native.crop((10, 12, 420, 243)), dtype=float)
    # Sample the very same woodland whose crown stands over this road. Leaf
    # litter along the irregular upper edge ties the bank into its vegetation.
    wood = Image.open(HERE / "coppice_master.webp").convert("RGB")
    floor = np.asarray(wood.resize((840, 280), Image.Resampling.LANCZOS).crop((10, 190, 420, 274)), dtype=float)
    y, x = np.mgrid[:height, :width]
    world_x = x - 30
    outline = np.interp(world_x, [0, 35, 68, 99, 120, 150, 184, 209, 245, 273, 303, 325, 350, 377],
                        [648, 634, 623, 594, 583, 563, 549, 548, 550, 561, 573, 604, 621, 649])
    texture_noise = (soil[..., 1] - soil[..., 1].mean()) * .055
    surface = outline - 415 + 1.7 * np.sin(x / 8.0) + 2.5 * np.sin(x / 17.0) + texture_noise
    depth = y - surface
    leaf = floor[np.clip((depth + 43).astype(int), 0, floor.shape[0] - 1), x]
    tint = np.array([30, 40, 35])
    earth_tone = soil * np.array([.55, .65, .70]) + tint * .47
    leaf_tone = leaf * np.array([.41, .49, .44]) + tint * .42
    edge = np.clip((15 - depth) / 18, 0, 1)[..., None]
    rgb = np.clip(earth_tone * (1 - edge) + leaf_tone * edge, 0, 255)
    alpha = np.rint(255 * np.clip(depth / 2.0, 0, 1))
    return Image.fromarray(np.dstack([rgb, alpha]).astype(np.uint8))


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


def landing_bearer():
    """Assemble the two depth courses below the plank from the mill's native beam."""
    timber = Image.open(ROOT / "assets/plains_v07/native/mill_beam_segment.png").convert("RGBA")
    face = Image.new("RGBA", (126, 39))
    for x in (0, 63):
        face.alpha_composite(timber, (x, 0))
        face.alpha_composite(ImageOps.mirror(timber), (x, 15))
    face.save(OUT / "landing_bearer.png", optimize=True)


def recessed_bank():
    """A shaded continuation of the grass spur, behind the playable lower path."""
    width, height = 410, 255
    source = Image.open(ROOT / "art/rooms/P04/earth_section_master.webp").convert("RGB")
    native = ImageOps.fit(source, (width, height), method=Image.Resampling.LANCZOS)
    y, x = np.mgrid[:height, :width]
    levels = [0, 40, 72, 95, 127, 152, 184, 210, 238, 255]
    west = np.interp(y, levels, [165, 161, 136, 103, 77, 58, 39, 23, 5, 0])
    east = np.interp(y, levels, [405, 399, 377, 354, 344, 330, 334, 347, 368, 392])
    rock = np.asarray(native, dtype=float)
    grain = (rock[..., 1] - 55) * .16 + 2.4 * np.sin(y * .14)
    depth = np.minimum(x - west + grain, east - x - grain)
    # The outcrop sits a plane back from the tile edge. Let shale texture on
    # the lit right edge break its outline, with the foot lost in the meadow.
    edge_light = np.clip(1 - (east - x) / 42, 0, 1)[..., None]
    rgb = rock * .74 + np.array([47, 51, 39]) * .58 + edge_light * [11, 12, 7]
    alpha = 255 * np.clip(depth / 3 + .5, 0, 1)
    bank = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha]).astype(np.uint8))
    bank.save(OUT / "recessed_bank.webp", lossless=True, method=4)


def field_marker():
    # One fence post with its original grass foot, set on the road above the chest.
    fence = Image.open(ROOT / "production/assets/scenery/plains_trail/orchard_fence.png").convert("RGBA")
    stake = fence.crop((15, 0, 79, 73)).resize((29, 33), Image.Resampling.NEAREST)
    stake.save(OUT / "road_stake.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    coppice()
    field_marker()
    landing_bearer()
    recessed_bank()
    summit_tread()
    lower_wood()

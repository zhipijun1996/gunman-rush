"""Rebuild the western oak, mill cutaway, moving sails and distant farm roofs."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageOps

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUT = ROOT / "production/assets/scenery/p06"
TRAIL = ROOT / "production/assets/scenery/plains_trail"
LANCZOS = Image.Resampling.LANCZOS


def load(path):
    return Image.open(path).convert("RGBA")


def tone(image, saturation, brightness):
    return ImageEnhance.Brightness(ImageEnhance.Color(image).enhance(saturation)).enhance(brightness)


def oak():
    source = load(HERE / "oak-source.png").resize((600, 322), LANCZOS)
    tone(source, .69, .88).save(OUT / "west_oak.webp", lossless=True)


def mill():
    source = load(HERE / "mill-source.png")
    outline = source.getchannel("A").point(lambda alpha: 255 if alpha > 32 else 0)
    trimmed = source.crop(outline.getbbox()).resize((327, 520), LANCZOS)
    grain = np.asarray(tone(trimmed, .74, .84))
    # Source columns follow the two shaft uprights. The three footings sit
    # on adjoining steps of different heights, as seen from the crossroads.
    world_y = np.arange(28, 536)
    columns = []
    for x in range(662, 904):
        source_x = np.interp(x, [662, 767, 802, 824, 902], [0, 190, 243, 268, 327])
        foot_y = 535 if x < 696 else 525 if x < 739 else 515
        source_y = np.interp(world_y, [28, 92, 100, 395, 412, foot_y], [0, 78, 89, 366, 384, 519])
        column = grain[np.clip(source_y, 0, 519).astype(int), min(326, int(source_x))].copy()
        column[world_y > foot_y] = 0
        columns.append(column)
    body = Image.fromarray(np.stack(columns, axis=1))
    body.save(OUT / "mill_cutaway.webp", lossless=True)

    # Bring the contact surfaces forward one layer. The physical beam and
    # one-way shelf keep their real collision and share the painted top edge.
    facing = Image.new("RGBA", (250, 509))
    for left, top, right, bottom in [(709,111,742,412), (800,97,828,409),
                                     (689,99,828,117), (821,98,903,115)]:
        region = (left-662, top-28, right-662, bottom-28)
        facing.paste(body.crop(region), region[:2])
    wood = load(ROOT / "assets/plains_v07/native/mill_walkway.png")
    wood = wood.crop(wood.getbbox())
    for left, top, width, height in [(688,100,214,14), (738,163,70,10)]:
        board = np.array(wood.resize((width, height), LANCZOS))
        board[:, :, :2] = (board[:, :, :2] * .90).astype("uint8")
        board[:, :, 3] = 255
        facing.alpha_composite(Image.fromarray(board), (left-662, top-28))
    facing.save(OUT / "mill_facing.webp", lossless=True)

    blades = load(TRAIL / "junction_rotor.png")
    blades = ImageOps.pad(blades, (max(blades.size),)*2).resize((174,174), LANCZOS)
    tone(blades, .78, .86).save(OUT / "mill_sails.webp", lossless=True)


def town():
    # One farmhouse and its lower open shed form the distant end of the road.
    village = Image.new("RGBA", (196, 76))
    sheet = load(TRAIL / "station_houses.png")
    house = sheet.crop((0, 0, sheet.width // 2, sheet.height))
    house = house.crop(house.getbbox()).resize((68, 54), LANCZOS)
    shed = load(TRAIL / "waiting_shelter.png").resize((56, 36), LANCZOS)
    village.alpha_composite(shed, (81, 36))
    village.alpha_composite(house, (29, 15))
    colours = np.array(village)
    haze = np.array([168, 162, 136])
    colours[:, :, :3] = colours[:, :, :3] * .41 + haze * .59
    Image.fromarray(colours).save(OUT / "town_roofs.webp", lossless=True, method=4)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    oak()
    mill()
    town()

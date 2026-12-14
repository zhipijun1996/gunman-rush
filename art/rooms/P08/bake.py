"""Bake independently placeable P08 buildings from their registered painted elevation."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageChops

SOURCE = Path(__file__).resolve().parent / "source"
ROOT = SOURCE.parents[3]
OUTPUT = ROOT / "production/assets/scenery/p08"

# The two floors are at 868 and 1060 world units. Register each axis separately
# so each column stays plumb through both storeys of the public market.
SOURCE_X = (0, 111, 295, 496, 558, 625, 675, 782, 856, 1155, 1245, 1400, 1601)
WORLD_X = (0, 300, 545, 913, 1005, 1120, 1324, 1480, 1638, 1985, 2130, 2480, 2850)
SOURCE_Y = (0, 502, 642, 983)
WORLD_Y = (0, 868, 1060, 1750)

SILHOUETTES = {
    "west_station": [(92,426),(155,385),(157,370),(173,373),(174,385),(288,386),(356,416),(347,431),(347,499),(303,504),(82,502),(90,488)],
    "observation_hoist": [(451,0),(666,0),(665,35),(643,40),(631,93),(625,385),(650,421),(644,434),(640,503),(465,504),(467,434),(451,432),(472,407),(488,397),(484,75),(471,53)],
    "mira_arcade": [(634,401),(663,375),(707,338),(771,302),(950,297),(1002,299),(1057,295),(1158,299),(1164,274),(1181,268),(1181,258),(1187,262),(1199,260),(1197,292),(1247,302),(1284,379),(1267,398),(1253,408),(1251,496),(1232,514),(1228,642),(710,644),(689,632),(675,522),(661,494),(662,410)],
    "east_workshop": [(1252,416),(1304,389),(1338,389),(1385,383),(1458,389),(1516,415),(1514,431),(1500,434),(1502,496),(1254,503)],
    "courtyard_stair": [(670,493),(689,502),(704,511),(701,531),(611,628),(582,643),(504,644),(482,663),(480,629),(518,595),(549,575),(604,541),(644,511)],
}


def register(image, filter_mode=Image.Resampling.NEAREST):
    registered = Image.new(image.mode, (2850, 1750))
    for i, (left, right) in enumerate(zip(SOURCE_X, SOURCE_X[1:])):
        for j, (top, bottom) in enumerate(zip(SOURCE_Y, SOURCE_Y[1:])):
            rect = (WORLD_X[i], WORLD_Y[j], WORLD_X[i+1], WORLD_Y[j+1])
            fragment = image.crop((left, top, right, bottom))
            registered.paste(fragment.resize((rect[2]-rect[0], rect[3]-rect[1]), filter_mode), rect)
    return registered


def hoist_frame(image, outline):
    # Work in the carpenter's frame coordinates. Air between the ropes and
    # struts must reveal the same moving horizon as the outside of the frame.
    frame = Image.new("L", image.size)
    pen = ImageDraw.Draw(frame)
    def point(xy):
        return (round(450 + xy[0]/1.5), round(xy[1]/1.5))
    def beam(points, width):
        pen.line([point(xy) for xy in points], fill=255, width=width)
    for left in (61,248):
        a,b = point((left,63)), point((left+17,622))
        pen.rectangle((a,b),fill=255)
    beam([(16,62),(65,116)],9)
    beam([(312,62),(257,121)],9)
    for y in (152,286,412,535):
        for x, dx in ((73,32),(255,-27)):
            beam([(x,y),(x+dx,y-35)],4)
            beam([(x,y),(x+dx,y)],4)
    for x in (118,214):
        beam([(x,25),(x,607)],2)
    beam([(95,72),(95,110),(142,110),(138,74)],4)
    # Preserve the ends and open railing of the upper observation deck.
    px = image.load()
    for y in range(55):
        for x in range(386,780):
            r,g,b=px[x,y]
            if r>b*1.04 and g<175 and r<197:
                pen.point((x,y),fill=255)
    frame.paste(outline.crop((0,395,image.width,image.height)),(0,395))
    return frame


def garden_projection(landscape):
    # The shop and elevator need distinct street anchors. Below the court
    # those shop coordinates would over-stretch the individual flower heads.
    garden = register(landscape)
    for y in range(1060,1750):
        t = min(1, (y-1060)/155)
        t = t*t*(3-2*t)
        row = round(642+(y-1060)*(982-642)/(1749-1060))
        start = 1120
        for i in range(SOURCE_X.index(625)+1,len(SOURCE_X)):
            sx = SOURCE_X[i]
            end = round(WORLD_X[i]*(1-t) + (1120+(sx-625)*1730/976)*t)
            fragment=landscape.crop((SOURCE_X[i-1],row,sx,row+1))
            garden.paste(fragment.resize((end-start,1),Image.Resampling.NEAREST),(start,y))
            start=end
    return garden


def save_piece(name, image):
    bounds = image.getchannel("A").getbbox()
    image.crop(bounds).save(OUTPUT / (name + ".webp"), quality=94, method=5)
    # Room dressing uses bottom-centre anchors, including for cropped pieces.
    return [(bounds[0]+bounds[2])/2, bounds[3]]


def timber_opening(width):
    grain = Image.open(ROOT / "assets/plains_v07/native/mill_beam_segment.png").convert("RGB")
    wood = Image.new("RGBA", (width, 14))
    ink = ImageDraw.Draw(wood)
    for x in range(0, width, 19):
        w = min(19, width-x)
        chip = grain.crop((13+x%20, 4, 13+x%20+w, 17)).convert("RGBA")
        wood.paste(chip, (x, 1))
        ink.line((x, 3, x, 13), fill="#4E3A2A")
        ink.line((x+2, 1, x+w-1, 1), fill="#B49670")
    for x in (4, width-8):
        ink.rectangle((x, 2, x+3, 11), fill="#544B3D")
        ink.point((x+1, 4), fill="#C4B8A0")
    return wood


def bake_stair_rail(stair):
    # Only the street-facing timber passes in front of the boots. The stone
    # treads and the flowerbed stay in the stair's original rear layer.
    timber = Image.new("L", stair.size)
    pen = ImageDraw.Draw(timber)
    pen.polygon([(130,149),(143,142),(180,113),(199,98),(233,70),(276,57),
                 (349,34),(402,18),(440,10),(440,17),(404,25),(351,42),
                 (278,64),(236,78),(203,105),(181,122),(146,149),(131,154)], fill=255)
    for x, top, width, bottom in [(141,146,10,197),(165,130,7,171),(184,113,10,149),
                                   (203,106,7,138),(220,91,6,127),(235,76,10,119),
                                   (275,63,9,105),(309,52,9,93),(345,41,8,83),
                                   (378,35,7,72),(399,26,8,67),(436,14,7,52)]:
        pen.rectangle((x, top, x+width-1, bottom), fill=255)
    pen.polygon([(146,179),(174,161),(205,137),(236,115),(275,105),(347,81),
                 (440,51),(443,52),(440,69),(348,96),(281,119),(240,134),
                 (207,156),(177,181),(150,197)], fill=255)
    rail = stair.copy()
    rail.putalpha(ImageChops.multiply(timber, stair.getchannel("A")))
    rail.save(OUTPUT / "courtyard_stair_rail.webp", lossless=True)


def bake_interiors():
    # Register the painted threshold and service furniture at character scale.
    # Wider scenery bays absorb the difference; door leaves keep their width.
    plates = {
        "west_station": ((0, 159, 222, 401, 528, 832), (0, 100, 163, 440, 567, 832), 381),
        "mira_shop": ((0, 137, 181, 341, 645, 832), (0, 110, 154, 341, 645, 832), 391),
    }
    for name, (painted_x, world_x, threshold) in plates.items():
        with Image.open(SOURCE / (name + "_interior.webp")) as image:
            plate = image.resize((832, 480), Image.Resampling.LANCZOS)
        result = Image.new("RGB", plate.size)
        for left, right, x, end_x in zip(painted_x, painted_x[1:], world_x, world_x[1:]):
            for top, bottom, y, end_y in ((0, threshold, 0, 384), (threshold, 480, 384, 480)):
                part = plate.crop((left, top, right, bottom))
                result.paste(part.resize((end_x - x, end_y - y), Image.Resampling.LANCZOS), (x, y))
        if name == "west_station":
            # Clear the former painted bench beneath the window. The actual
            # charging station is assembled in Godot at the existing anchor.
            patch = Image.open(SOURCE / "west_station_wall_patch.webp").convert("RGB")
            blend = Image.new("L", patch.size)
            for y in range(patch.height):
                for x in range(patch.width):
                    edge = min(x, patch.width - 1 - x, y, patch.height - 1 - y)
                    blend.putpixel((x,y), min(255, edge * 64))
            result.paste(patch, (438,347), blend)
        result.save(OUTPUT / (name + "_interior.webp"), quality=94, method=6)


def bake():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    bake_interiors()
    original = Image.open(SOURCE / "street_elevation.webp").convert("RGB")
    valley = Image.open(SOURCE / "open_valley.webp").convert("RGB").resize(original.size)
    landscape = original.copy()
    available = Image.new("L", original.size, 255)
    color = register(original)
    anchors = {}
    for name, vertices in SILHOUETTES.items():
        mask = Image.new("L", original.size)
        ImageDraw.Draw(mask).polygon(vertices, fill=255)
        if name == "observation_hoist":
            mask = hoist_frame(original, mask)
        layer = color.copy().convert("RGBA")
        layer.putalpha(register(Image.composite(mask, Image.new("L", original.size), available)))
        anchors[name] = save_piece(name, layer)
        if name == "courtyard_stair":
            bake_stair_rail(layer.crop(layer.getchannel("A").getbbox()))
        landscape.paste(valley, mask=mask)
        available = ImageChops.subtract(available,mask)
    # The skyline is free to scroll. The gardens in front, which include the
    # real stair returns, must move with the room and stay under the feet.
    # Keep the close western oak canopy attached to its trunk.
    ground = garden_projection(landscape).convert("RGBA")
    depth = Image.new("L", original.size)
    pixels = depth.load()
    paint = landscape.load()
    for y in range(original.height):
        alpha = max(0, min(255, round((y-279)*255/71)))
        for x in range(original.width):
            r,g,b = paint[x,y]
            canopy = x < 480 and y < 333 and g > b*1.08 and min(r,g) < 136
            pixels[x,y] = 255 if canopy else alpha
    ground.putalpha(register(depth))
    anchors["orchard_and_plain"] = save_piece("orchard_and_plain", ground)
    # This wide landscape runs on the retained world's existing midground parallax.
    far = valley.crop((0,0,1601,465))
    far.resize((2850,805),Image.Resampling.NEAREST).save(OUTPUT / "valley_depth.webp",quality=91,method=5)
    # Upper arrival and waiting bays are part of the timber frame. Draw both
    # support heights so a returning player visibly lands in the observation gallery.
    landing = Image.new("RGBA", (210, 85))
    brace = ImageDraw.Draw(landing)
    for a, b in [((8, 30), (70, 81)), ((117, 14), (76, 59))]:
        brace.line((a,b), fill="#634e3a", width=7)
    landing.alpha_composite(timber_opening(117), (0,20))
    landing.alpha_composite(timber_opening(96), (112,0))
    landing.save(OUTPUT / "observation_landing.webp", lossless=True)
    timber_opening(181).save(OUTPUT / "stairhead_boards.webp", lossless=True)
    timber_opening(126).save(OUTPUT / "gallery_grating.webp", lossless=True)
    # The first three paving stones on the west road share the adjacent
    # room's original 32px grass-to-masonry crown.
    crown = Image.open(ROOT / "production/assets/plains_v07/native/grass_masonry_transitions.png").convert("RGBA").crop((0,0,96,9))
    crown.save(OUTPUT / "road_verge.webp", lossless=True)
    return anchors


if __name__ == "__main__":
    for name, at in bake().items():
        print(f"{name}: {at}")

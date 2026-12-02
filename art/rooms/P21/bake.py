"""Register the courtyard painting and its five architectural pieces to room P21."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance

HERE = Path(__file__).resolve().parent
SCENERY = HERE.parents[2] / "production/assets/scenery"
OUTPUT = SCENERY / "p21"
OUTPUT.mkdir(exist_ok=True)
FILTER = Image.Resampling.LANCZOS


def read(path):
    return Image.open(path).convert("RGBA")


def save(image, name):
    image.save(OUTPUT / (name + ".webp"), quality=94, method=5)


def blank(size):
    return Image.new("RGBA", size)


def place(layer, source, x, y, width, height):
    layer.alpha_composite(source.resize((width, height), FILTER), (x, y))


# Register the painted mill to the horizon without moving either battle deck.
original = read(HERE / "source/yard-original.webp").resize((2000, 725), FILTER)
horizon = blank(original.size)
marks = [(0, 0), (240, 400), (490, 735), (835, 980), (1540, 1540), (2000, 2000)]
for (left, start), (right, stop) in zip(marks, marks[1:]):
    place(horizon, original.crop((left, 0, right, 725)), start, 0, stop - start, 725)
# Beyond the retaining wall the path descends, while the distant hills stay level.
# Extend the unbuilt meadow behind the east shed separately from its architecture.
yard = horizon.copy()
yard.paste(horizon, (0, -32))
meadow = horizon.crop((930, 0, 1500, 528)).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
extension = blank((570, 725))
extension.paste(meadow, (0, -32))
field = read(SCENERY / "plains_trail/market_field.webp").crop((570, 230, 1140, 515))
field = ImageEnhance.Color(field).enhance(1.2)
field = Image.blend(field, Image.new("RGBA", field.size, (177, 154, 93, 255)), 0.21)
blend = Image.new("L", field.size)
ramp = ImageDraw.Draw(blend)
for y in range(field.height):
    ramp.line((0, y, field.width, y), fill=min(255, round(255 * y / 50)))
extension.paste(field, (0, 440), blend)
fade = Image.new("L", (570, 725))
pen = ImageDraw.Draw(fade)
for x in range(570):
    pen.line((x, 0, x, 725), fill=min(255, round(255 * x / 85)))
yard.paste(extension, (1430, 0), fade)
save(yard, "windmill_yard")

# The shed is on the lower road. Give its eaves and chimney their own silhouette.
shed = horizon.crop((1600, 295, 2000, 605))
mask = Image.new("L", shed.size)
outline = [(15, 140), (139, 67), (339, 46), (339, 12), (355, 9),
           (377, 13), (377, 42), (400, 38), (400, 304), (20, 301),
           (20, 275), (44, 271), (45, 179), (29, 151), (17, 151)]
cut = ImageDraw.Draw(mask)
cut.polygon(outline, fill=255)
cut.polygon([(58, 180), (87, 147), (98, 169), (98, 223),
             (73, 224), (71, 255), (59, 261)], fill=0)
shed.putalpha(mask)
save(shed, "east_shed")

abutment = blank((540, 505))
place(abutment, read(HERE / "source/sill-art.webp"), -73, -410, 685, 918)
save(abutment, "town_abutment")

bent = read(SCENERY / "plains_trail/mill_timber_bent.png")
boards = read(SCENERY / "p08/stairhead_boards.webp")
post = bent.crop((13, 45, 31, 196))
stairs = blank((260, 400))
for x, top, bottom in [(223, 84, 375), (283, 84, 375), (371, 180, 475)]:
    place(stairs, post, x - 160, top - 76, 13, bottom - top)
for x, y, width in [(165, 80, 130), (300, 176, 96), (206, 272, 102)]:
    x -= 160
    y -= 76
    place(stairs, boards, x, y, width, 12)
    place(stairs, bent.crop((21, 30, 82, 82)), x + 7, y + 11, 34, 27)
    place(stairs, bent.crop((112, 31, 175, 82)), x + width - 40, y + 11, 32, 27)
save(stairs, "town_stairs")

for name, depth in [("west_gallery", 86), ("east_gallery", 98)]:
    deck = blank((156, depth))
    place(deck, bent.crop((7, 24, 190, 215)), 3, 6, 150, depth - 6)
    place(deck, boards, 0, 0, 156, 12)
    save(deck, name)
lintel = blank((95, 123))
place(lintel, post, 17, 10, 12, 111)
place(lintel, bent.crop((24, 24, 169, 43)), 0, 0, 95, 14)
place(lintel, post, 83, 5, 12, 118)
save(lintel, "east_lintel")

# The east tower stands across the 75-unit drop. Its outer guide transfers
# the load to a timber upright on the lower terrace and a brace into the bank.
pier = blank((44, 82))
place(pier, post, 26, 1, 9, 77)
place(pier, bent.crop((112, 32, 168, 87)), 0, 4, 31, 46)
place(pier, bent.crop((11, 195, 31, 212)), 21, 70, 19, 12)
save(pier, "lower_gate_pier")

"""Build the lower tower foundation and town retaining wall. Cut open the three archways through the coursed masonry so the native landscape remains visible beneath them."""
from PIL import Image, ImageDraw, ImageEnhance
from pathlib import Path
import math, random
repository = Path(__file__).resolve().parents[3]
source_atlas = Image.open(repository / 'art/rooms/P09/clock-court-source.webp').convert('RGBA')
width, height = (960, 1092)
world_top = 862
world_left = 10
mask = Image.new('L', (width, height))
openings = ImageDraw.Draw(mask)

def stone_polygon(points):
    openings.polygon([(x - world_left, y - world_top) for x, y in points], fill=255)
stone_polygon([(-20, 868), (296, 868), (296, 984), (270, 1013), (230, 1018), (210, 1072), (145, 1091), (77, 1145), (-20, 1168)])
stone_polygon([(166, 1267), (955, 1267), (955, 1850), (887, 1850), (887, 1996), (384, 1996), (384, 1962), (309, 1962), (294, 1995), (150, 1995), (150, 1750), (183, 1700), (183, 1601), (234, 1531), (234, 1374), (166, 1358)])
variation = random.Random(908)
source = source_atlas.crop((207, 578, 248, 632)).convert('RGB')
source = source.resize((87, 54), Image.Resampling.LANCZOS)
source = ImageEnhance.Color(source).enhance(0.63)
source = ImageEnhance.Brightness(source).enhance(0.81)
masonry = Image.new('RGBA', (width, height))
brush = ImageDraw.Draw(masonry)
for y in range(0, height, 22):
    offset = variation.randrange(15, 38)
    for x in range(-offset, width, 51):
        tile = source.crop((variation.randrange(0, 28), variation.randrange(0, 15), 81, 48)).resize((50, 21))
        masonry.paste(tile, (x, y))
        brush.line((x, y, x + 49, y), fill='#756e60', width=1)
        brush.line((x, y + 20, x + 50, y + 20), fill='#4b473d', width=1)
for left, right, spring, bottom in [(189, 317, 1820, 1955), (354, 529, 1516, 1955), (573, 778, 1516, 1860)]:
    arch_left = left - world_left
    arch_right = right - world_left
    spring_y = spring - world_top
    end = bottom - world_top
    radius = (arch_right - arch_left) // 2
    openings.pieslice((arch_left, spring_y - radius, arch_right, spring_y + radius), 180, 360, fill=0)
    openings.rectangle((arch_left, spring_y, arch_right, end), fill=0)
    for offset, color in [(10, '#443e32'), (8, '#a39371'), (5, '#aa9c83'), (2, '#5c5141')]:
        brush.arc((arch_left - offset, spring_y - radius - offset, arch_right + offset, spring_y + radius + offset), 180, 360, fill=color, width=3)
        for edge in [arch_left - offset, arch_right + offset]:
            brush.line((edge, spring_y, edge, end), fill=color, width=2)
    for degrees in range(190, 355, 13):
        radians = math.radians(degrees)
        center_x = (arch_left + arch_right) // 2
        brush.line((center_x + math.cos(radians) * radius, spring_y + math.sin(radians) * radius, center_x + math.cos(radians) * (radius + 10), spring_y + math.sin(radians) * (radius + 10)), fill='#5f5848', width=2)
for y, left, right in [(1268, 166, 955), (1293, 166, 955), (868, 0, 296), (891, 0, 294)]:
    brush.rectangle((left - world_left, y - world_top, right - world_left, y + 4 - world_top), fill='#9d937e')
    brush.line((left - world_left, y + 5 - world_top, right - world_left, y + 5 - world_top), fill='#413d35', width=3)
masonry.putalpha(mask)
masonry.save(repository / 'production/assets/scenery/p09/foundation_vaults.webp', quality=87, method=3)

"""Paint the paired rails, alternating posts and individual horizontal treads of every real courtyard stair. The eastern road and service well share the same world-coordinate canvas."""
from PIL import Image, ImageDraw
from pathlib import Path
import json, math, random
root = Path(__file__).resolve().parents[3]
room = json.load(open(root / 'production/rooms/world/P09.json'))
image = Image.new('RGBA', (870, 1957))
draw = ImageDraw.Draw(image)
world_left = 80

def line(start, end, color, width=1):
    draw.line((start[0] - world_left, start[1], end[0] - world_left, end[1]), fill=color, width=width)

def rect(start, end, color):
    draw.rectangle((start[0] - world_left, start[1], end[0] - world_left, end[1]), fill=color)
weathering = random.Random(908)

def pier(x, y, base, width):
    for tread_y in range(y, base, 11):
        base_y = min(base, tread_y + 10)
        rect((x, tread_y), (x + width, base_y), '#4d4942')
        cut = x + weathering.randrange(4, max(5, width - 4))
        for start, end in [(x, cut), (cut + 2, x + width)]:
            rect((start, tread_y + 1), (end, base_y - 2), weathering.choice(['#706858', '#736951', '#645d52', '#82755d']))
            line((start + 2, tread_y + 1), (end, tread_y + 1), '#99866b')
for x, y, base, width in [(185, 1701, 1958, 31), (503, 1460, 1949, 30), (745, 1268, 1738, 42), (505, 1074, 1455, 27)]:
    pier(x, y, base, width)
for entity in room['entities'].values():
    if entity['definition_id'] != 'platform.stairs':
        continue
    properties = entity['properties']
    x, y = properties['position']
    dx, dy = properties['rise_to']
    count = math.ceil(-dy / 8)
    kind = 'stone' if y >= 800 else 'iron'
    upper = (x + dx, y + dy)
    stone_colors = ('#756f5c', '#c4ae82', '#373a36') if kind == 'stone' else ('#7c6650', '#c0a075', '#363633')
    for offset, color, width in [(17, '#343a36', 9), (12, '#756852', 8), (11, '#a58e69', 2)]:
        line((x, y + offset), (upper[0], upper[1] + offset), color, width)
    for index in range(0, count, 5):
        fraction = index / count
        post_x = round(x + dx * fraction)
        tread_y = round(y + dy * fraction)
        line((post_x, tread_y - 27), (post_x, tread_y + 11), '#3e3c35', 5)
        line((post_x - 1, tread_y - 25), (post_x - 1, tread_y + 5), '#9e865f', 2)
        if index:
            rect((post_x - 2, tread_y - 27), (post_x + 2, tread_y - 24), '#b0966f')
    line((x, y - 27), (upper[0], upper[1] - 27), '#443d33', 4)
    line((x, y - 29), (upper[0], upper[1] - 29), '#a38c66', 2)
    for index in range(count):
        start, end = sorted((round(x + dx * index / count), round(x + dx * (index + 1) / count)))
        tread_y = round(y + dy * (index + 1) / count)
        rect((start - 1, tread_y), (end + 1, tread_y + 7), stone_colors[2])
        rect((start, tread_y), (end, tread_y + 4), stone_colors[0])
        line((start, tread_y), (end, tread_y), stone_colors[1])
        if end - start > 4:
            line((start + 2, tread_y + 3), (end - 2, tread_y + 3), '#9c8e76')
image.save(root / 'production/assets/scenery/p09/court_galleries.webp', lossless=True, method=3)

"""Seat the keyed workshop on the four terrain levels and brace its walkable balconies."""
from pathlib import Path
from PIL import Image, ImageDraw

room = Path(__file__).resolve().parent
source = Image.open(room / "tuning-shed-source.webp").convert("RGBA")
out = Image.new("RGBA", (743, 598))
out.paste(source)
# The still-open eastern gallery has two feet in the lower exercise yard.
for x0, x1 in ((359, 404), (665, 724)):
    timber = source.crop((x0, 460, x1, 480))
    for y in range(480, 585, 18):
        out.paste(timber, (x0, y))
    out.paste(source.crop((x0, 470, x1, 495)), (x0, 573))
out.paste((0, 0, 0, 0), (407, 480, 662, 495))
# Balcony framing embraces the tower posts. The walking faces are actual
# platform.timber instances. Each brace starts just beneath its own deck.
draw = ImageDraw.Draw(out)
origin = (295, 67)
def brace(a, b, width):
    for shade, w in (("#423326",width),("#75583b",width-3),("#937551",2)):
        draw.line((a[0]-origin[0],a[1]-origin[1],b[0]-origin[0],b[1]-origin[1]),fill=shade,width=w)
for a,b in (((510,86),(427,144)),((485,217),(452,248)),((603,333),(560,366)),((355,447),(384,476))):
    brace(a,b,9)
out.save(room.parents[2] / "production/assets/scenery/p18/tuning_shed.webp", lossless=True, method=4)

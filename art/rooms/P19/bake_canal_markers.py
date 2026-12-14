"""Original pixel work for the P19 candidate. Native resolution, bottom-centre anchors."""
from pathlib import Path
from hashlib import sha256
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[3] / "production/assets/scenery/p19"


def save(image, name):
    path = OUT / f"{name}.png"
    image.save(path)
    print(path.name, image.size, sha256(path.read_bytes()).hexdigest())


def bolt(draw, x, y):
    draw.rectangle((x-1, y-1, x+1, y+1), "#251f22")
    draw.point((x, y), "#f4dc93")


def tide_post():
    # Enamelled high-water stave. The white crest is painted on the stake,
    # so the live surface can leave it behind as the sluice drains.
    image = Image.new("RGBA", (20, 64))
    d = ImageDraw.Draw(image)
    d.rectangle((2, 2, 17, 63), "#241e25")
    d.rectangle((4, 3, 15, 62), "#684231")
    d.rectangle((5, 3, 6, 62), "#ac7650")
    for i in range(3):
        y = 31 + 10*i
        d.polygon([(4, y), (15, y-5), (15, y), (4, y+5)], "#c84329")
        d.line([(4, y), (15, y-5)], "#ffb66b", 2)
    d.rectangle((0, 1, 19, 25), "#32232a")
    d.rectangle((1, 2, 18, 23), "#932e27")
    d.rectangle((2, 3, 17, 4), "#ffc577")
    d.rectangle((3, 6, 16, 21), "#cf4c2c")
    for y in (12, 17):
        d.line([(2, y), (6, y-3), (11, y), (16, y-3)], "#fff4bd", 2)
    for y in (4, 21, 59):
        for x in (3, 16):
            bolt(d, x, y)
    save(image, "high_water_stave")


def drain():
    # Two brass-edged vanes pointing into the clear span between the shelf
    # and threshold. No horizontal line across the actual drop.
    image = Image.new("RGBA", (116, 76))
    d = ImageDraw.Draw(image)
    for x in (3, 99):
        d.rectangle((x, 0, x+13, 39), "#29242a")
        d.rectangle((x+2, 1, x+10, 38), "#755136")
        d.line((x+3, 1, x+3, 37), "#c18c54", 2)
        for y in (4, 30):
            bolt(d, x+6, y)
    for y in (4, 24):
        for dy, w, col in [(0, 13, "#28242b"), (0, 9, "#775433"), (-3, 4, "#ffe297"), (2, 3, "#a96d34")]:
            d.line([(6, y+dy+5), (57, y+dy+42), (109, y+dy+5)], col, w, joint="curve")
        for x in (10, 57, 105):
            bolt(d, x, y+(42 if x == 57 else 8))
    save(image, "sluice_vanes")


if __name__ == "__main__":
    tide_post()
    drain()

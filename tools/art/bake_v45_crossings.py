"""Bake two cross-room masonry facades at their authored pixel scale."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance

ROOT = Path(__file__).resolve().parents[2]
SOURCES = ROOT / "art/rooms"
SCENERY = ROOT / "production/assets/scenery"


def bake_pair(source, silhouette, limits, seam, scale, exterior, interior, clean_piece=None):
    with Image.open(SOURCES / source) as image:
        facade = image.convert("RGBA")
    if clean_piece:
        sample, position = clean_piece
        facade.paste(facade.crop(sample), position)
    mask = Image.new("L", facade.size)
    ImageDraw.Draw(mask).polygon(silhouette, fill=255)
    facade.putalpha(mask)

    left, top, right, floor = limits
    crops = ((left, top, seam, floor), (seam, top, right, floor))
    for output, box in zip((exterior, interior), crops, strict=True):
        piece = facade.crop(box)
        size = tuple(round(length * scale) for length in piece.size)
        piece.resize(size, Image.Resampling.LANCZOS).save(SCENERY / output, lossless=True)


def bake_street():
    with Image.open(SOURCES / "P09/first-street-source.webp") as image:
        silhouette = image.getchannel("A").point(lambda value: 255 if value >= 128 else 0)
        image = image.crop(silhouette.getbbox())
        image = ImageEnhance.Brightness(image).enhance(.79)
        height = round(image.height * 625 / image.width)
        image.resize((625, height), Image.Resampling.LANCZOS).save(
            SCENERY / "gear_city/first_street.webp", lossless=True,
        )


if __name__ == "__main__":
    bake_pair(
        "P09/city-gate-source.webp",
        [(241,651),(241,609),(315,607),(318,538),(311,430),(293,382),
         (338,350),(389,382),(391,396),(535,342),(520,331),(578,294),
         (647,343),(677,332),(650,308),(758,208),(758,150),(772,125),
         (1440,122),(1460,131),(1480,189),(1511,246),(1546,201),(1553,137),
         (1573,124),(1578,191),(1609,177),(1617,139),(1649,127),
         (1651,167),(1671,147),(1671,651)],
        (241,118,1672,652), 1172, .72,
        "p09/city_gate.webp", "gear_city/city_gate_inner.webp",
        clean_piece=((449,591,519,652),(511,591)),
    )
    bake_pair(
        "P12/clock-gate-source.webp",
        [(919,0),(1671,0),(1671,672),(867,672),(877,617),(882,571),
         (886,525),(899,492),(914,454),(927,407),(938,350),(948,278),
         (954,209),(959,126),(963,52),(963,0)],
        (813,0,1672,670), 1450, .73,
        "p12/clock_gate.webp", "clockheart/clock_gate_inner.webp",
    )
    bake_street()

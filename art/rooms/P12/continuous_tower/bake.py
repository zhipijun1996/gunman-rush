"""Bake P12's continuous facade into the native pixel scale used by the room."""
from pathlib import Path

from PIL import Image

SOURCE = Path(__file__).with_name("source.png")
REPO = SOURCE.resolve().parents[4]
DESTINATION = REPO / "production/assets/scenery/p12_tower_rework/clock_tower.webp"
SPRITE_WIDTH = 594


def opaque_silhouette(image):
    return image.getchannel("A").point(lambda value: 255 if value >= 128 else 0)


def bake():
    with Image.open(SOURCE) as source:
        native = source.convert("RGBA")
    alpha = opaque_silhouette(native)
    native.putalpha(alpha)
    crop = native.crop(alpha.getbbox())
    height = round(SPRITE_WIDTH * crop.height / crop.width)
    tower = crop.resize((SPRITE_WIDTH, height), Image.Resampling.LANCZOS)
    mask = opaque_silhouette(tower)
    sprite = Image.new("RGBA", tower.size)
    sprite.paste(tower, mask=mask)
    sprite.putalpha(mask)
    sprite.save(DESTINATION, lossless=True, method=6)


if __name__ == "__main__":
    bake()

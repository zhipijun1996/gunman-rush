"""Prepare the P20 silt pocket at native world scale. Materials and collisions stay in the room."""
from pathlib import Path

from PIL import Image, ImageEnhance

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUTPUT = ROOT / "production/assets/scenery/p20"
NATIVE = ROOT / "assets/plains_v07/native"


def resize_width(image, width):
    return image.resize((width, round(width * image.height / image.width)), Image.Resampling.LANCZOS)


def wheel():
    source = Image.open(HERE / "wheel_master.webp").convert("RGBA")
    body = source.getchannel("A").point(lambda a: 255 if a > 60 else 0)
    wheel = resize_width(source.crop(body.getbbox()), 244)
    wheel = ImageEnhance.Color(wheel).enhance(.83)
    wheel.save(OUTPUT / "retired_wheel.png", optimize=True)


def strata():
    source = Image.open(HERE / "strata_master.webp").convert("RGB")
    field = source.resize((850, 536), Image.Resampling.LANCZOS)
    field = ImageEnhance.Color(field).enhance(.82)
    field = ImageEnhance.Brightness(field).enhance(.82)
    field.save(OUTPUT / "silt_inner_wall.webp", lossless=True, method=6)


def landing():
    # Only the two corbels attach under the real timber deck. Remove the
    # source's second top board so there is one legible walking surface.
    source = Image.open(NATIVE / "mill_corbel.png").convert("RGBA")
    source = source.crop(source.getbbox())
    knees = resize_width(source, 166)
    knees = knees.crop((0, 7, knees.width, knees.height))
    knees = ImageEnhance.Brightness(knees).enhance(.72)
    knees.save(OUTPUT / "landing_knees.png", optimize=True)


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    wheel()
    strata()
    landing()

"""Bake native rooted stems at the P04 trail entrance, in world coordinates."""
from pathlib import Path

from PIL import Image, ImageEnhance, ImageOps

ROOT = Path(__file__).resolve().parents[3]
FIELD = ROOT / "assets/plains_v07/native"
OUTPUT = ROOT / "production/assets/scenery/p04/grass_bank.png"
ORIGIN = (388, 432)
SIZE = (157, 100)


def attach(image, plant, size, foot, west=False, light=1.0):
    # The grain tuft's root is 24% from its left edge. Its heads can lean
    # across the opening while the foot remains on an actual soil surface.
    plant = plant.resize(size, Image.Resampling.LANCZOS)
    plant = ImageEnhance.Brightness(plant).enhance(light)
    if west:
        plant = ImageOps.mirror(plant)
    x = round(foot[0] - size[0] * (.76 if west else .24)) - ORIGIN[0]
    y = foot[1] - size[1] - ORIGIN[1]
    image.alpha_composite(plant, (x, y))


def build():
    stems = Image.open(FIELD / "concealing_grass.png").convert("RGBA")
    grass = Image.new("RGBA", SIZE)
    # Inward and outward leaning fans spring from the sill at y497. Shorter
    # outer heads grow from the gully at y525 (28 units below). Only plant
    # pixels enter the foreground fade; the turf, cavern and stairs stay put.
    plants = [
        ((87, 49), (437, 525), False, .68),
        ((57, 35), (424, 525), True, .88),
        ((107, 59), (489, 497), True, .67),
        ((80, 50), (483, 497), False, .63),
        ((98, 53), (480, 497), True, .83),
        ((72, 48), (470, 497), False, .80),
        ((84, 44), (464, 497), True, .98),
        ((58, 34), (473, 497), False, .95),
        ((43, 28), (490, 497), False, .93),
        ((61, 32), (439, 525), True, .92),
    ]
    for size, foot, west, light in plants:
        attach(grass, stems, size, foot, west, light)
    grass.save(OUTPUT, optimize=True)


if __name__ == "__main__":
    build()

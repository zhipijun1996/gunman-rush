"""Fit the factory facade and its receiving-hall continuation to d220."""
from pathlib import Path

from PIL import Image


SOURCE = Path(__file__).with_name("source.png")
OUTPUT = SOURCE.parents[4] / "production/assets/scenery/p09_receiving_v2"
ROOM_BOUNDARY = 331


def main():
    source = Image.open(SOURCE).convert("RGBA")
    bounds = source.getchannel("A").point(lambda alpha: 255 if alpha >= 128 else 0).getbbox()
    facade = source.crop(bounds).resize((635, 620), Image.Resampling.NEAREST)
    exterior = facade.crop((0, 0, ROOM_BOUNDARY, facade.height))
    interior = facade.crop((ROOM_BOUNDARY, 0, facade.width, facade.height))

    # Past the continuous threshold, let the native room backdrop take over.
    # All structure above the opening remains behind the actual ceiling.
    fade_start = 156
    alpha = interior.getchannel("A")
    for x in range(fade_start, interior.width):
        opacity = (interior.width - 1 - x) / (interior.width - 1 - fade_start)
        band = alpha.crop((x, 0, x + 1, alpha.height)).point(lambda value: round(value * opacity))
        alpha.paste(band, (x, 0))
    interior.putalpha(alpha)

    OUTPUT.mkdir(parents=True, exist_ok=True)
    exterior.save(OUTPUT / "receiving_facade.webp", lossless=True)
    interior.save(OUTPUT / "receiving_bay.webp", lossless=True)


if __name__ == "__main__":
    main()

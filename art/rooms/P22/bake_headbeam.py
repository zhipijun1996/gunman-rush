"""Build the wind court's headbeam from the mill walkway and its pegged timber bent."""
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[3]
BENT = Image.open(ROOT / "production/assets/scenery/plains_trail/mill_timber_bent.png").convert("RGBA")
TREAD = Image.open(ROOT / "assets/plains_v07/native/mill_walkway.png").convert("RGBA")
frame = Image.new("RGBA", (800, 278))
post = Image.new("RGBA", (39, 278))
post.alpha_composite(BENT.crop((3, 0, 42, 106)), (0, 4))
post.alpha_composite(BENT.crop((3, 94, 42, 184)), (0, 110))
post.alpha_composite(BENT.crop((3, 110, 42, 188)), (0, 200))
for east in (False, True):
    x = 14 if not east else 747
    frame.alpha_composite(ImageOps.mirror(post) if east else post, (x, 0))
    # Keep the diagonal knee below the rail. The top of the existing bent
    # also carries a horizontal lintel, which the full-length walkway replaces.
    brace = BENT.crop((35, 40, 83, 85))
    frame.alpha_composite(ImageOps.mirror(brace) if east else brace, (46 if not east else 706, 18))
rail = Image.new("RGBA", (756, 16))
for x in range(0, rail.width, TREAD.width):
    width = min(TREAD.width, rail.width - x)
    rail.alpha_composite(TREAD.crop((0, 0, width, 16)), (x, 0))
frame.alpha_composite(rail, (22, 8))
frame.save(ROOT / "production/assets/scenery/p22/court_headbeam.png", optimize=True)

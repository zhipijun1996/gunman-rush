"""Splice the approved mill bent at its timber joints, at original pixel density."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
SCENERY = ROOT / 'production/assets/scenery'
SOURCE = SCENERY / 'plains_trail'
bent = Image.open(SOURCE / 'mill_timber_bent.png').convert('RGBA')
mill = Image.open(SOURCE / 'mill_drive_frame.png').convert('RGBA')
frame = Image.new('RGBA', (400, 458))


def splice(image, strip, at, run, vertical):
    length = strip.height if vertical else strip.width
    for offset in range(0, run, length):
        remaining = min(length, run - offset)
        if vertical:
            piece = strip.crop((0, 0, strip.width, remaining))
            position = at[0], at[1] + offset
        else:
            piece = strip.crop((0, 0, remaining, strip.height))
            position = at[0] + offset, at[1]
        image.alpha_composite(piece, position)


# Plate bears against the plank road. The two knee braces use the original
# mortises and bolted straps. Feet follow the two different foundation levels.
left, right = 22, 342
splice(frame, bent.crop((73, 26, 121, 46)), (left, 9), right-left, False)
for x, foot, east in [(left, 457, False), (right, 415, True)]:
    original = bent.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if east else bent
    splice(frame, original.crop((0, 94, 48, 182)), (x-23, 65), foot-65, True)
    frame.alpha_composite(original.crop((0, 178, 48, 217)), (x-23, foot-39))
    head = original.crop((0, 6, 84, 95))
    if east:
        head = head.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        frame.alpha_composite(head, (x-60, -11))
    else:
        frame.alpha_composite(head, (x-23, -11))

# Three short bearing hangers under the plate; all their fasteners are native
# bearing caps from the regional mill's drive frame.
for x, end in [(96, 40), (179, 63), (262, 67)]:
    splice(frame, mill.crop((13, 76, 23, 112)), (x-5, 18), end-18, True)
    frame.alpha_composite(mill.crop((7, 72, 21, 81)), (x-7, 18))
    frame.alpha_composite(mill.crop((7, 72, 21, 81)), (x-7, end-7))
out = SCENERY / 'p06'
out.mkdir(exist_ok=True)
frame.save(out / 'grain_gantry.png', optimize=True)

# The tray face repeats along X. The wear on the top board and the joint
# underneath come from the mill's existing cross beam.
hardware = ROOT / 'production/assets/underworld_plains/mechanisms'
tray = bent.crop((77, 27, 109, 42))
tray.save(hardware / 'weigh_tray_board.png', optimize=True)
# Twisted two-strand hemp. A continuous tile for both taut leads and bridles.
cord = Image.new('RGBA', (3, 6))
pixels = ImageDraw.Draw(cord)
pixels.rectangle((0, 0, 2, 5), fill='#433427')
pixels.rectangle((1, 0, 1, 5), fill='#a78054')
for x, y in [(0, 2), (0, 3), (1, 1), (2, 0), (2, 5)]:
    pixels.point((x, y), fill='#d4ad76' if x != 0 else '#977347')
cord.save(hardware / 'rigging_hemp.png', optimize=True)

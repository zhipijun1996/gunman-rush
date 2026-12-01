"""Bake native-scale hinge poses from the approved six-pose chest painting."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageOps

ROOT = Path(__file__).resolve().parents[3]
SOURCE = ROOT / "assets/objects/chests/chest-tiers-v1.source.png"
OUTPUT = ROOT / "production/assets/objects/chests/coin_chest_motion.png"
CELL = (80, 80)
# Left, right, body width in the world, closed lid seam (three perspective corners),
# translation to the open body's rim, rear hinge row and foot in the open crop, projected raised lid height.
RECIPES = [
    (0,535,50, [(45,275),(119,311),(478,295)], (7,-54), 216, (268,418), 1.0),
    (535,1028,59, [(14,277),(108,307),(445,292)], (1,-48), 215, (235,421), .83),
    (1028,1536,68, [(24,309),(125,340),(452,325)], (4,-75), 226, (242,430), 1.0),
]
# (closed exterior lift, exterior horizontal offset, interior elevation)
# The second beat trips the catch. The hinge sweeps back, overshoots and settles.
POSES = [(0,0,0),(-8,0,0),(-30,3,.30),(-63,7,.64),(None,0,1.06),(None,0,.95),(None,0,1.0)]


def native_row(source, left, right, target_width, seam, shift, hinge, foot, lid_projection):
    shut = source.crop((left,0,right,498))
    opened = source.crop((left,498,right,1024))
    # Original alpha includes faint isolated atlas gutter pixels. Retain edge
    # antialiasing around the hull but omit the surrounding transparent noise.
    bounds = opened.getchannel("A").point(lambda x: 255 if x>80 else 0).getbbox()
    bounds = (bounds[0]-2,bounds[1]-2,bounds[2]+2,bounds[3]+2)
    opened = ImageOps.expand(opened.crop(bounds),border=(bounds[0],bounds[1],opened.width-bounds[2],opened.height-bounds[3]))
    cap_mask=Image.new("L",shut.size)
    points=[(0,85),(shut.width,85),(shut.width,seam[-1][1])]+list(reversed(seam))+[(0,seam[0][1])]
    ImageDraw.Draw(cap_mask).polygon(points,fill=255)
    cap=Image.new("RGBA",shut.size)
    cap.paste(shut,(0,0),cap_mask)
    cap=cap.crop((0,110,shut.width,350))
    # The body, lock, corner reinforcements and feet never move. The lid uses
    # the painted underside from the open pose as soon as the hinge is exposed.
    body=opened.copy()
    body.paste((0,0,0,0),(0,0,body.width,hinge))
    inside=opened.crop((0,0,opened.width,hinge+1))
    scale=target_width/(bounds[2]-bounds[0])
    for lift,side,elevation in POSES:
        frame=body.copy()
        if elevation:
            # The arched medium lid rotates farther back and still clears the
            # overhead planks at both mill installations during its overshoot.
            height=max(1,round(inside.height*elevation*lid_projection))
            under=inside.resize((inside.width,height),Image.Resampling.LANCZOS)
            frame.alpha_composite(under,(0,hinge-height+1))
        if lift is not None:
            # When the lid rolls back, only its outer brass lip remains in view.
            squeeze = {0:1,-8:.98,-30:.70,-63:.22}[lift]
            outer=cap.resize((cap.width,round(cap.height*squeeze)),Image.Resampling.LANCZOS)
            rolled=round((cap.height-58)*(1-squeeze))
            frame.alpha_composite(outer,(shift[0]+side,110+shift[1]+lift+rolled))
        # Mute high-chroma jewellery but preserve brass edge highlights in shade.
        tinted=ImageEnhance.Color(frame).enhance(.78)
        tinted=ImageEnhance.Brightness(tinted).enhance(.94)
        sprite=tinted.resize((round(tinted.width*scale),round(tinted.height*scale)),Image.Resampling.LANCZOS)
        cell=Image.new("RGBA",CELL)
        cell.alpha_composite(sprite,(round(CELL[0]/2-foot[0]*scale),round(CELL[1]-4-foot[1]*scale)))
        yield cell


def bake():
    sheet=Image.open(SOURCE).convert("RGBA")
    atlas=Image.new("RGBA",(CELL[0]*len(POSES),CELL[1]*len(RECIPES)))
    for tier,recipe in enumerate(RECIPES):
        for pose,sprite in enumerate(native_row(sheet,*recipe)):
            atlas.alpha_composite(sprite,(CELL[0]*pose,CELL[1]*tier))
    atlas.save(OUTPUT,optimize=True)


if __name__=="__main__":
    bake()

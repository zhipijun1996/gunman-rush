"""Build the old road from original plains timber, masonry, field and fabric artwork."""
from math import atan2, degrees, hypot
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
NATIVE = ROOT / "assets/plains_v07/native"
OUT = ROOT / "production/assets/scenery/p04"
OUT.mkdir(parents=True, exist_ok=True)


def source(name):
    image = Image.open(NATIVE / (name + ".png")).convert("RGBA")
    return image.crop(image.getbbox())


def shade(image, value):
    result = ImageEnhance.Brightness(image).enhance(value)
    result.putalpha(image.getchannel("A"))
    return result


def resize(image, size):
    return image.resize(size, Image.Resampling.LANCZOS)


def save(image, name):
    image.save(OUT / (name + ".png"), optimize=True)


bent = source("mill_timber_bent")
wood = bent.crop((66, 49, 327, 88))
collar = bent.crop((25, 248, 74, 280))
foot = bent.crop((0, 396, 97, 448))


def beam(canvas, start, end, width, brightness=1):
    dx, dy = end[0] - start[0], end[1] - start[1]
    strip = resize(wood, (round(hypot(dx, dy)), width))
    strip = shade(strip, brightness).rotate(-degrees(atan2(dy, dx)), Image.Resampling.BICUBIC, expand=True)
    at = (round((start[0]+end[0]-strip.width)/2), round((start[1]+end[1]-strip.height)/2))
    canvas.alpha_composite(strip, at)


def leg(canvas, x, top, ground, width):
    beam(canvas, (x, top), (x, ground-4), width, .88)
    for fraction in (.10, .76):
        band = resize(collar, (width+2, 7))
        canvas.alpha_composite(band, (x-band.width//2, round(top+(ground-top)*fraction)))
    stone = resize(foot, (width+15, 11))
    canvas.alpha_composite(stone, (x-stone.width//2, ground-stone.height))


def bridge():
    # Local (0,0) is world (416,430). The left footing disappears into the bank.
    # The middle bent lands on the x688..744 stair; the last two land on the patrol road.
    frame = Image.new("RGBA", (640, 232))
    for left, right, depth in [(45,292,75), (292,424,45), (424,605,47)]:
        width = right-left
        beam(frame, (left,depth), (left+round(width*.33),7), 11, .68)
        beam(frame, (right,depth), (right-round(width*.33),7), 11, .69)
        beam(frame, (left,depth), (right,depth), 6, .59)
    for x, y, width in [(45,230,18),(292,231,16),(424,95,14),(605,95,16)]:
        leg(frame,x,5,y,width)
    for left,right in [(0,160),(160,320),(320,465),(465,639)]:
        beam(frame,(left,8),(right,8),11,.9)
    for x in (43,158,292,374,424,464,578,605):
        frame.alpha_composite(resize(collar, (7,12)),(x,1))
    save(frame,"bridge_bents")

    # Both uprights land on real earth at y525. The native timber surface owns the deck.
    support = Image.new("RGBA", (176,84))
    for x in (20,155):
        leg(support,x,3,84,10)
    beam(support,(21,35),(60,3),7,.76)
    beam(support,(155,35),(117,3),7,.76)
    beam(support,(0,4),(175,4),7,.88)
    save(support, "guardrail_bents")

    chime = source("hanging_chime").crop((24,6,47,55))
    save(resize(chime, (17,36)), "bridge_chime")


def paving():
    # The stone feet supply the same rough, warm-grey quarry face as the bridge footings.
    pavers = Image.new("RGBA", (224,11))
    draw = ImageDraw.Draw(pavers)
    x = 0
    for i, width in enumerate((24,31,28,27,34,22,32,26)):
        top = (4,3,4,3,2,3,3,4)[i]
        tile = resize(foot.crop((8,13,87,45)), (width,10))
        mask = Image.new("L",tile.size)
        ImageDraw.Draw(mask).polygon([(0,3),(3,1),(width-5,0),(width-1,2),(width-2,8),(1,9)], fill=255)
        tile.putalpha(mask)
        pavers.alpha_composite(tile, (x,top-1))
        x += width
    # Two occasionally broken, overlapping scrape edges interrupt the paver joins.
    for left, right, y in [(14,43,5),(41,74,4),(86,114,4),(126,161,3),(45,89,6),(102,151,5),(170,189,4)]:
        draw.line((left,y,right,y),fill=(102,94,71,255))
        draw.line((left+3,y+1,right-3,y+1),fill=(50,48,43,255))
    save(pavers, "worn_paving")


def awning():
    cloth = Image.open(HERE/"awning_master.webp").convert("RGBA")
    cloth = cloth.crop(cloth.getchannel("A").point(lambda v: 255 if v>120 else 0).getbbox())
    cloth = resize(cloth,(208,round(cloth.height*208/cloth.width)))
    cloth.putalpha(cloth.getchannel("A").point(lambda v:0 if v<48 else v))
    canvas=Image.new("RGBA",(208,88))
    canvas.alpha_composite(cloth,(0,0))
    save(canvas,"road_awning")


def abutment():
    # Retain the broken crest and joints from the withdrawn bridge masonry.
    # This back face spans only the descending stair; sunlight stays between the upper bents.
    wall = Image.open(NATIVE/"longbridge_rearwall.png").convert("RGBA").crop((566,211,954,478))
    rgb = np.asarray(wall.convert("RGB"), dtype=float)
    depth = np.linspace(0,1,wall.height)[:,None,None]
    rgb = .88*rgb + np.array([28,31,32])[None,None,:] * (1-depth*.49)
    slab = Image.fromarray(np.uint8(np.clip(rgb,0,255))).convert("RGBA")
    slab.putalpha(wall.getchannel("A"))
    save(slab, "stair_revetment")


def cutaway():
    # Near retaining face. Fit the real chipped masonry coping to both banks;
    # the shift dies off down the first rows, keeping the deeper bed joints level.
    masonry = np.asarray(Image.open(NATIVE/"longbridge_rearwall.png").convert("RGBA"))
    width, height = 400, 352
    yy, xx = np.mgrid[0:height,0:width]
    sx = np.rint(567+xx*(952-567)/(width-1)).astype(int)
    exposed = masonry[207:380,sx[0],3]>128
    crest = 207+np.argmax(exposed,axis=0)
    # The eastern return of the wall sinks into the yard by the hanging canvas.
    cap = (crest-225)*.48 + 16 + np.clip((xx[0]-305)/94,0,1)**1.4*36
    cap += 2.0*np.sin(xx[0]/37.)
    surface = (yy-cap[None,:])
    offset = crest[None,:]+surface
    level_courses = np.clip(surface/112., 0, 1)
    sy = np.rint(offset*(1-level_courses) + (yy+220)*level_courses).astype(int)
    rgba = masonry[np.clip(sy,0,masonry.shape[0]-1),sx].copy()
    edge = np.clip(surface+1,0,1)
    ends = np.clip(np.minimum(xx/22.,(width-1-xx)/25.),0,1)
    rgba[:,:,3] = np.uint8(rgba[:,:,3]*edge*ends)
    # Slight light catches the leading course, then the old stones take the bank's blue shadow.
    shade_depth = np.clip(surface/230,0,1)[:,:,None]
    rgb = rgba[:,:,:3].astype(float)*np.array([.98,.98,1.02]) + np.array([9,9,8])
    rgb = rgb*(1-.33*shade_depth) + np.array([7,13,22])*shade_depth
    rgba[:,:,:3] = np.uint8(np.clip(rgb,0,255))
    save(Image.fromarray(rgba), "cutaway_abutment")


def middle_distance():
    # The thin watercourse and pollarded banks sit behind this road at a distinct depth.
    # Leave both room seams in the shared outdoor sky by fading the margins.
    land = Image.open(NATIVE/"canal_lowlands.png").convert("RGBA").crop((0,270,1152,768))
    skirt = land.crop((0,land.height-64,land.width,land.height))
    plane = Image.new("RGBA",(land.width,land.height+160))
    plane.alpha_composite(land)
    plane.paste(resize(skirt,(land.width,160)),(0,land.height))
    air = Image.blend(ImageEnhance.Color(plane.convert("RGB")).enhance(.7), Image.new("RGB",plane.size,"#aaa98e"),.39)
    fade = np.arange(plane.width)
    fade = np.clip(np.minimum((fade-10)/178,(plane.width-10-fade)/178),0,1)
    alpha = Image.fromarray((np.asarray(plane.getchannel("A"))*fade[None,:]*.92).astype("uint8"))
    air.putalpha(alpha)
    air.save(OUT/"road_watermeadow.webp",lossless=True,method=6)


if __name__ == "__main__":
    bridge()
    paving()
    abutment()
    cutaway()
    awning()
    middle_distance()

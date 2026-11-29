"""Fit P04's survey frame, bank and recessed earth face to the production collision."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
NATIVE = ROOT / "assets/plains_v07/native"
OUT = ROOT / "production/assets/scenery/p04"
OUT.mkdir(parents=True, exist_ok=True)
ROOM = json.loads((ROOT/"production/rooms/world/P04.json").read_text())


def resize(image, size):
    return image.resize(size, Image.Resampling.LANCZOS)


def save(image, name):
    image.save(OUT/(name+".png"), optimize=True)


def rect(name):
    return ROOM["entities"][name]["properties"]["rect"]


def survey():
    # Bind three actual shelves to their timber seats in the source painting. Each
    # pair describes the two ends of the same horizontal plank in the two spaces.
    top, relay, low = (rect(k) for k in ("relic_overlook","turnback_bent","rail_runup"))
    source = Image.open(HERE/"survey_frame_master.webp").convert("RGBA")
    # The top and western stations use a common vertical scale. Preserve the
    # straight load-bearing uprights even when the low run-up deck changes height.
    width,height = 630,560
    xx=np.arange(width)+980
    world=[relay[0]-17,relay[0],relay[0]+relay[2],top[0],top[0]+top[2],top[0]+top[2]+17]
    srcx=np.interp(xx,world,[0,57,523,667,1170,1227])
    sy_scale=(525-top[1])/(1268-100)
    painting=np.asarray(source).copy()
    # Remove the old low seat from the painting, retaining the right column.
    # The replacement plank and its supporting knee land on the real gameplay shelf.
    original=np.asarray(source)
    new_seat_y=round(100+(low[1]-top[1])/sy_scale)
    painting[935:new_seat_y,613:1067,3]=0
    painting[940:1028,1167:,3]=0
    painting[960:1020,1067:1167]=painting[1020:1080,1067:1167]
    # Restore the upward diagonal from an untouched section of that very beam:
    # the old seat previously crossed in front of it. The downward knee is kept
    # only below its new joint so that both ends meet loaded timbers.
    for sy in range(935,1032):
        center=round(774-(sy-850)*1.13)
        left=max(613,center-24)
        right=center+24
        if right>left:
            painting[sy,left:right]=original[sy-95,left+107:right+107]
    image=Image.new("RGBA",(width,height))
    for row in range(height):
        y=row+525-height
        sy=int(100+(y-top[1])/sy_scale)
        if sy<0 or sy>=1268: continue
        last=min(1269,int(100+(y+1-top[1])/sy_scale))
        band=Image.fromarray(painting[sy:max(sy+1,last)])
        band=resize(band,(band.width,1))
        arr=np.asarray(band)[0,np.minimum(1226,srcx.astype(int))].copy()
        arr[(xx<world[0])|(xx>world[-1]),3]=0
        image.alpha_composite(Image.fromarray(arr[None,:,:]),(0,row))
    seat=source.crop((672,966,1218,1023))
    seat=resize(seat,(low[2],16))
    timber=Image.open(NATIVE/"mill_timber_bent.png").convert("RGBA").crop((83,52,299,76))
    knee=resize(timber,(59,6)).rotate(52,Image.Resampling.BICUBIC,expand=True)
    image.alpha_composite(knee,(low[0]+111-980,low[1]+10+height-525))
    image.alpha_composite(seat,(low[0]-980,low[1]+height-525))
    # Tint weathered oak towards the established plains palette so the bright gear
    # remains readable against the upper brace.
    colour=ImageEnhance.Color(image.convert("RGB")).enhance(.79)
    colour=ImageEnhance.Brightness(colour).enhance(.91).convert("RGBA")
    colour.putalpha(image.getchannel("A").point(lambda v:0 if v<37 else v))
    save(colour,"survey_derrick")


def earth():
    # The east-facing route runs under the physical grass shoulder. This permanent
    # inner face starts behind the west lip and continues below the paired door.
    material=Image.open(HERE/"earth_section_master.webp").convert("RGB")
    material=resize(material,(564,376)).crop((0,0,292,365))
    yy,xx=np.mgrid[0:365,0:292]
    # A few metres of side light at the mouth, dimmer blue reflection at the low sill.
    native=Image.open(ROOT/"production/terrain47/textures/windchime_plains.png").convert("RGB")
    masks=json.loads((ROOT/"production/terrain47/manifest.json").read_text())["maskToAtlas"]
    tx,ty=masks["255"]
    core=np.asarray(native.crop((32*tx,32*ty,32*(tx+1),32*(ty+1))),dtype=float)
    shadow=core[(yy+435)%32,(xx+403)%32]
    sample=np.asarray(material,dtype=float)
    reach=np.maximum(xx-20,0)+np.maximum(yy-67,0)*.9
    daylight=.70*np.exp(-reach/53)
    cold_glint=.09*np.exp(-((xx-143)/29)**2-((yy-276)/30)**2)
    intensity=(daylight+cold_glint)[:,:,None]
    rgb=shadow + (sample-shadow)*intensity + np.clip((sample-46)*.035,-1.1,2.5)
    face=Image.fromarray(np.uint8(np.clip(rgb,0,255))).convert("RGBA")
    # Fading the ragged edge into daylight avoids a vertical rectangular wallpaper seam.
    margin=15+8*np.sin(yy/19)+12*np.exp(-((yy-74)/30)**2)
    alpha=np.clip((xx-margin)/18,0,1)*255
    face.putalpha(Image.fromarray(alpha.astype("uint8")))
    save(face,"buried_track")


def lip():
    mater=Image.open(HERE/"earth_section_master.webp").convert("RGBA")
    root=resize(mater.crop((0,3,277,194)),(63,40))
    mask=Image.new("L",root.size)
    outline=[(0,10),(8,9),(16,1),(33,2),(46,0),(61,3),(60,9),(54,13),
             (47,16),(45,24),(44,15),(39,14),(35,23),(34,29),(32,24),
             (35,14),(28,16),(21,14),(17,22),(15,38),(14,30),(15,21),
             (9,15),(4,20),(5,14),(0,15)]
    ImageDraw.Draw(mask).polygon(outline,fill=255)
    root.putalpha(mask)
    save(root,"root_fringe")

    # The remnant is tied to the real overhang. Keep one bell and a few loose
    # fibres at actor scale, leaving the lower edge of the side entrance clear.
    chime=Image.open(NATIVE/"hanging_chime.png").convert("RGBA")
    chime=chime.crop(chime.getbbox()).crop((27,6,46,54))
    strap=Image.new("RGBA",(16,30))
    draw=ImageDraw.Draw(strap)
    draw.line((6,0,7,8),fill="#66503f",width=2)
    draw.polygon([(6,5),(4,10),(0,14),(5,13),(9,8)],fill="#747257")
    strap.alpha_composite(resize(chime,(10,21)),(5,7))
    save(strap,"root_chime")


def path_lips():
    # Worn strips of exposed clay live exactly at the inward lip, inclined tread
    # and return ledge. The grassy road on the exterior remains a 47-tile crown.
    image=Image.new("RGBA",(204,273))
    material=Image.open(HERE/"earth_section_master.webp").convert("RGB")
    for left,right,world_y,end_y,light in [(378,452,525,525,1.),(455,484,497,497,.84),
                                           (485,494,594,594,.63),(494,529,594,623,.58),
                                           (529,564,735,735,.44)]:
        stripe=resize(material.crop((156,184,582,236)),(right-left,8))
        strip=np.asarray(stripe,dtype=float)
        for i in range(right-left):
            y=round(world_y+(end_y-world_y)*i/(right-left))-3
            for dy in range(7):
                value=strip[dy,i]*light+np.array([10,13,20])
                alpha=190 if dy<3 else max(0,200-49*(dy-3))
                if (i<2 or i>right-left-3) and dy<2:alpha//=2
                image.putpixel((left+i-367,y+dy-480),tuple(np.uint8(np.clip(value,0,174)))+(alpha,))
    # Twin interrupted grooves on the broad exterior stone end at the turn in.
    draw=ImageDraw.Draw(image)
    for a,b,y in [(14,33,43),(36,58,43),(62,77,43),(21,49,45),(57,70,45)]:
        draw.line((a,y,b,y),fill=(79,72,61,245))
    save(image,"path_lips")


def crossing():
    # Retain one weathered, cantilever-braced span. Both end posts disappear
    # back into the bank; one central bent lands on the open, shallow creek bed.
    source=Image.open(NATIVE/"mill_timber_bent.png").convert("RGBA")
    source=source.crop(source.getbbox())
    source=resize(source,(119,133))
    span=Image.new("RGBA",(236,114))
    sill=source.crop((18,14,100,26))
    for x in (0,79,158):span.alpha_composite(sill,(x,-1))
    # Old timber bent with its two real stone feet. Remove the finials above the deck.
    span.alpha_composite(resize(source.crop((0,16,119,133)),(103,114)),(81,0))
    span.alpha_composite(resize(source.crop((18,23,55,54)),(46,28)),(0,4))
    span.alpha_composite(resize(source.crop((69,23,99,55)),(40,28)),(196,4))
    save(span,"creek_span")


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
    survey()
    earth()
    lip()
    path_lips()
    crossing()
    middle_distance()

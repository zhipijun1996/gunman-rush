"""Bake the independent physical set pieces of the windmill crossroads."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageOps

ROOT = Path(__file__).resolve().parents[3]
ASSETS = ROOT / "production/assets"
OUT = ASSETS / "scenery/p06"
NATIVE = ROOT / "assets/plains_v07/native"
TRAIL = ASSETS / "scenery/plains_trail"
FOREST = ASSETS / "scenery/forest"
ROOM = json.loads((ROOT / "production/rooms/world/P06.json").read_text())
LANCZOS = Image.Resampling.LANCZOS


def load(path):
    return Image.open(path).convert("RGBA")


def tone(im, light=1.0, colour=1.0):
    return ImageEnhance.Brightness(ImageEnhance.Color(im).enhance(colour)).enhance(light)


def save(im, name):
    im.save(OUT / name, lossless=True, method=4)


def mill():
    # The vertical cladding only covers the solid weatherboard polygon. The
    # narrow void beside it is the actual playable well for the wage tray.
    pts = ROOM["entities"]["west_weatherboard"]["properties"]["points"]
    shape = Image.new("L", (211, 411))
    pen = ImageDraw.Draw(shape)
    pen.polygon([(x-617,y) for x,y in pts],fill=255)
    boards = Image.new("RGBA",shape.size)
    timber = load(NATIVE / "mill_post_segment.png")
    for x in range(0,boards.width,18):
        strip = ImageOps.mirror(timber) if x % 36 else timber
        for y in range(-14,boards.height,64):
            boards.alpha_composite(tone(strip.resize((18,64)),.93), (x,y))
    boards.putalpha(shape)
    beam = load(NATIVE / "mill_beam_segment.png")
    def stringer(x,y,w,h):
        for dx in range(0,w,64):
            n=min(64,w-dx)
            boards.alpha_composite(beam.crop((0,0,n,24)).resize((n,h)),(x,y))
    def post(x,y,w,h):
        for dy in range(0,h,64):
            n=min(64,h-dy)
            boards.alpha_composite(timber.crop((0,0,32,n)).resize((w,n)),(x,y+dy))
    for x,y,w in [(644,70,20),(664,82,20),(684,93,18),(702,100,36)]:
        stringer(x-617,y,w,6)
    for x,y,h in [(716,112,299),(802,100,307)]:
        post(x-617,y,24,h)
    stringer(26,100,183,21)
    save(boards,"tower_cladding.webp")
    frame=load(TRAIL / "mill_timber_bent.png").resize((153,161),LANCZOS)
    # Western foot rests ten pixels lower, on the adjacent step.
    under=Image.new("RGBA",(153,172))
    under.paste(tone(frame,.82,.83),(0,0))
    lf=frame.crop((0,144,32,161)).resize((32,27))
    under.alpha_composite(tone(lf,.82,.83),(0,144))
    save(under,"open_bent.webp")
    machinery=tone(load(TRAIL/"mill_drive_frame.png"),.79,.83)
    save(machinery.resize((96,126),LANCZOS),"mill_transmission.webp")
    rotor=load(TRAIL/"junction_rotor.png")
    rotor=ImageOps.pad(rotor,(136,136)).resize((228,228),Image.Resampling.NEAREST)
    save(tone(rotor,.87,.86),"sails.webp")

def roots():
    """Bare bark limbs fork and taper into the two working hook rings."""
    verts = ROOM["entities"]["root_canopy"]["properties"]["points"]
    shape = Image.new("L", (640,354))
    ImageDraw.Draw(shape).polygon([tuple(p) for p in verts], fill=255)
    earth = load(ROOT/"art/rooms/P04/earth_section_master.webp")
    soil = np.asarray(ImageOps.fit(earth,shape.size,method=LANCZOS),dtype=float)[:,:,:3]
    forest = load(ASSETS/"world_elements/forest_stage/thorn_forest_v2.png")
    leaves = np.asarray(ImageOps.fit(forest,(640,390),method=LANCZOS),dtype=float)[:354,:,:3]
    y,x=np.mgrid[:354,:640]
    mix=(.72*np.clip((166+33*np.sin(x/83)+17*np.cos(x/41)-y)/82,0,1))[...,None]
    rgb=(soil*[.60,.72,.65]+[12,17,10])*(1-mix)+(leaves*.65+[10,18,6])*mix
    bank=Image.fromarray(np.dstack((rgb,np.asarray(shape))).astype('uint8'))
    bark=np.asarray(load(FOREST/'old_trunk.png'))
    ink=ImageDraw.Draw(bank)
    def bough(points,r0,r1):
        p=np.asarray(points,dtype=float)
        t=np.linspace(0,1,240)
        u=1-t
        curve=np.outer(u**3,p[0])+np.outer(3*u*u*t,p[1])+np.outer(3*u*t*t,p[2])+np.outer(t**3,p[3])
        gradient=np.gradient(curve,axis=0)
        normals=np.column_stack((-gradient[:,1],gradient[:,0]))
        normals/=np.maximum(.01,np.linalg.norm(normals,axis=1))[:,None]
        for strand in np.arange(-1,1,.04):
            coords=curve+((r0*u+r1*t)*strand)[:,None]*normals
            grain=bark[145,int(72+strand*37),:3]
            colour=tuple((grain*.60*(1+.15*strand)+[19,22,13]).clip(0,255).astype(int))
            ink.line([tuple(q) for q in coords],fill=colour,width=2)
    bough([(-24,78),(86,102),(184,200),(238,240)],24,12)
    bough([(236,237),(270,264),(287,292),(295,348)],12.5,2.8)
    bough([(145,163),(201,161),(221,158),(257,168)],9,1)
    bough([(243,245),(299,253),(334,259),(357,287)],9,1)
    bough([(614,-19),(611,121),(531,172),(512,211)],28,13)
    bough([(513,209),(481,244),(466,306),(465,348)],13.5,3.2)
    bough([(568,145),(545,153),(493,154),(460,181)],9,1)
    bough([(504,223),(475,236),(449,246),(420,279)],8.5,1)
    save(bank,"forest_soffit.webp")


def town():
    # One farmhouse and its lower open shed form the distant end of the road.
    village = Image.new("RGBA", (196, 76))
    sheet = load(TRAIL / "station_houses.png")
    house = sheet.crop((0, 0, sheet.width // 2, sheet.height))
    house = house.crop(house.getbbox()).resize((68, 54), LANCZOS)
    shed = load(TRAIL / "waiting_shelter.png").resize((56, 36), LANCZOS)
    village.alpha_composite(shed, (81, 36))
    village.alpha_composite(house, (29, 15))
    colours = np.array(village)
    haze = np.array([168, 162, 136])
    colours[:, :, :3] = colours[:, :, :3] * .41 + haze * .59
    save(Image.fromarray(colours), "town_roofs.webp")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True,parents=True)
    mill()
    roots()
    town()

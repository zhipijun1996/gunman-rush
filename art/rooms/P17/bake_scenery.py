"""Rebuild the bridge's rear arcade and the traveller's small, grounded belongings."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageOps

ROOT = Path(__file__).resolve().parents[3]
SCENERY = ROOT / "production/assets/scenery"
OUT = SCENERY / "p17"
NATIVE = ROOT / "assets/plains_v07/native"


def flood_arch():
    # Low-water fields seen through one open bay of the rear bridge, across
    # the runnel. All shapes in this panorama lie beyond the playing plane.
    stone = Image.open(SCENERY / "plains_trail/stone_cellar.webp").convert("RGB")
    landscape = Image.open(SCENERY / "p02/irrigation_panorama.webp").convert("RGB")
    meadow = Image.open(SCENERY / "p04/road_watermeadow.webp").convert("RGBA")
    width, height = stone.size
    window = landscape.resize((width, height), Image.Resampling.LANCZOS)
    fields = meadow.resize((width,420), Image.Resampling.LANCZOS)
    window.paste(fields, (0,130), fields)
    waterline = 386
    # Short horizontal ripples, using the actual sky, banks and reeds overhead.
    reflection = np.array(ImageOps.flip(window.crop((0, 110, width, waterline))))
    for y, row in enumerate(reflection):
        row[:] = np.roll(row, round(2.4*np.sin(y*.15) + 1.4*np.sin(y*.49)), axis=0)
    water = Image.fromarray(reflection)
    water = Image.blend(water,Image.new("RGB",water.size,"#34494a"),.43)
    window.paste(water, (0,waterline))
    window = Image.blend(ImageEnhance.Color(window).enhance(.78),Image.new("RGB",stone.size,"#656756"),.22)
    yy, xx = np.mgrid[:height,:width]
    opening = ((xx-576)/193)**2 + ((yy-238)/196)**2 < 1
    opening |= (abs(xx-576)<193) & (yy>=238)
    # The masonry of the original end columns stays in front of the open bay.
    opening &= ((abs(xx-576)<179) | (yy<204)) & (yy<559)
    light = np.exp(-((xx-575)/340)**2-((yy-260)/300)**2)
    old = np.array(stone,dtype=float)
    old = old * (.77 + .40*light[:,:,None]) + light[:,:,None]*[14,11,5]
    result = Image.fromarray(old.clip(0,255).astype("uint8"))
    result.paste(window,(0,0),Image.fromarray((opening*255).astype("uint8")))
    # Place the arcade on the far bank at a smaller scale than the actual
    # bridge toe. Its crown stays below the foreground soffit in the player view.
    bay = result.resize((794,447),Image.Resampling.LANCZOS)
    blocked = Image.fromarray(old.clip(0,255).astype("uint8")).resize(bay.size,Image.Resampling.LANCZOS)
    elevation = Image.new("RGB",stone.size)
    cornice = blocked.crop((0,0,794,30))
    for x in (-451,343,1137):
        for y in range(0,211,30):
            elevation.paste(cornice,(x,y))
        elevation.paste(bay if x==343 else blocked,(x,197))
        elevation.paste(cornice,(x,644))
    elevation.save(OUT/"flood_arch.webp",lossless=True)


def intake():
    dirt = Image.open(SCENERY/"p04/buried_track.png").convert("RGBA")
    yy, xx = np.mgrid[:dirt.height,:dirt.width]
    fade = np.minimum.reduce([np.clip((dirt.width-xx)/96,0,1), np.clip(xx/48,0,1),
                              np.clip((dirt.height-yy)/110,0,1)])
    dirt.putalpha(Image.fromarray((np.asarray(dirt.getchannel('A'))*fade).astype('uint8')))
    dirt.save(OUT/"intake_roots.png",optimize=True)


def belongings():
    # Field shelter of two pegged poles and a faded wedge of travel cloth.
    # The larger outline stays empty on the west, where the G02 actually hangs.
    canvas = Image.new("RGBA",(149,99))
    d = ImageDraw.Draw(canvas)
    for xy in [(4,96,34,53),(106,36,144,96)]:
        d.line(xy,fill="#352e2a",width=2)
        d.line(xy,fill="#ae8e66")
    beam = Image.open(NATIVE/"mill_timber_bent.png").convert("RGBA")
    beam = beam.crop(beam.getbbox())
    pole = beam.crop((25,108,66,390)).resize((7,78),Image.Resampling.LANCZOS)
    canvas.alpha_composite(pole,(35,22))
    canvas.alpha_composite(pole.resize((6,67),Image.Resampling.LANCZOS),(106,32))
    d.line([(34,22),(61,25),(86,29),(108,31)],fill="#392c25",width=3)
    # Untie the first canvas from the original plains stall. The cut follows
    # its frayed hem, keeping even the narrow tears between the fabric tabs.
    stall = Image.open(NATIVE/"market_stalls.png").convert("RGBA")
    stall = stall.crop(stall.getbbox())
    mask = Image.new("L",stall.size)
    hem = [(27,5),(37,9),(56,13),(72,14),(92,12),(111,7),(120,3),
           (117,35),(115,48),(109,43),(105,51),(101,46),(98,49),(95,53),
           (86,48),(83,60),(81,54),(79,51),(75,50),(70,47),(65,49),
           (64,43),(57,45),(48,47),(41,45),(41,58),(37,54),(35,49),
           (29,48),(27,45),(21,48),(19,44),(14,45),(16,33),(22,24)]
    ImageDraw.Draw(mask).polygon(hem,fill=255)
    stall.putalpha(mask)
    cloth = stall.crop(mask.getbbox()).resize((88,41),Image.Resampling.LANCZOS)
    canvas_cloth = ImageEnhance.Brightness(cloth).enhance(.79)
    for x in range(cloth.width):
        strip = canvas_cloth.crop((x,0,x+1,cloth.height))
        canvas.alpha_composite(strip,(25+x,21+round(x*8/cloth.width)))
    for ax,ay in [(4,96),(144,96),(36,95),(108,96)]:
        d.polygon([(ax-3,ay+2),(ax-2,ay-1),(ax+2,ay-2),(ax+4,ay+1)],fill="#534d3d")
    canvas.save(OUT/"knotted_cloth.png",optimize=True)

    pot=Image.new("RGBA",(39,29))
    d=ImageDraw.Draw(pot)
    d.ellipse((1,23,38,28),fill=(40,33,33,140))
    outline=[(9,5),(7,2),(8,0),(20,0),(23,1),(22,5),(25,7),(28,12),(27,18),(23,24),(15,26),(7,24),(3,20),(2,14),(4,9)]
    d.polygon(outline,fill="#3d3131")
    d.polygon([(9,6),(20,4),(25,9),(26,15),(22,21),(18,24),(9,23),(5,19),(4,14)],fill="#85553b")
    # Fired clay curves from a broken, pale shoulder into the unglazed foot.
    # Hand-placed chips sit over the quantized curved wheel marks.
    old_pixels = pot.load()
    for y in range(5,25):
        for x in range(3,27):
            if old_pixels[x,y][:3] != (133,85,59):
                continue
            light = 20*np.exp(-((x-9)/7)**2-((y-10)/11)**2) - .9*max(x-13,0) - .8*max(y-15,0)
            grain = ((x*37+y*19+x*y*7)%13-6)*.65 + (2 if y in (9,13,19,21) else 0)
            v=round((light+grain)/3)*3
            old_pixels[x,y]=(int(133+v),int(85+v*.86),int(59+v*.61),255)
    d.line([(6,11),(9,9),(14,8)],fill="#c08e65")
    d.point((9,12),fill="#d4a479")
    d.line([(5,14),(13,16),(21,15),(26,12)],fill="#be936c",width=2)
    d.line([(5,17),(15,19),(25,16)],fill="#4e403d")
    d.line([(17,3),(15,6),(17,9),(14,11),(16,17),(12,21)],fill="#453835")
    d.ellipse((7,0,23,5),fill="#b08b6c")
    d.ellipse((9,1,21,3),fill="#383330")
    d.polygon([(27,25),(30,20),(35,23),(33,26)],fill="#b27851")
    d.line([(28,24),(30,21),(34,23)],fill="#c69970")
    pot.save(OUT/"shattered_jar.png",optimize=True)

    mud=Image.new("RGBA",(66,5))
    d=ImageDraw.Draw(mud)
    for x,y in [(2,1),(14,0),(31,1),(49,1),(63,0)]:
        d.line([(x-1,y+2),(x+2,y+1)],fill="#5c4532",width=2)
        d.point((x+4,y),fill="#947552")
    mud.save(OUT/"heel_marks.png",optimize=True)


if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    flood_arch()
    intake()
    belongings()

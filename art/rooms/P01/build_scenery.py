"""Build the native-pixel pieces used by the Windchime Slope starting room."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageOps

ROOT = Path(__file__).resolve().parents[3]
PLAINS = ROOT / "assets/plains_v07/native"
OUT = ROOT / "production/assets/scenery/p01"


def native(path, width):
    art = Image.open(path).convert("RGBA")
    bounds = art.getchannel("A").point(lambda a: 255 if a >= 32 else 0).getbbox()
    art = art.crop(bounds)
    art = art.resize((width,round(width*art.height/art.width)),Image.Resampling.LANCZOS)
    art.putalpha(art.getchannel("A").point(lambda a: 0 if a < 22 else a))
    return art


def save(image, name):
    image.save(OUT/(name+".png"), optimize=True)


def bank_tile(column, row):
    atlas = Image.open(ROOT/"production/terrain47/textures/windchime_plains.png").convert("RGBA")
    return atlas.crop((column*32,row*32,column*32+32,row*32+32))


def cracked_silt():
    # The actual shoulder uses these 47-neighbour side and interior cells.
    # Shift the exposed side along its height; top and foot tuck into real turf.
    west = bank_tile(4,1)
    core = bank_tile(6,5)
    art = Image.new("RGBA",(32,57))
    offsets = [(0,1),(7,0),(11,2),(17,4),(20,3),(25,8),(30,7),
               (36,2),(41,4),(45,7),(49,5),(53,1),(56,0)]
    for y in range(57):
        a,b=next((a,b) for a,b in zip(offsets,offsets[1:]) if a[0]<=y<=b[0])
        inset=round(a[1]+(b[1]-a[1])*(y-a[0])/(b[0]-a[0]))
        for x in range(inset,32):
            sample=west if x-inset<19 else core
            art.putpixel((x,y),sample.getpixel(((x-inset)%32,(y+9)%32)))
    lines = ImageDraw.Draw(art)
    for seam in [[(10,12),(15,18),(12,25),(19,31),(16,37),(23,45)],
                 [(12,25),(9,24),(7,27)],[(19,31),(26,26),(29,27)]]:
        lines.line([(x+1,y) for x,y in seam],fill=(71,74,77),width=1)
        lines.line(seam,fill=(9,14,22),width=2)
    lines.line([(10,12),(13,16),(14,17)],fill=(105,99,86),width=1)
    lines.line([(19,32),(17,36)],fill=(94,88,77),width=1)
    save(art.resize((48,88),Image.Resampling.NEAREST),"p01_cracked_silt")


def culvert():
    core=bank_tile(6,5)
    face=Image.new("RGBA",(176,86))
    for x in range(0,face.width,32):
        for y in range(0,face.height,32):
            face.paste(core,(x,y))
    # Only fill the bore below the actual crown's underside. A ragged east end
    # lets the light well meet the underground face without a vertical seam.
    underside = [(1744,897),(1777,897),(1810,889),(1829,875),(1860,873),
                 (1891,864),(1927,869),(1948,865)]
    alpha=Image.new("L",face.size)
    for x in range(face.width):
        wx=1771+x
        left,right=next((a,b) for a,b in zip(underside,underside[1:]) if a[0]<=wx<=b[0])
        top=left[1]+(right[1]-left[1])*(wx-left[0])/(right[0]-left[0])
        for y in range(face.height):
            east=176-x-(952-(866+y))*.14
            fade=max(0,min(1,(866+y-top+5)/5,east/13))
            alpha.putpixel((x,y),round(255*fade))
    face.putalpha(alpha)
    save(face, "p01_culvert_face")
    # A slice of the original field cellar, gated by the foreground earth.
    # Feather only its exposed ends where the bore opens back onto farmland.
    cellar = Image.open(ROOT/"production/assets/scenery/plains_trail/stone_cellar.webp")
    cellar = cellar.crop((44,50,1040,547)).resize((273,105),Image.Resampling.LANCZOS).convert("RGBA")
    for x in range(cellar.width):
        for y in range(cellar.height):
            wx=1748+x
            # Begin inside the bank and submerge into the well's daylight.
            roof=879 if wx<1825 else (852 if wx<1948 else 898+(wx-1948)*.37)
            fade=max(0,min(1,(x+1)/18,(cellar.width-x)/36,(849+y-roof)/10))
            r,g,b,_=cellar.getpixel((x,y))
            cellar.putpixel((x,y),(r,g,b,round(255*fade)))
    save(cellar,"p01_culvert_masonry")


def build():
    OUT.mkdir(parents=True,exist_ok=True)
    cracked_silt()
    culvert()
    # Native forest silhouettes frame the west boundary. Their feet and exposed
    # roots share the low ground under the fence on both approaches.
    tree = native(ROOT/"assets/forest_bible_v2/source/midtree_v2.original.png",285)
    tree = ImageEnhance.Color(tree).enhance(.62)
    save(tree,"p01_forest_verge")

    # Behind the near roots, the lower of the two native woodland ridge
    # studies recedes into the valley. Bury the cut edge below the west bank.
    donor = ROOT/"assets/region_production_v3/spaces/woodland_two_depth_ridges_v2/source.png"
    ridge = Image.open(donor).convert("RGBA").crop((0,450,1536,987))
    ridge = ridge.resize((353,123),Image.Resampling.LANCZOS)
    alpha = ridge.getchannel("A").point(lambda a: 0 if a<32 else a)
    ridge = ImageEnhance.Color(ridge).enhance(.44)
    ridge = Image.blend(ridge,Image.new("RGBA",ridge.size,(132,145,134,255)),.43)
    ridge.putalpha(alpha)
    save(ridge,"p01_forest_distance")

    # Both feet of the timber bent meet the real grass. Its cross member sits
    # directly beneath the room's one-way deck; the cloth starts on that deck.
    bent = native(PLAINS/"mill_timber_bent.png",166)
    bent = ImageEnhance.Color(bent).enhance(.80)
    save(bent,"p01_loft_frame")
    save(native(PLAINS/"aqi_ribbon.png",37),"p01_wind_ribbon")
    save(ImageOps.mirror(native(PLAINS/"orchard_fence.png",112)),"p01_verge_fence")


if __name__ == "__main__":
    build()

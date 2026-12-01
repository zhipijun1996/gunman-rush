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


def cracked_silt():
    # Keep the lock's 48 x 88 footprint. Individual clods share the field's
    # limestone grain, with exposed sunlit edges along the open fissure.
    rock = Image.open(ROOT/"production/assets/plains_v8/painted_limestone_material.png")
    grain = rock.crop((290,270,780,990)).resize((48,88),Image.Resampling.LANCZOS)
    clay = ImageOps.colorize(grain.convert("L"),(49,39,37),(202,163,107),mid=(130,94,68))
    crest = [(0,31),(2,19),(5,18),(5,8),(11,5),(14,6),(17,1),(23,0),
             (27,2),(30,1),(34,3),(36,10),(41,14),(41,21),(45,24),
             (45,39),(47,42),(47,87),(0,87)]
    mask = Image.new("L",clay.size)
    ImageDraw.Draw(mask).polygon(crest,fill=255)
    clay = clay.convert("RGBA")
    edges = ImageDraw.Draw(clay)
    edges.line(crest[:16],fill=(200,164,112),width=2)
    # A broken seam forks into the two outer edges. The open cuts expose the
    # moving scenery behind them; a narrow lip belongs to each adjacent clod.
    seams = [
        [(31,1),(29,16),(33,26),(23,37),(25,47),(15,57),(19,70),(13,86)],
        [(0,23),(8,26),(14,34),(23,37)],
        [(25,47),(34,44),(40,47),(47,40)],
        [(0,64),(6,60),(15,57)],
    ]
    for seam in seams:
        edges.line([(x+2,y+1) for x,y in seam],fill=(203,165,115),width=3)
        edges.line(seam,fill=(50,38,32),width=4)
        ImageDraw.Draw(mask).line(seam,fill=0,width=2)
    clay.putalpha(mask)
    save(clay,"p01_cracked_silt")


def build():
    OUT.mkdir(parents=True,exist_ok=True)
    cracked_silt()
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

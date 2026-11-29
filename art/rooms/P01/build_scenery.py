"""Build the native-pixel pieces used by the Windchime Slope starting room."""
from math import atan2, degrees, hypot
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



def field_works():
    # The production mechanism draws its own hub, spokes and two moving treads.
    # Retain the real windmill footing and timber tower beneath its old wheel.
    mill = Image.open(PLAINS/"windmill_frame.png").convert("RGBA")
    mask = Image.new("L",mill.size)
    ImageDraw.Draw(mask).polygon([(132,96),(152,105),(164,142),(177,181),
        (197,190),(204,218),(222,277),(242,306),(263,318),(263,320),
        (0,320),(0,316),(30,296),(52,246),(63,212),(75,192),
        (94,180),(101,151),(117,126)],fill=255)
    source = Image.new("RGBA",mill.size)
    source.paste(mill,mask=mask)
    tower = source.crop((0,96,264,320)).resize((237,236),Image.Resampling.LANCZOS)
    crane = Image.open(PLAINS/"longbridge_crane.png").convert("RGBA")
    parts = Image.new("RGBA",(374,304))
    # A common beam ties the hanging switch to the wheel. The horn on its
    # left is fixed to the same point as the switch's visible iron bracket.
    head = crane.crop((24,35,338,58)).resize((234,15),Image.Resampling.LANCZOS)
    post = crane.crop((202,56,225,249)).resize((15,231),Image.Resampling.LANCZOS)
    base = crane.crop((192,249,234,272)).resize((30,18),Image.Resampling.LANCZOS)
    brace = crane.crop((217,57,297,162)).resize((66,87),Image.Resampling.LANCZOS)
    parts.alpha_composite(post,(131,27))
    parts.alpha_composite(base,(124,255))
    parts.alpha_composite(brace,(142,25))
    parts.alpha_composite(head,(42,13))
    parts.alpha_composite(tower,(150,68))
    save(parts,"p01_irrigation_drive")

    # A single mast supports the cantilever; the lower bay stays open to the field.
    landing = Image.new("RGBA",(184,323))
    wood = Image.open(PLAINS/"mill_post_segment.png").convert("RGBA")

    def strut(start, end, width):
        dx,dy = end[0]-start[0],end[1]-start[1]
        length = round(hypot(dx,dy))
        board = Image.new("RGBA",(width,length))
        texture = wood.resize((width,width*2),Image.Resampling.LANCZOS)
        for y in range(0,length,texture.height):
            board.alpha_composite(texture,(0,y))
        board = board.rotate(degrees(atan2(dx,dy)),resample=Image.Resampling.BICUBIC,expand=True)
        landing.alpha_composite(board,(round((start[0]+end[0]-board.width)/2),
                                      round((start[1]+end[1]-board.height)/2)))
    strut((83,197),(49,309),14)
    strut((82,195),(117,309),14)
    strut((77,130),(22,53),9)
    strut((83,144),(159,52),10)
    strut((81,48),(81,299),19)
    for x in [30,99]:
        landing.alpha_composite(base.resize((37,18),Image.Resampling.LANCZOS),(x,305))
    landing.alpha_composite(base.resize((33,24),Image.Resampling.LANCZOS),(65,295))
    landing.alpha_composite(head.resize((156,12),Image.Resampling.LANCZOS),(14,47))
    for x,h in [(37,29),(77,25),(132,25)]:
        strut((x,49-h),(x,49),6)
    draw = ImageDraw.Draw(landing)
    points = [(37,23),(55,28),(77,26),(102,31),(132,26)]
    draw.line(points,fill="#554a37",width=3)
    draw.line([(x,y-1) for x,y in points],fill="#ab9261",width=1)
    save(landing,"p01_survey_platform")

    # Put the working local-light sprite on a dark-backed field signal. The
    # lamp itself supplies the lit/unlit pixels; every support meets the fence.
    signal = Image.new("RGBA",(116,199))
    socket = Image.open(PLAINS/"mill_post_segment.png").convert("RGBA")
    foot = native(PLAINS/"orchard_post_foot.png",37)
    beam = Image.open(PLAINS/"mill_beam_segment.png").convert("RGBA")
    board = ImageEnhance.Color(socket).enhance(.55)
    board = ImageEnhance.Brightness(board).enhance(.62)
    signal.alpha_composite(socket.resize((14,135),Image.Resampling.LANCZOS),(45,55))
    signal.alpha_composite(board.resize((46,45),Image.Resampling.LANCZOS),(34,16))
    signal.alpha_composite(beam.resize((49,7),Image.Resampling.LANCZOS),(32,13))
    signal.alpha_composite(beam.resize((47,7),Image.Resampling.LANCZOS),(33,60))
    signal.alpha_composite(foot,(33,signal.height-foot.height))
    signal.alpha_composite(ImageOps.mirror(native(PLAINS/"orchard_fence.png",83)),(32,161))
    save(signal,"p01_fence_signal")


def build():
    OUT.mkdir(parents=True,exist_ok=True)
    field_works()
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
    # Hang the actual plains chime from the underside of the cross member.
    # The standing post belongs to its source study; this landing has its own.
    chime = Image.open(PLAINS/"hanging_chime.png").convert("RGBA").crop((30,8,49,56))
    bent.alpha_composite(chime,(33,30))
    save(bent,"p01_loft_frame")
    save(native(PLAINS/"aqi_ribbon.png",37),"p01_wind_ribbon")
    save(ImageOps.mirror(native(PLAINS/"orchard_fence.png",112)),"p01_verge_fence")


if __name__ == "__main__":
    build()

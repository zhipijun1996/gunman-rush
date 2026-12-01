"""Build the lookout belfry, windward roofs and old mill rig from native timber and masonry."""
from pathlib import Path
from math import atan2, degrees, hypot
from random import Random
from PIL import Image, ImageDraw, ImageEnhance
ROOT = Path(__file__).resolve().parents[3] / "production/assets/scenery"
REF = ROOT / "plains_trail"
FRAME = Image.open(REF / "mill_timber_bent.png").convert("RGBA")
BAY = Image.open(REF / "mill_window_bay.png").convert("RGBA")
WOOD = FRAME.crop((43, 25, 142, 38))
WALL = BAY.crop((20, 142, 108, 187))
def empty(size): return Image.new("RGBA", size)
def beam(canvas, start, end, width):
    dx,dy=end[0]-start[0],end[1]-start[1]; length=round(hypot(dx,dy))
    strip=empty((length,width))
    sample=WOOD.resize((99,width),Image.Resampling.NEAREST)
    for x in range(0,length,sample.width):strip.paste(sample,(x,0))
    shape=strip.rotate(-degrees(atan2(dy,dx)),Image.Resampling.NEAREST,expand=True)
    center=((start[0]+end[0])*.5,(start[1]+end[1])*.5)
    canvas.alpha_composite(shape,(round(center[0]-shape.width*.5),round(center[1]-shape.height*.5)))
def rope(canvas, p, q, width=3):
    d=ImageDraw.Draw(canvas);d.line([p,q],fill="#38312e",width=width)
    d.line([(p[0]+1,p[1]),(q[0]+1,q[1])],fill="#a68b62",width=1)
def wall(canvas,box):
    x0,y0,x1,y1=box
    pattern=empty((x1-x0,y1-y0))
    for y in range(0,pattern.height,45):
        for x in range(-44 if y%90 else 0,pattern.width,88):pattern.paste(WALL,(x,y))
    canvas.alpha_composite(pattern,(x0,y0))
def out(room,name,canvas):
    directory=ROOT/room.lower();directory.mkdir(exist_ok=True)
    canvas.save(directory/(name+".webp"),lossless=True,method=4)
def belfry():
    # The two hangers meet the actual free sill at y540. The truss returns
    # to the crown at x1160 before the vertical stone face, leaving air to jump in.
    c=empty((610,466)); ox,oy=670,360
    def pt(x,y):return x-ox,y-oy
    for a,b,w in [((1133,823),(1154,392),17),((1247,823),(1178,390),21),
                  ((1135,432),(1264,804),13),((1152,394),(1180,394),15),
                  ((699,452),(1192,452),13),((1057,452),(1156,392),11)]:
        beam(c,pt(*a),pt(*b),w)
    rope(c,pt(701,446),pt(1155,381),4);rope(c,pt(1155,381),pt(1240,817),4)
    for x in [697,805]:rope(c,pt(x,448),pt(x,540))
    out("P12","suspension_crown",c)
    c=empty((168,750))
    wall(c,(3,0,167,746))
    for y,x in [(41,21),(362,20)]:
        c.alpha_composite(BAY,(x,y))
    for x in [4,151]:
        beam(c,(x+4,8),(x+4,746),8)
    for y in [6,327,690]:beam(c,(4,y),(161,y),11)
    out("P12","tower_drum",c)
    c=empty((145,599))
    # A single roadside gantry, with its counterweight in the small back bay.
    for x in [10,114]:beam(c,(x,33),(x+3,590),10)
    beam(c,(3,27),(133,27),15);beam(c,(15,124),(107,35),9)
    for p,q in [((18,584),(106,434)),((106,434),(20,350))]:beam(c,p,q,7)
    rope(c,(119,29),(119,538),3);rope(c,(128,29),(128,465),2)
    c.alpha_composite(FRAME.crop((3,194,37,217)),(0,575))
    out("P12","dock_frame",c)
def windroad():
    c=empty((455,131))
    for p,q,w in [((13,24),(12,129),7),((438,13),(440,129),7),((6,27),(23,27),6),((431,15),(449,15),6)]:beam(c,p,q,w)
    d=ImageDraw.Draw(c);points=[(13,25),(76,48),(149,64),(230,68),(313,58),(388,35),(438,14)]
    for p,q in zip(points,points[1:]):rope(c,p,q)
    for x,y,col in [(75,48,'#9b7458'),(129,59,'#819496'),(179,66,'#aaa284'),(313,58,'#8e725f'),(362,43,'#9f9d86')]:
        d.polygon([(x,y),(x+11,y+2),(x+30,y+16),(x+24,y+26),(x+9,y+14)],fill=col)
        d.line([(x+6,y+3),(x+21,y+19)],fill='#655e58',width=2)
    out("P11","wind_laundry",c)
    c=empty((284,115))
    for x in [8,263]:beam(c,(x,7),(x,111),13)
    beam(c,(2,6),(280,6),14);beam(c,(10,57),(64,9),10);beam(c,(258,60),(207,8),10)
    out("P11","lee_eaves",c)
def roof_blocks():
    """Contiguous street elevations below the fixed horizontal roof crests."""
    inn=Image.open(ROOT/"p08/west_station.webp").convert("RGBA")
    works=Image.open(ROOT/"p08/east_workshop.webp").convert("RGBA")
    hall=Image.open(ROOT/"p08/mira_arcade.webp").convert("RGBA")
    roof=hall.crop((328,117,744,186))
    eave=hall.crop((282,199,696,222))
    render=inn.crop((170,117,246,159))
    window=inn.crop((251,113,310,195))
    shutter=works.crop((279,96,342,172))
    sill=hall.crop((281,405,703,432))
    arcade=hall.crop((180,436,895,596))
    def band(c,tile,x,y,w,h):
        patch=empty((w,h))
        for j in range(0,h,tile.height):
            for i in range(0,w,tile.width):
                patch.alpha_composite(tile,(i,j))
        c.alpha_composite(patch,(x,y))
    segments=[(0,635,518),(635,756,544),(756,941,620),(941,1145,603),(1145,1478,652),
              (1478,1530,801),(1530,1709,845),(1709,1886,645),(1886,2150,668),
              (2150,2372,713),(2372,3400,768)]
    for name,group in [('mill_ward',segments[:5]),('leeward_court',segments[5:8]),('town_ward',segments[8:])]:
        x0=group[0][0]; y0=min(y for a,b,y in group)
        bottom=1175
        c=empty((group[-1][1]-x0,bottom-y0))
        for a,b,foot in group:
            x=a-x0; y=foot-y0+7; width=b-a
            # Each valley of the roof is a real change of elevation in the room.
            # The deep street is farther into shadow than the inhabited casements.
            wall(c,(x,y,x+width,c.height))
            depth=35 if width<200 else min(68,max(42,width//6))
            band(c,roof,x,y,width,depth)
            band(c,eave,x,y+depth,width,16)
            top=y+depth+16; upper_h=113 if width>150 else 83
            band(c,render,x,top,width,upper_h)
            for index,axis in enumerate(range(34,width-30,109)):
                tile=window if (axis+a)//100%3 else shutter
                c.alpha_composite(tile,(x+axis,top+9))
            for axis in range(5,width,113):
                beam(c,(x+axis,top),(x+axis,top+upper_h),8)
            band(c,sill,x,top+upper_h,width,18)
            lower=top+upper_h+18
            if lower<c.height:
                src=arcade.crop(((a//2)%310,0,(a//2)%310+min(386,width),160))
                band(c,src,x,lower,width,min(160,c.height-lower))
                for axis in range(7,width,109):
                    beam(c,(x+axis,lower),(x+axis,min(lower+159,c.height)),11)
                # Sloped foot of the row merges with the dark soil of the lower street.
                foot_y=min(c.height,lower+160)
                rng=Random(a)
                for run in range(0,width,38):
                    settle=foot_y+int(6*(run/max(width,1)))+rng.randrange(2,8)
                    if settle<c.height:beam(c,(x+run,settle),(x+min(run+40,width),settle),5)
            # Share a column at each join; roof and lower storeys have the same feet.
            beam(c,(x+3,top),(x+3,min(lower+155,c.height)),7)
        # Pixel scale stays untouched; the roof front is a half-lit plane below the player.
        rgb=ImageEnhance.Color(c.convert("RGB")).enhance(.72)
        rgb=ImageEnhance.Brightness(rgb).enhance(.79)
        rgb.putalpha(c.getchannel("A"))
        out("P11",name,rgb)

def mill():
    c=empty((350,948)); ox,oy=455,1024
    def p(x,y):return x-ox,y-oy
    for a,b,w in [((523,1887),(558,1140),17),((713,1887),(621,1225),15),
                  ((548,1443),(685,1666),12),((532,1674),(643,1514),12),
                  ((559,1288),(658,1429),9),((530,1294),(708,1294),14),
                  ((559,1136),(650,1220),12)]:
        beam(c,p(*a),p(*b),w)
    for (x,y),mast in [((685,1685),(607,1600)),((739,1550),(554,1454)),((782,1410),(563,1271)),((754,1270),(560,1195))]:
        beam(c,p(*mast),p(x,y-19),9);rope(c,p(x,y-23),p(x,y-7),3)
    out("P10","inspection_spars",c)
def mill_gallery():
    # The upper gallery is the rear elevation of a tapering mill drum.
    # Open bays show the common sky and the cable car remains in front.
    c=empty((430,1820))
    xmin,ymin=470,70
    def t(x,y):return round(x-xmin),round(y-ymin)
    # Three pier courses are broad near the axle and narrower at the crown.
    for x,y,w,h in [(514,1110,99,779),(540,506,75,618),(554,76,60,444)]:
        a,b=t(x,y);wall(c,(a,b,a+w,b+h))
        beam(c,t(x+5,y+2),t(x+5,y+h-2),7)
        for yy in range(y+87,y+h,208):
            opening=BAY.crop((40,27,88,134))
            if yy+opening.height<y+h:c.alpha_composite(opening,t(x+(w-48)//2,yy))
    for a,b,w in [((714,1887),(721,1165),16),((721,1165),(682,505),13),((682,505),(658,77),11),
                  ((572,82),(714,82),13),((568,512),(685,512),10),
                  ((550,1118),(717,1118),14),((526,1289),(725,1289),13),
                  ((555,514),(667,360),11),((545,763),(680,510),10),
                  ((550,1090),(692,872),14),((575,140),(658,78),8)]:
        beam(c,t(*a),t(*b),w)
    for a,b in [((613,1120),(694,952)),((672,507),(612,373)),((609,133),(646,79))]:
        rope(c,t(*a),t(*b))
    out("P10","crown_gallery",c)
if __name__=="__main__":
    belfry();windroad();roof_blocks();mill();mill_gallery()

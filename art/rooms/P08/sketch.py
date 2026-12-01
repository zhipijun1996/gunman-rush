"""Render the v43 town design boards from native art and an editable section in world units."""
from pathlib import Path
import argparse
import json
import math
import random
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PROD = ROOT / "production"
IMPORT = PROD / "config/imported_world"
LOCK = json.loads((IMPORT / "current.lock.json").read_text())
if LOCK["content_version"] != "world-room-model-43":
    raise SystemExit("These boards record the v43 proposal; review the room before rendering with another release.")
DATA = json.loads((IMPORT / LOCK["content_path"]).read_text())["data"]
ROOM = next(r for r in DATA["rooms"] if r["id"] == "P08")
W,H=map(int,ROOM["authoring"]["construction"]["bounds_world"][2:])
NATIVE=PROD / "assets/scenery/plains_trail"
rng=random.Random(4308)
def path_asset(name):
    a=Image.open(NATIVE/name).convert('RGBA')
    return a
def attach(im, name, x, foot, size=None):
    a=path_asset(name)
    if size:a=a.resize(size,Image.Resampling.NEAREST)
    im.alpha_composite(a,(round(x-a.width/2),round(foot-a.height)))
def beam(d,a,b,w=10):d.line((a,b),fill='#423d34',width=w+3);d.line((a,b),fill='#917451',width=w);d.line((a,b),fill='#c09c65',width=max(1,w//4))
def slab(d,x,y,w,h,front=True):
    d.rectangle((x,y,x+w-1,y+h),fill='#514e44' if front else '#666456')
    for row,yy in enumerate(range(y+3,y+h,14)):
        for xx in range(x-(row%2)*18,x+w,37):
            left=max(xx,x);right=min(xx+34,x+w-1)
            if left>right:continue
            shade=rng.choice(('#626355','#67685c','#747264','#595e52','#65685b')) if front else '#737467'
            d.rectangle((left,yy,right,min(yy+10,y+h)),fill=shade)
            d.line((left+1,yy,right,yy),fill='#848372')
    d.rectangle((x,y,x+w-1,y+4),fill='#d4bf8a')
    d.line((x,y+5,x+w-1,y+5),fill='#827354',width=2)
    for xx in range(x+20,x+w-1,32):d.line((xx,y,xx-2,y+4),fill='#786846')
def timber(d,x,y,w):
    d.rectangle((x,y,x+w,y+12),fill='#4a4435');d.line((x,y+1,x+w,y+1),fill='#e0bd80',width=4)
    for xx in range(x+8,x+w,21):d.line((xx,y+2,xx-2,y+6),fill='#6e5d46',width=2)
def roof(d,left,y,w,h):
    apex=(left+w*.47,y-h)
    d.polygon([(left-10,y),apex,(left+w+15,y),(left+w+10,y+12),(left-7,y+12)],fill='#494b46')
    for i in range(1,int(h/10)):
        yy=y-h+i*10;reach=i*10/h
        l=int(apex[0]+(left-apex[0])*reach);r=int(apex[0]+(left+w-apex[0])*reach)
        d.line((l,yy,r,yy),fill='#777567',width=2)
        for j in range(l+5+i%2*7,r,19):
            d.line((j,yy-5,j-2,yy),fill='#676c61',width=1)
    beam(d,(left-11,y+2),apex,5);beam(d,apex,(left+w+12,y+2),6)
def house(d,x,foot,w,h,theme=0,with_roof=True):
    e=foot-h;outline='#605b49';wood='#69543d';stone=['#ac9a77','#9c9b81','#b9a57f'][theme%3]
    d.rectangle((x,e,x+w,foot),fill=stone,outline=outline,width=4)
    d.rectangle((x+3,e+5,x+w-4,e+20),fill='#8a846b')
    for _ in range(int(w*h/270)):
        xx=rng.randint(x+4,x+w-4);yy=rng.randint(e+12,foot-4)
        d.line((xx,yy,xx+rng.randint(1,6),yy),fill=rng.choice(('#a69a7d','#a99e82','#938e73')))
    for xx in range(x+8,x+w,57):
        d.rectangle((xx,e,xx+5,foot-1),fill=wood)
    doorx=x+w*.44
    d.rectangle((doorx-16,foot-75,doorx+16,foot),fill='#49483c')
    d.arc((doorx-16,foot-90,doorx+16,foot-56),180,360,fill=wood,width=5)
    for xx in range(x+26,x+w-16,52):
        if abs(xx-doorx)<29:continue
        yy=e+40
        d.rectangle((xx-11,yy,xx+11,yy+35),fill='#414f47',outline=wood,width=3)
        d.rectangle((xx-6,yy+5,xx+5,yy+15),fill='#d1ae72');d.line((xx,yy,xx,yy+35),fill=wood,width=3)
    if with_roof: roof(d,x,e,w,int(h*.50))
def player(im,x,y):
    p=Image.open(PROD/'assets/underworld_plains/player_animation/states_sheet.png').convert('RGBA')
    # v43 distinguishes visible standing height from the 24×36 physical body.
    a=p.crop((0,0,80,64));a=a.crop(a.getbbox());a=a.resize((round(a.width*44/a.height),44),Image.Resampling.NEAREST)
    im.alpha_composite(a,(int(x-a.width//2),int(y-a.height)))
def grade(im,points,color,seed=1):
    """A continuous earth body with a grass or limestone edge and finer bedrock below."""
    m=Image.new('L',(W,H));poly=points+[(points[-1][0],H),(points[0][0],H)]
    ImageDraw.Draw(m).polygon(poly,fill=255);part=Image.new('RGBA',(W,H),color);p=ImageDraw.Draw(part);r=random.Random(seed)
    base=tuple(int(color[i:i+2],16) for i in (1,3,5))
    def tone(v):return tuple(min(255,max(0,j+v)) for j in base)
    for yy in range(95,H,46):
        line=[(x,round(yy+6*math.sin(x/140+yy/99)+r.randint(-3,3))) for x in range(-20,W+50,47)]
        p.line(line,fill=tone(-15),width=3)
    for _ in range(3900):
        x,y=r.randrange(W),r.randrange(H);p.line((x,y,x+r.randrange(4,22),y-2),fill=tone(r.randint(-14,15)),width=2)
    im.paste(part,(0,0),m)
    d=ImageDraw.Draw(im);d.line(points,fill='#555e48',width=9);d.line(points,fill='#c1b687',width=4)
def background():
    im=path_asset('market_field.webp').resize((W,H),Image.Resampling.BILINEAR)
    im=Image.alpha_composite(im,Image.new('RGBA',(W,H),'#d5c5ab40'));d=ImageDraw.Draw(im)
    for i,(floor,fill) in enumerate([(605,'#b3b7a0'),(682,'#a5ac8e')]):
        pts=[(x,int(floor+55*math.sin(x/335+i)+24*math.cos(x/140))) for x in range(-50,W+60,28)]
        d.polygon(pts+[(W,H),(0,H)],fill=fill)
    return im
def lamp(d,x,foot):
    beam(d,(x,foot),(x,foot-67),4);d.line((x,foot-60,x+13,foot-68),fill='#534b3d',width=4)
    d.rounded_rectangle((x+10,foot-67,x+24,foot-48),radius=4,fill='#dfb977',outline='#65543f',width=2)
def table(d,x,y,w):
    for xx in [x+12,x+w-16]:beam(d,(xx,y),(xx+4,y-26),6)
    timber(d,x,y-30,w);timber(d,x+8,y-14,w-17)
    for j in [22,68,95]:d.rectangle((x+j,y-38,x+j+7,y-31),fill='#c7b798',outline='#786d54')
def vessel(d,x,y,r):
    beam(d,(x-r-5,y),(x+r+5,y),7)
    d.polygon([(x-r,y-8),(x-r*.63,y-r*.61),(x-r*.45,y-r*1.16),(x-r*.22,y-r*1.33),(x+r*.22,y-r*1.33),(x+r*.45,y-r*1.16),(x+r*.63,y-r*.61),(x+r,y-8)],fill='#ab895a',outline='#5b5140',width=3)
    d.arc((x-r,y-19,x+r,y+2),0,180,fill='#d3b37b',width=4)
def tree(d,x,y,h=120):
    rr=random.Random(x);beam(d,(x,y),(x,y-h*.73),11)
    for i in range(12):
        xx=x+rr.randint(-47,47);yy=y-h+rr.randint(-22,28)
        beam(d,(x,y-h*.49),(xx,yy),5)
        for j in range(3):
            r=rr.randint(12,25);a=xx+rr.randint(-11,11);b=yy+rr.randint(-13,13)
            d.ellipse((a-r,b-r,a+r,b+r),fill=rr.choice(['#737e5f','#838b65','#949c70','#a9a87b']))
def bellframe(d,x,y):
    beam(d,(x-24,y),(x-21,y-86),7);beam(d,(x+23,y),(x+16,y-86),7)
    beam(d,(x-30,y-85),(x+30,y-85),8);d.line((x,y-81,x,y-58),fill='#695642',width=3)
    d.polygon([(x-13,y-42),(x-7,y-58),(x+7,y-58),(x+13,y-42)],fill='#c39f68',outline='#67563e',width=2)
def west(im):
    d=ImageDraw.Draw(im);attach(im,'waiting_shelter.png',238,869);attach(im,'aqi_bench.png',312,868,(57,47));bellframe(d,368,868);player(im,78,868)
def shop(im,x,y,w=180):
    attach(im,'market_stalls.png',x,y,(w,round(w*.67)));attach(im,'merchant_counter.png',x+w*.45,y,(52,51));lamp(ImageDraw.Draw(im),x-w*.57,y)
def workshop(im,x,y,w):
    d=ImageDraw.Draw(im);house(d,x,y,w,150,1);attach(im,'merchant_counter.png',x+w*.26,y,(76,69))
    for k in range(6):
        xx=x+w*.52+15*k;d.rectangle((xx,y-36,xx+13,y-1),fill='#8a7959',outline='#514b3a',width=2)
        d.line((xx+4,y-23,xx+10,y-23),fill='#c8b78d',width=2)
def seal(im):
    poly=[(round(x),round(y)) for x,y in ROOM['authoring']['construction']['outline_world']]
    m=Image.new('L',(W,H));ImageDraw.Draw(m).polygon(poly,fill=255)
    return Image.composite(im,Image.new('RGBA',(W,H),'#26382f'),m).convert('RGB')
def canopy(d,x,y,w):
    for k in (12,w-12):beam(d,(x+k,y),(x+k,y-103),6)
    d.polygon([(x-7,y-90),(x+12,y-111),(x+w-12,y-111),(x+w+10,y-90),(x+w*.4,y-97)],fill='#c1ae86',outline='#77694f',width=3)
def people(im,x,y):
    a=Image.open(PROD/'assets/underworld_plains/actors/merchant.png').convert('RGBA');a.thumbnail((30,37),Image.Resampling.NEAREST)
    im.alpha_composite(a,(round(x-a.width*.5),round(y-a.height)))

def surface(im,paths,color,seed):
    grade(im,paths,color,seed)
    d=ImageDraw.Draw(im)
    for (x,y),(xx,yy) in zip(paths,paths[1:]):
        if xx>x and yy==y:
            d.rectangle((x,y,xx-1,y+10),fill='#958e73')
            d.line((x,y,xx-1,y),fill='#ddd0a3',width=4)
            for k in range(x+9,xx,27):d.line((k,y,k-3,y+8),fill='#675f4d',width=2)

def bell_hall(im,x,y,w):
    """Open bellwright's shed; the crane sits on the same paving as its molds."""
    d=ImageDraw.Draw(im)
    d.polygon([(x-16,y-150),(x+53,y-180),(x+w-32,y-180),(x+w+10,y-158),
               (x+w+5,y-148),(x,y-143)],fill='#696855',outline='#474c41',width=5)
    for j in range(0,w,24):d.line((x+17+j,y-176,x+j,y-153),fill='#92917b',width=2)
    for k in (18,w-22):
        beam(d,(x+k,y),(x+k,y-153),10)
        beam(d,(x+k,y-109),(x+k+(35 if k==18 else -35),y-151),7)
    beam(d,(x+6,y-147),(x+w-8,y-147),11)
    attach(im,'longbridge_crane.png',x+int(w*.45),y,(131,149))
    for shift,rad in [(int(w*.58),31),(int(w*.78),22),(int(w*.89),14)]:vessel(d,x+shift,y,rad)
    attach(im,'merchant_counter.png',x+57,y,(64,59))
    for j in range(3):d.line((x+w-94+j*10,y-114,x+w-94+j*10,y-82-j*7),fill='#bc996f',width=3)

def common_table(im,x,y,w):
    d=ImageDraw.Draw(im)
    # Communal roof and table, with seats facing each other. The side facing the shaft stays clear.
    canopy(d,x,y,w);table(d,x+14,y,w-28)
    for a in (x+14,x+w-25):
        beam(d,(a,y),(a,y-19),4);timber(d,a-4,y-20,13)
    attach(im,'travel_bundle.png',x+w+22,y,(37,25))

def clockhouse(im,x,y,w,arch_height):
    """Clock mechanism in a masonry tower; the outdoor north stair runs along its eastern wall."""
    d=ImageDraw.Draw(im);top=45
    d.rectangle((x,top,x+w,y),fill='#797a65',outline='#535a4b',width=5)
    for k in range(top+16,y,25):
        d.line((x+4,k,x+w-4,k),fill='#93917b',width=2)
        for u in range(x+11+(k//25)%2*18,x+w-1,41):
            d.line((u,k,u,k+22),fill='#646958',width=2)
    d.rectangle((x+int(w*.38),top,x+int(w*.72),y),fill='#414f46')
    for a in (x+int(w*.43),x+int(w*.68)):
        d.line((a,0,a,y),fill='#b7a479',width=3)
    for yy in (167,390,arch_height):
        if yy<y-26:
            d.rectangle((x-7,yy,x+w+8,yy+12),fill='#625d4b')
            d.line((x-7,yy,x+w+8,yy),fill='#b6ad88',width=3)
    c=x+w//2
    d.ellipse((c-38,114,c+38,190),fill='#d2c291',outline='#5f6250',width=7)
    d.line((c,125,c,152,c+17,160),fill='#5b5748',width=4)
    for yy in (39,y-41):timber(d,x+int(w*.34),yy,int(w*.44))
    roof(d,x-7,64,w+14,31)
    # Top landing has an actual open route to d016 on the east of the clockhead.
    d.line((x+w-15,65,x+w-15,0),fill='#7c7560',width=7)
    d.line((x+w-40,65,x+w-40,0),fill='#7c7560',width=5)
    for yy in range(7,66,12):d.line((x+w-39,yy,x+w-16,yy),fill='#af9d72',width=3)



def wall(d,x,y,xx,yy,base='#93876f',seed=2):
    """Limestone facade continuous between a foundation course and coping."""
    r=random.Random(seed);d.rectangle((x,y,xx,yy),fill='#797763')
    colors=[base,'#9f9478','#968a72','#a4977d','#8b846e']
    for row,v in enumerate(range(y+1,yy,18)):
        for u in range(x-(row%2)*22,xx,44):
            left=max(x,u);right=min(xx,u+42)
            if right>left:
                d.rectangle((left,v,right,min(yy,v+15)),fill=r.choice(colors))
                d.line((left+1,v+1,right,v+1),fill='#b5a586',width=1)
    slab(d,x,y,xx-x,10)

def arch(im,x,y,w,h,outside=False):
    """A recessed door or outward view, permanently framed in the continuous retaining wall."""
    d=ImageDraw.Draw(im);r=w//2;spring=y-h+r
    full=Image.new('L',(w,h));md=ImageDraw.Draw(full)
    md.pieslice((0,0,w-1,2*r),180,360,fill=255);md.rectangle((0,r,w-1,h),fill=255)
    if outside:
        sky=path_asset('market_field.webp').convert('RGB')
        sky=sky.crop((80,50,sky.width-60,sky.height-30)).resize((w,h),Image.Resampling.BILINEAR)
        im.paste(sky,(x,y-h),full)
    else:
        shade=Image.new('RGB',(w,h),'#706750');dd=ImageDraw.Draw(shade)
        for u in range(4,w,13):
            dd.line((u,0,u,h),fill='#594f41',width=2)
        for v in (h*.41,h*.76):dd.line((0,v,w,v),fill='#81735b',width=4)
        if w<112:
            dd.rectangle((int(w*.2),int(h*.2),int(w*.8),int(h*.48)),fill='#c5a16a',outline='#574f42',width=4)
            dd.line((w*.5,h*.19,w*.5,h*.5),fill='#5d5846',width=3)
        im.paste(shade,(x,y-h),full)
    d.arc((x-5,y-h-6,x+w+5,y-h+2*r+5),180,360,fill='#665e4c',width=11)
    d.arc((x-3,y-h-4,x+w+3,y-h+2*r+4),180,360,fill='#c2b18e',width=7)
    for u in (x-3,x+w+3):d.line((u,spring,u,y),fill='#b5a180',width=7)

def trellis(d,x,foot,h):
    tree(d,x,foot,h)
    # Fine clusters on rooted creepers along the front of the town's old stone.
    rr=random.Random(x)
    for k in range(23):
        xx=x+rr.randint(-33,33);yy=foot-rr.randint(13,h-12)
        d.line((x,foot-4,xx,yy),fill='#777e57',width=2)
        for j in range(3):d.ellipse((xx+j*3-4,yy+j*3,xx+j*3+3,yy+j*3+4),fill='#a7a378')

def clock_bell(d,x,y):
    # Public timepiece over its bronze bell; neither is a reward or a map marker.
    beam(d,(x-47,y),(x-46,y-130),8);beam(d,(x-48,y-111),(x+17,y-138),8)
    d.ellipse((x-14,y-156,x+43,y-99),fill='#d4bf8a',outline='#65563f',width=5)
    d.line((x+13,y-146,x+13,y-128,x+26,y-132),fill='#584e3d',width=3)
    for u in (x+4,x+21):d.line((u,y-99,u,y-64),fill='#716146',width=3)
    vessel(d,x+13,y-37,21)

def peg_steps(im,x,ymain,ydeep):
    """Section through the short town stair continuing south under the lower court."""
    d=ImageDraw.Draw(im);left=x-77;right=x+81
    floor=ydeep-10
    d.polygon([(left-35,ymain),(right,ymain),(right+24,ymain+45),(right+25,ydeep),
               (left-21,ydeep),(left-21,ymain+95)],fill='#5e5c4e')
    for v in range(ymain+19,ydeep,24):
        for u in range(left+2+(v//24)%2*19,right-1,38):
            d.line((u,v,u+31,v),fill='#74705d',width=2)
    # Two short flights with landings beneath the winch, connected by a continuous ladder to the seam.
    for i,(v,direction) in enumerate(((ymain+16,1),(ymain+157,-1),(ymain+298,1))):
        for k in range(8):
            xx=left+12+(k if direction>0 else 7-k)*13;yy=v+k*15
            slab(d,xx,yy,21,11)
        xx=right-38 if direction>0 else left-11
        slab(d,xx,v+113,63,17)
        lamp(d,xx+12,v+113)
    xx=x-9
    for u in (xx,xx+23):d.line((u,ymain+421,u,floor+21),fill='#a3926c',width=4)
    for yy in range(ymain+429,floor+20,13):d.line((xx,yy,xx+23,yy),fill='#bdab7e',width=3)

def town():
    im=background();d=ImageDraw.Draw(im)
    # Rear street is a full raised bank. Even in silhouette every residence meets the same terrain.
    rear=[(0,805),(345,786),(536,722),(650,684),(763,684),(832,558),(874,538),
          (1176,538),(1294,620),(1380,645),(1534,645),(1730,700),(1870,670),
          (2090,670),(2203,705),(2375,676),(2530,757),(2850,815)]
    grade(im,rear,'#999782',43)
    for xx,yy,h in ((652,684,125),(1220,568,99),(1610,674,118),(2080,670,99),(2289,691,102)):
        tree(d,xx,yy,h)
    house(d,1377,645,151,87,1);house(d,1902,670,149,77,0)
    # Roof ward and north stair are one back-of-town building bonded to the raised bank.
    # Its entrance at street level continues visibly to the open north head, with intermediate landings.
    wall(d,866,483,1167,865,seed=4)
    clockhouse(im,938,700,149,454)
    for yy in (706,768,828):
        d.rectangle((981,yy-21,1022,yy),fill='#779083',outline='#615d4e',width=4)
        d.line((1001,yy-19,1001,yy),fill='#726752',width=3)
    # The north route is a narrow service stair embedded behind the public clock.
    # All its switching landings terminate on one continuous rear wall along the north seam.
    wall(d,1084,15,1160,866,seed=27)
    for j in range(10):
        yy=865-j*87
        for k in range(6):
            xx=1086+(k if j%2==0 else 5-k)*11
            slab(d,xx,yy-k*14,15,7)
        slab(d,1133 if j%2==0 else 1080,yy-77,36,7)
    # Main limestone ridge, stable streets on both sides and a roofless central close.
    fg=[(0,868),(776,868),(776,921),(817,921),(817,972),(859,972),(859,1022),
        (910,1022),(910,1068),(1807,1068),(1807,1029),(1851,1029),(1851,985),
        (1893,985),(1893,947),(1938,947),(1938,905),(1989,905),(1989,868),(2850,868)]
    surface(im,fg,'#766f57',55)
    # The whole court has a masonry rear, with flat pavements and foundations always in contact.
    # First establish the lower service rooms, then cut the broad central opening to the fields.
    wall(d,775,909,821,1068,seed=10)
    wall(d,822,870,1989,1068,seed=11)
    for xx,ww,hh in ((797,78,99),(903,77,102),(1098,80,128),(1214,178,155),(1430,152,141),(1642,106,119),(1785,76,103),(1882,72,98)):
        arch(im,xx,1067,ww,hh,outside=xx in (1214,1430))
    # Warm courts outside each arch: roof held by rear wall, table fixed on the front walk.
    common_table(im,1088,1067,168)
    bell_hall(im,1510,1067,256)
    attach(im,'carriage.png',1803,1067,(102,76))
    attach(im,'storage_crates.png',1442,1067,(51,49))
    lamp(d,1292,1067);lamp(d,1451,1067)
    # The long red runner, place settings, cupboard and benches distinguish the town's
    # lower communal table from the upper counter at player eye height.
    d.polygon([(1106,1034),(1208,1034),(1216,1039),(1212,1042),(1158,1042),
               (1156,1054),(1143,1054),(1140,1041),(1105,1041)],fill='#935746')
    for xx in (1120,1152,1198,1222):
        d.ellipse((xx,1030,xx+10,1035),fill='#e3c89d',outline='#7f7055')
    attach(im,'aqi_bench.png',1265,1067,(56,39))
    # Intentional gaps between each short timber section and permanent stone stoops.
    # The largest clear downward opening is at x1324; short return steps sit at both sides.
    for a,b in ((822,903),(991,1092),(1189,1267),(1390,1480),(1584,1682),(1785,1848),(1910,1998)):
        slab(d,a,868,b-a,13)
    for a,b in ((903,991),(1092,1189),(1267,1390),(1480,1584),(1682,1785),(1848,1910)):
        d.rectangle((a,868,b-1,876),fill='#70593f')
        for k in range(a,b,14):
            d.rectangle((k,868,min(k+12,b-1),872),fill='#c79d6d')
            d.line((k+2,875,min(k+11,b-1),875),fill='#917456',width=2)
        d.line((a,868,b-1,868),fill='#d9b381',width=2)
    for a,b in ((897,914),(1182,1201),(1390,1404),(1678,1694)):
        beam(d,(a+3,883),(b+8,908),5)
    # Ascents around the ends do not collide with counters, tables, houses, or the native player.
    for xx,yy,ww in ((774,916,45),(818,964,44),(860,1013,55),
                     (1805,1028,49),(1852,984,47),(1895,945,47),(1939,902,50)):
        slab(d,xx,yy,ww,11)
        beam(d,(xx+6,yy+11),(xx+6,yy+27),4)
        d.line((xx-1,yy,xx+ww-1,yy),fill='#e1cc94',width=4)
    west(im);shop(im,577,868,202);people(im,626,868)
    clock_bell(d,742,868);trellis(d,699,868,108)
    # East household workshop is on the land itself, visible from the court with a single short return.
    workshop(im,2032,868,246);attach(im,'mill_drive_frame.png',2330,868,(67,90))
    tree(d,2600,868,140);attach(im,'orchard_fence.png',2710,868,(103,52))
    lamp(d,2444,868)
    # South door sits at the mouth of an occupied lower court. Its descent between slabs continues below.
    peg_steps(im,1014,1068,1750)
    # A covered neighbourhood under the market. Windows are recessed in the existing solid rock,
    # belonging to rooms at distinct depths of the stair, without inventing shops or collectibles.
    # On the east, a single deep room backs the working landing; on the west the stair opens
    # to a broad hearth bench, exposing the join in section rather than drawing doors on bare soil.
    wall(d,661,1102,949,1280,seed=63)
    wall(d,1126,1111,1521,1323,seed=71)
    # Clerestories have sills well above eye level; a fixed gear train and spare shafts fill
    # the elevation below. The player never sees another ground-height portal on this descent.
    for x,y,w in ((694,1140,72),(788,1140,82),(1174,1142,90),(1304,1142,96),(1431,1142,54)):
        d.rectangle((x,y,x+w,y+31),fill='#606b5e',outline='#655b48',width=4)
        d.rectangle((x+6,y+5,x+w-7,y+21),fill='#b5bd9d')
        for j in range(x+13,x+w,13):d.line((j,y,j,y+29),fill='#796f57',width=3)
        slab(d,x-3,y+31,w+6,7)
    for x,y,r in ((1201,1216,23),(1241,1218,17),(1276,1218,14)):
        d.ellipse((x-r,y-r,x+r,y+r),outline='#514f41',width=6)
        d.ellipse((x-r+5,y-r+5,x+r-5,y+r-5),outline='#bc986d',width=4)
        for j in range(6):
            a=j*math.pi/3;d.line((x,y,x+math.cos(a)*(r-5),y+math.sin(a)*(r-5)),fill='#6f6652',width=4)
    for j in range(2):
        beam(d,(1343,1199+j*12),(1460,1199+j*12),4)
    common_table(im,711,1278,167)
    attach(im,'merchant_counter.png',1220,1323,(81,65))
    attach(im,'storage_crates.png',1434,1323,(73,69))
    attach(im,'mill_window_bay.png',1370,1297,(29,54))
    attach(im,'travel_bundle.png',1298,1323,(48,30))
    lamp(d,1290,1323)
    slab(d,659,1278,359,13);slab(d,1055,1323,468,13)
    # A freestanding landing for the return from the south seam.
    attach(im,'hanging_chime.png',1020,1525,(23,39))
    slab(d,951,1526,83,10)
    # Everyday use of a street: shared benches and shop doorways remain available to receive returnees.
    attach(im,'aqi_bench.png',2360,868,(61,46))
    return seal(im)
def route_board(im):
    """The line overlay is an approval key; the two eye-level crops omit all markup."""
    sw=1425
    sheet=Image.new('RGB',(sw,1136),'#26382f')
    sheet.paste(Image.blend(im.resize((1425,875)),Image.new('RGB',(1425,875),'#24372e'),.39),(0,0))
    d=ImageDraw.Draw(sheet)
    font='/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'
    def f(n):return ImageFont.truetype(font,n,index=2)
    def line(points,col,w=5):
        d.line([(round(x/2),round(y/2)) for x,y in points],fill=col,width=w,joint='curve')
    def ann(x,y,t):
        d.text((x/2,y/2),t,font=f(20),fill='#fff3cf',stroke_fill='#324039',stroke_width=3)
    solid='#e7d49d'; desc='#92d6d7'; service='#eda46e'
    line([(0,860),(773,860)],solid);line([(1990,860),(2850,860)],solid)
    for x,xx in ((822,903),(991,1092),(1189,1267),(1390,1480),(1584,1682),(1785,1848),(1910,1990)):
        line([(x,860),(xx,860)],solid,4)
    for x,xx in ((903,991),(1092,1189),(1267,1390),(1480,1584),(1682,1785),(1848,1910)):
        for u in range(x,xx,20):line([(u,860),(min(u+10,xx),860)],desc,7)
    line([(775,865),(795,912),(836,959),(875,1008),(925,1056)],desc,4)
    line([(1150,873),(1150,1049)],desc,4)
    for x,y in [(1150,1049),(1009,1736)]:line([(x-13,y-19),(x,y),(x+13,y-19)],desc,4)
    line([(1150,1057),(925,1057),(874,1009),(835,963),(793,916),(775,866)],desc,4)
    line([(1105,840),(1105,40)],service,3)
    line([(1079,1069),(1006,1160),(1047,1290),(978,1434),(1009,1540),(1009,1736)],service,3)
    ann(6,739,'d007  P07');ann(2510,739,'d008  P09');ann(1107,5,'d016  P12');ann(1053,1643,'d400  P21')
    ann(385,751,'米拉  ·  镇到达');ann(2040,657,'诺拉  ·  工坊');ann(1136,1074,'回乡长桌');ann(1157,914,'短循环')
    d.text((30,894),'钟外小镇  /  v43 行走图',font=f(35),fill='#f4e6c6')
    d.text((30,951),'实线浅金  实心街岸与石台',font=f(22),fill=solid)
    d.text((480,951),'青色虚线  可下穿木板',font=f(22),fill=desc)
    d.text((933,951),'铜线  上屋顶 / 下镇底',font=f(22),fill=service)
    d.text((30,1003),'初访　西驿进镇 → 上街与米拉说话 → 下穿至长桌 → 经南口去 P21。',font=f(24),fill='#f1ead5')
    d.text((30,1052),'回访　院内西阶回棚口；东闩在 P09 侧首次打开。归乡居民与东工坊服务随世界状态出现。',font=f(22),fill='#d7d9c5')
    return sheet

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('output',type=Path)
    a=parser.parse_args();a.output.mkdir(parents=True,exist_ok=True)
    im=town()
    im.resize((1425,875),Image.Resampling.LANCZOS).save(a.output/'P08-town.png',optimize=True)
    # 800×450 world-unit view, one pixel per world unit at this export scale.
    pts=[(453,642,888,868),(491,685,1144,1067)]
    views=Image.new('RGB',(1620,450),'#d5c9a8')
    for i,(x,y,px,py) in enumerate(pts):
        camera=im.crop((x,y,x+800,y+450)).convert('RGBA')
        if i:
            # One returned resident shown in the second study only. The first-visit chair is empty.
            npc=Image.open(PROD/'assets/underworld_plains/actors/merchant.png').convert('RGBA')
            npc.thumbnail((27,32),Image.Resampling.NEAREST)
            camera.alpha_composite(npc,(1192-x,1066-y-npc.height))
        player(camera,px-x,py-y)
        views.paste(camera,(i*820,0))
    views.save(a.output/'P08-views.png',optimize=True)
    im.crop((0,564,800,1014)).save(a.output/'P08-entry.png',optimize=True)
    route_board(im).save(a.output/'P08-route.png',optimize=True)

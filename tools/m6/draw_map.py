"""Draw the windbell plains in section. Runs from the project root, stdlib only."""
from html import escape
from pathlib import Path
from random import Random
from math import sin,cos,radians
import json

here = Path(__file__).resolve().parent
rng = Random(315)
rnd = rng.uniform
out = []
put = out.append

ink, deep, teal, dim = '#102536','#1b3945','#477479','#758e88'
gilt, honey, sun, peach, red = '#f6cc83','#cb8850','#fff3ca','#f7b487','#bf5945'
def path(d, f='none', s='none', w=1, a=''):
    put(f'<path d="{d}" fill="{f}"'+(f' stroke="{s}" stroke-width="{w}"' if s!='none' else '')+f' {a}/>')
def circle(x,y,r,f='none',s='none',w=1,a=''):
    put(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" stroke="{s}" stroke-width="{w}" {a}/>')
def group(x=0,y=0,z=1,r=0,a=''):
    put(f'<g transform="translate({x} {y}) rotate({r}) scale({z})" {a}>')
def end():
    put('</g>')
def grad(name,colors,rad=False):
    g='radialGradient' if rad else 'linearGradient'
    put(f'<{g} id="wm-{name}"'+('>' if rad else ' x2="0" y2="1">'))
    for i,c in enumerate(colors.split()):
        put(f'<stop offset="{i/(len(colors.split())-1):.2f}" stop-color="#{c[:6]}" stop-opacity="{0 if len(c)>6 else 1}"/>')
    put(f'</{g}>')
def paint(n):
    return f'url(#wm-{n})'
def label(x,y,txt,size,c=sun,face='serif',attr=''):
    face={'serif':'Noto Serif CJK SC, Songti SC, serif','sans':'Noto Sans CJK SC, sans-serif','num':'Georgia, serif'}[face]
    put(f'<text x="{x}" y="{y}" font-family="{face}" fill="{c}" font-size="{size}" text-anchor="middle" font-weight="700" {attr}>{escape(txt)}</text>')
def begin(w,h):
    put(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" stroke-linejoin="round" stroke-linecap="round" role="group" aria-label="风铃平原区域图">')
    put('<defs>')
    grad('paper','36595b 1c3a45 112837 0f1d2b')
    grad('dawn','478185 a4bca8 fce3a2 f7ae76 b15d50')
    grad('shine','fffef0 fff2c6 fff7c800',True)
    grad('field','ffd489 d77158 744254 293d4a')
    grad('metal','fef1b6 f0aa60 a44f36 5b3a39')
    grad('cliff','456361 273e4a 102536')
    grad('pool','0c202d 254656 4f897c b1cc95')
    grad('steel','2b4463 7b93b0 e9ba9f b07977')
    put('</defs>')
    path(f'M0 0h{w}v{h}H0Z',paint('paper'))

def flock(x,y,z=1):
    group(x,y,z)
    for dx,dy,k in [(0,0,1),(26,-9,.58),(3,-16,.51),(-25,4,.42)]:
        group(dx,dy,k,-14)
        path('M-13 -5Q-4 -6 0 0Q6 -5 15 -3Q5 -2 0 3Q-6 -4 -13 -5',ink)
        end()
    end()
def ribbon(x,y,z=1,r=0):
    group(x,y,z,r)
    path('M0 0Q13 -9 25 -3T56 -6L44 2L52 3Q37 9 23 4T0 9Z',red,ink,1)
    path('M2 0Q13 -8 25 -2T54 -5Q44 4 26 0T2 3',gilt)
    path('M3 3Q13 18 41 9Q23 19 0 9Z',red)
    end()
def wheel(x,y,z=1,r=0):
    group(x,y,z,r)
    for i in range(16):
        group(0,0,1,i*22.5)
        path('M-4 -34L-3 -40L3 -40L5 -34Z',ink)
        if i%2==0:
            path('M-3 0L-2 -33H2L3 0Z',ink)
            path('M-2 -10V-28',s=honey)
        end()
    circle(0,0,32,s=ink,w=7)
    circle(0,0,33,s=gilt,w=1.6)
    circle(0,0,12,paint('metal'),ink,4)
    circle(0,0,6,ink,gilt,1)
    circle(-2,-2,2,sun)
    end()
def cabin(x,y,z=1,r=0):
    group(x,y,z,r)
    path('M-34 23L0 -38L35 23M-21 23V47M24 23V38',s=ink,w=2)
    path('M-28 21V-4H-26V-20L-6 -34L27 -17V21Z',red,ink,3)
    path('M-28 21V-16L-10 -28V21Z',deep)
    path('M-21 -13H-13V-6H-21ZM-4 -10H11V0H-4ZM14 -10H21V0H14ZM-4 3H11V15H-4ZM14 3H21V15H14Z',sun)
    path('M-38 -12L-10 -38L11 -35V-45H19V-32L36 -12L-7 -15L-12 -25L-26 -12Z',deep,ink,3)
    path('M-38 -12L-10 -38L11 -35M20 -32L36 -12L-7 -15',s=gilt,w=2)
    path('M-39 18H37L36 23H24L17 29H-23L-29 23H-39Z',ink)
    path('M-37 18H35M-35 21H13',s=gilt,w=1.5)
    path('M11 -44q2 -11 24 -10t39 -13q-9 14 -35 16t-24 7',sun)
    ribbon(-10,-42,.55,-14)
    end()
def grass(x,y,n,z=1,f=gilt,b=peach):
    group(x,y,z)
    stems=[]
    spikes=[]
    for i in range(n):
        d=i*4
        h=rng.randint(6,29)
        t=rng.randint(3,17)
        stems.append(f'M{d} 2q1 -{h-3} {t} -{h}q-{t-3} 6 -{t-1} {h}')
        spikes.append(f'M{d+t-3} -{h-1}q3 -5 12 -6q-5 6 -12 6')
    path(''.join(stems),b)
    path(''.join(spikes),f)
    end()
def cloud(x,y,z=1):
    group(x,y,z)
    path('M0 0Q53 -6 74 -7Q105 -6 127 -13Q120 -8 102 -7L161 -9Q129 -3 70 -4L81 -3ZM71 4L133 -1L126 2L186 -1Z',sun)
    end()

def swing():
    circle(101,4,150,paint('shine'))
    circle(101,4,38,sun)
    cloud(59,-2,.88)
    cloud(-229,-51,.88)
    flock(-106,-36)
    path('M-233 30Q-76 -27 31 34T244 -31V190H-237Z','#b78667',a='opacity=".6"')
    path('M-231 20Q-127 69 -10 43T231 35V179H-231Z','#885967',a='opacity=".6"')
    path('M-250 67Q-179 84 -101 52T47 50T251 26V179H-250Z',paint('field'))
    path('M-176 -51Q0 168 176 -51',s=sun,w=3,a='stroke-dasharray="4 7"')
    path('M-10 -105L81 24M11 -115L90 17',s=ink,w=3)
    path('M0 -111L87 21',s=gilt,w=1.6)
    wheel(0,-107,1.27,-11)
    cabin(88,15,1.06)
    for k in [1,-1]:
        group(z=f'{k} 1')
        path('M156 -31H237V73H204L197 37L179 32L172 -5L156 -18Z',deep,ink,3)
        path('M153 -31H222M160 -26H191',s=gilt,w=4)
        post(170,-30,.41)
        end()
    for j in range(4):
        grass(-215+110*j,72+int(9*cos(2*j)),26,.97,peach,red)
    path('M-245 33Q-130 110 0 72T232 41V178H-247Z',paint('cliff'))
    grass(-213,68,19,.94,gilt,deep)
    grass(121,66,19,.67,gilt,deep)
    path('M-228 26Q-114 121 19 81T241 59L232 178H-228Z',ink)
    path('M-214 39Q-116 115 19 81T231 55',s=gilt,w=2.7)

def room(x,y,name,num,d,scene,sky='dawn',color=gilt,ty=80):
    group(x,y,1.29 if num=="P03" else 1,a=f'id="room-{num}"')
    put(f'<clipPath id="wm-clip-{num}"><path d="{d}"/></clipPath>')
    path(d,ink,ink,17)
    path(d,paint(sky),color,5)
    put(f'<g clip-path="url(#wm-clip-{num})">')
    scene()
    end()
    path(d,s=color,w=3.5,a='class="cavity"')
    t=len(name)*15
    circle(0,ty-11,2,'transparent',a='data-center=""')
    label(-t-5,ty,num,23,color,'sans')
    label(34,ty,name,30,sun)
    end()


def bell(x,y,z=1,r=0):
    group(x,y,z,r)
    path('M-2 -25V-31H2V-25M0 8V29',s=ink,w=3)
    circle(0,21,5,gilt,ink,2)
    path('M-22 14L-16 7Q-13 2 -12 -12Q-10 -26 0 -24Q11 -24 12 -10Q13 7 22 14Z',paint('metal'),ink,3)
    path('M-21 12Q-4 8 20 12L22 16Q0 20 -22 16Z',gilt,ink,2)
    path('M-11 -8Q-10 -22 0 -22Q-6 -17 -7 -9ZM-11 6L-8 -4H-3L-4 4Z',sun)
    path('M-11 -6H11M-14 7H13',s=ink,w=1.6)
    end()
def post(x,y,z=1,r=0):
    group(x,y,z,r)
    path('M-7 1L-4 -89L3 -96L7 0Z',deep,ink,3)
    path('M-4 -88L-4 -4L0 -75L3 -96',honey)
    path('M-9 -76H9V-66H-9ZM-9 -26H9V-17H-9Z',ink)
    path('M-8 -73H7M-7 -69H-1M-8 -23H8',s=gilt,w=2)
    end()
def hut(x,y,z=1,r=0):
    group(x,y,z,r)
    path('M-36 0V-47H29V0',red,ink,3)
    path('M-36 0V-47L-16 -62V0Z',deep,ink,2)
    path('M-48 -34L-22 -71H18L38 -34L-8 -35L-24 -55L-40 -33Z',deep,ink,3)
    path('M-48 -34L-22 -71H18M-22 -70L-8 -37H34',s=gilt,w=2)
    path('M-28 -30H-21V-14H-28ZM-9 -26H2V-17H-9ZM5 -26H17V-17H5ZM-9 -14H2V-4H-9ZM5 -14H17V-4H5Z',sun)
    end()
def rock(x,y,z=1,flip=False):
    group(x,y,z)
    group(z='-1 1' if flip else 1)
    path('M-30 0L-20 -60L-21 -90L-8 -114L17 -121L13 -62L23 -50L19 -17L39 0Z',deep,ink,2)
    path('M-19 -59L-20 -91L-8 -114L17 -121L9 -102L-1 -100L-7 -72L-10 -73L-14 -56L-15 -69L-25 -12Z',teal)
    path('M-20 -90L-8 -114L17 -121L5 -111L-7 -110ZM-3 -21L10 -60L21 -50L14 -49Z',gilt)
    path('M-6 -19L5 -59L-1 -74L2 -96M-17 -11L-3 -50',s=ink,w=1.5)
    end()
    end()
def hills(i):
    mirror=i%2
    group(z='-1 1' if mirror else 1)
    if i in (1,6,8,13,14):
        circle(-54,-36,87,paint('shine'))
        circle(-54,-36,20,sun)
    cloud(-147,-56,.8)
    cloud(6,-34,.63)
    if i%3:
        flock(-27,-58,.65)
    path('M-222 -24Q-128 -45 -23 7T220 -39V118H-222Z','#ba826b',a='opacity=".61"')
    path('M-222 -25Q-95 29 -28 14T220 -41V118H-222Z','#846077',a='opacity=".76"')
    path('M-222 50Q-160 26 -93 19Q-40 15 93 42L224 -4V118H-222Z',paint('field'))
    end()
def base(i,z=1):
    group(z=z)
    if i in (1,2,4,5,6,7,13,14):
        grass(-142,45,44,1,peach,red)
    else:
        path('M-215 7L-144 4L-86 23H-49L-38 34H43L77 19H166L215 5V121H-215Z',paint('cliff'))
    if i%3==0:
        path('M-222 0H-119L-83 30H-24L-11 41H66L92 25H222V141H-222Z',ink)
        path('M-158 0H-119L-83 30H-24L-11 41H66L92 25H174',s=gilt,w=2.5)
    elif i%3==1:
        path('M-222 20Q-156 23 -81 37T78 28T226 24V141H-222Z',ink)
        path('M-163 24Q-156 23 -81 37T78 28T226 24',s=gilt,w=2.3)
    else:
        path('M-222 -3L-84 34L-5 43H38L103 32L222 7V141H-222Z',ink)
        path('M-163 13L-84 34L-5 43H38L103 32L222 7',s=gilt,w=2.2)
    end()

def scene(i):
    if i in [1,2,4,5,6,7,8,13,14,22]:
        hills(i)
    if i==1:
        post(-42,46,.77,12)
        ribbon(-31,-23,.97,-5)
        grass(-145,37,11,1.3,sun,honey)
        path('M-9 39L31 -6L26 -12L34 -23L46 -17L42 -1L4 45',deep,ink,3)
        path('M-8 40L32 -5L43 -11M28 -12L34 -22',s=gilt,w=4)
        circle(33,-8,4,sun)
        grass(32,44,18,1.1,gilt,deep)
    if i==2:
        path('M-126 -7H-60L-47 62H-122ZM-19 57L-6 -14H22L35 65ZM56 63L80 -28H140V56Z',deep,ink,3)
        path('M-125 -7H-59M-6 -14H22M81 -28H127',s=sun,w=4)
        grass(-116,-8,12,.57)
        grass(82,-26,12,.65)
        path('M-78 -22Q-46 -66 1 -26M16 -31Q43 -71 78 -44',s=sun,w=2,a='stroke-dasharray="3 6"')
    if i==4:
        post(66,42,1.05,9)
        path('M-145 -52Q-39 -12 77 -46M-147 -57Q-27 -26 79 -56',s=ink,w=2)
        for x in range(-98,70,31):
            y=-33-(x+28)**2//490
            path(f'M{x} {y}l14 22l7 -24Z',red if x%2 else sun,ink,1)
        path('M-65 23L-73 -14L22 -10L4 43H-60Z',red,ink,3)
        path('M-74 -15L17 -11M-57 4H7M-67 -9L-61 9',s=gilt,w=3)
        wheel(-43,23,.62)
    if i==5:
        rock(-82,42,1.86,True)
        rock(-29,56,1.16)
        rock(82,65,.72)
        path('M-13 -70V25M3 -73V29',s=ink,w=3)
        for j in range(-65,30,12):
            path(f'M-13 {j}h16',s=sun,w=2.8)
        ribbon(-36,-78,1.09,-16)
    if i==6:
        grass(-117,16,18,.7)
        path('M-222 1Q-139 -23 -45 6T126 13T212 -26V84H-222Z',paint('field'))
        path('M-147 -29Q-46 -3 22 -21T149 -55',s=sun,w=3)
        grass(-140,21,16,1.16,sun,red)
        grass(-80,39,36,1.19,peach,honey)
        path('M-72 -99V-53M49 -99V-69',s=ink,w=3)
        bell(-72,-32,.84,-16)
        bell(49,-49,.72,14)
        path('M-11 13Q24 -7 65 9L46 32L4 32Z',deep,ink,3)
        circle(25,3,10,sun,ink,2)
        path('M-4 14L46 24M7 23L61 11',s=gilt,w=3)
    if i==7:
        post(-61,38,.95,-5)
        post(66,40,1.27,6)
        path('M-78 -35Q-32 7 89 -46L78 -37L47 -7L53 -20L23 -5L28 -11L-26 14L-15 3L-41 9Z',red,ink,3)
        path('M-78 -35Q-32 7 89 -46L78 -37L47 -7',s=gilt,w=3)
        ribbon(78,-68,.82)
    if i==8:
        for x,y,z in [(-109,24,.65),(-77,29,.93),(90,24,.87),(44,10,.63)]:
            hut(x,y,z)
        group(-4,-5)
        path('M-26 42L-17 -69H18L26 42Z',deep,ink,3)
        path('M-34 -66Q-7 -87 0 -110Q6 -87 35 -66Z',red,ink,3)
        path('M-34 -66H33M-24 -6H22',s=gilt,w=2)
        bell(0,-38,.66)
        path('M-11 40V20Q0 -3 11 20V40',sun)
        ribbon(0,-106,.73)
        end()
        hut(-54,49,.75)
        hut(58,51,1)
    if i==13:
        wheel(-18,23,1.96,8)
        path('M-149 39L-56 -54H24L109 35M-129 34L-47 -40H16L93 34',s=ink,w=5)
        path('M-57 -54H27L18 -45H-49Z',gilt)
        ribbon(-50,-54,1,-6)
    if i==14:
        rock(81,36,1.01)
        rock(-100,53,.82,True)
        path('M-108 -43Q-68 -23 -14 -19M14 -32Q40 -35 81 -71M-102 -24Q-62 1 -14 7M14 -8Q40 -10 87 -44',s=ink,w=2)
        path('M-108 -28Q-68 1 -14 6M14 -6Q40 -13 87 -48',s=honey,w=6,a='stroke-dasharray="13 5"')
        path('M-76 -30V-7M-44 -22V3M-12 -23V1M22 -35V-9M53 -53V-25',s=ink,w=2)
        ribbon(77,-79,.8)
    if i==22:
        rock(-80,48,.71)
        rock(102,45,1.36)
        path('M-129 -68Q6 -27 103 -82',s=ink,w=4)
        path('M-14 -51V-2Q15 23 23 -19L12 -12',s=ink,w=11)
        path('M-14 -51V-2Q15 23 23 -19L12 -12',s=gilt,w=6)
        wheel(-13,-49,.41)
    detail(i)
    base(i)


def ridge(w,h):
    # Several rocky ridges share the same step heights. Their edges soften with distance.
    for j in range(5):
        offset=350+j*255
        d=[f'M-101 {h}']
        for x in range(-100,w+140,80):
            y=int(offset+116*sin(x/200+j)+122*sin(x/350+2*j)+rnd(-35,35))
            d.append(f'L{x} {y}l{int(rnd(14,38))} -5')
            if rng.randrange(3)==0:
                d.append(f'l6 -{rng.randrange(20,90)}l27 -7')
        d.append(f'L{w+100} {h}Z')
        path(''.join(d),['#628280','#436768','#223d4b','#132c39','#0f2130'][j],s='#86a099',w=2,a='opacity=".24"')
    group(a='opacity=".1"')
    for i in range(15):
        cloud(rng.randint(-260,w),rng.randint(0,710),round(rnd(1.4,4.5),2))
    for i in range(35):
        x,y=rng.randrange(w),rng.randrange(750,h)
        path(f'M{x} {y}l-90 17l93 -11l-39 18l195 -24l-99 5l60 -13Z',teal)
    end()
    group(a='opacity=".42"')
    for i in range(240):
        x,y=rng.randrange(0,w),rng.randrange(0,h)
        if i%4:
            path(f'M{x} {y}l7 -3l-4 4Z',gilt)
        else:
            path(f'M{x} {y}l2 -8l2 7l4 2l-4 2l-2 7l-2 -7l-4 -2Z',sun)
    end()
    for i in range(10):
        path(f'M0 {710+i*21}Q312 356 905 {531+i*10}T1737 {404+i*5}T3000 350',s=gilt,w=2 if i in [0,4] else 1,a='opacity=".16"')

def frame(w,h):
    for x,y,k in [(0,0,'1 1'),(w,0,'-1 1'),(w,h,'-1 -1'),(0,h,'1 -1')]:
        group(x,y,k)
        path(f'M27 {h//2+1}V82L82 27H{w//2+1}M35 184V101L62 74M184 35H101L74 62',s=gilt,w=2)
        path('M35 111Q46 38 111 35Q50 62 35 111M18 18L68 38L37 37L38 68Z',gilt)
        path('M33 152L39 133L35 100L32 138ZM152 33L133 39L100 35L138 32Z',sun)
        end()
def crest(x,y,z=1):
    group(x,y,z)
    circle(0,0,71,s=gilt,w=2)
    circle(0,0,58,s=gilt,w=1,a='stroke-dasharray="2 6"')
    for i in range(4):
        group(r=i*90)
        path('M0 -48L-7 -62L0 -103L7 -62Z',ink,gilt,2)
        path('M0 -48V-103L7 -62Z',gilt)
        end()
    for k in ['1 1','-1 1']:
        group(z=k)
        path('M13 -15Q52 -50 111 -38Q70 -35 37 -16Q56 -26 81 -23Q64 -19 39 0Q47 -6 59 -5Q51 1 37 10Q44 8 48 11L33 22Z',gilt,deep,2)
        path('M28 -14Q49 -32 87 -36Q53 -29 33 -14L28 -1Q43 -17 64 -21Q48 -14 28 5Z',deep)
        end()
    bell(0,3,1.38)
    end()


def detail(i):
    if i==1:
        path('M-115 38L-33 -21L22 34Z',deep,ink,2)
        path('M-122 33Q-69 -4 -33 -21Q-38 9 -80 41ZM-32 -21Q-24 12 21 36L-14 40Z',sun,honey,2)
        path('M-87 4L-52 -7L-99 30ZM-29 -5L-7 27L-20 26Z',peach)
        for x,y in [(-62,16),(-71,22),(-56,9)]:
            circle(x,y,2,sun)
    if i==4:
        path('M-152 -82L-60 -98L-26 -74L31 -44L45 -53L37 -35L-5 -31L-112 -48Z',deep,ink,4)
        path('M-94 -88L-56 -51L-1 -42L-52 -57L-53 -68L-29 -56L-40 -70L38 -42L30 -37L-120 -46Z',teal)
        path('M-128 -42L-4 -32Q36 -32 44 -48',s=gilt,w=3)
    if i==5:
        path('M7 -2Q39 16 102 -23Q77 17 7 13Z',deep,ink,2)
        path('M7 -2Q39 16 102 -23',s=sun,w=4)
    if i==7:
        for x,y in [(-97,37),(16,33)]:
            group(x,y,.81)
            for j in range(6):
                path(f'M{j*13} 10l-3 -49l4 -12l5 13l4 48Z',deep,ink,2)
            path('M-10 -27H81V-17H-7Z',honey,ink,2)
            end()
    if i==8:
        path('M-128 -88Q0 -17 128 -88',s=ink,w=3)
        for x in range(-102,103,34):
            bell(x,-41-(x*x)//450,.44)
    if i in (9,12,18,21):
        circle(67,-28,58,paint('shine'))
        path('M-132 -4L-84 -12V-50L-72 -54L-68 -12H-47V-81H-32V-17L-21 6L63 -14L70 -52L82 -50V-14L133 -34V55H-132Z','#5e5869')
        path('M-142 22L-57 4L-35 22H9V-3H34V18L147 5V66H-142Z',deep)
        for x in range(-118,113,25):
            path(f'M{x} 20v11',s=peach,w=6)
    if i==9:
        hut(-67,27,1.3)
        post(22,48,1.21)
        post(94,53,.87)
        path('M12 2L19 -13L103 -9L109 -1L94 7L23 11Z',red,ink,4)
        path('M29 1L94 -3M48 -5V4M84 -6V4',s=sun,w=3)
        ribbon(21,-59,.8)
    if i in (10,11):
        path('M-144 -9L-80 -33L-32 -18L62 -38L132 -56V-147H-144Z',teal)
        path('M-117 7L-89 -4H-12L73 -30L119 -29V80H-117Z',deep)
    if i==10:
        path('M-67 -124L-48 -32L-27 -10V-1H29V-10L48 -32L67 -124Z',deep,ink,4)
        path('M-48 -32H48L26 -11H-26ZM-54 -58H54L60 -79H-60Z',paint('metal'),ink,2)
        path('M-37 -28H37M-17 -15L-33 -102M28 -30L42 -106',s=gilt,w=3)
        path('M-21 39Q23 26 -16 1Q40 25 -21 39M2 46Q41 32 22 1Q59 36 2 46',sun)
        rock(-99,62,1.39,True)
        rock(92,83,.93)
    if i==11:
        path('M-131 -116H136V-46L101 -27L62 -36L57 -20L-8 -5L-36 -28H-131Z',deep,ink,3)
        path('M-115 -25L-56 -43L-8 -5L42 -13L53 -24L-12 -19L-74 -68Z',teal)
        path('M-112 -23L-36 -30L-9 -6L66 -18M-5 7L68 -4',s=sun,w=4)
        path('M-23 46L-7 10L88 -4L123 21L133 55Z',deep,ink,3)
        ribbon(-49,21,.7,-13)
    if i==12:
        path('M-150 -83L41 -51V8L-150 25Z',paint('metal'),ink,4)
        for x in [-110,-63,-20]:
            path(f'M{x} -60V16',s=ink,w=6)
        group(42,-22,'0.78 1')
        circle(0,0,54,gilt,ink,4)
        circle(0,0,46,ink,honey,4)
        circle(-6,1,34,deep,teal,4)
        circle(-13,1,15,ink,honey,3)
        circle(-13,1,8,sun)
        end()
    if i==14:
        path('M-14 -23L-11 3M16 -32L13 -7',s=ink,w=2)
        path('M-17 4L-7 25L-13 0ZM16 -9L13 13L22 -9Z',ink)
    if i in [15,16,17,19,20]:
        path('M-121 -120H123L129 18L88 -8L70 -41L47 -42L39 -68L12 -28L-2 -64L-50 -57L-55 -24L-68 -28L-74 -4L-86 0L-106 37H-144Z',deep)
        rock(-112,71,1.47,True)
        rock(106,64,.81)
        path('M-99 11L-54 8L-24 14H-83ZM-33 25L51 17L97 20L42 24L65 28Z',sun)
    if i==15:
        bell(-7,-16,1.83,22)
        rock(-64,58,.73,True)
        rock(48,96,.88)
    if i==16:
        for j in range(9):
            x=-40+10*j
            y=rng.randrange(-9,38)
            path(f'M{x} -81q-9 23 12 32Q{x+32} -35 {x} {y}Q{x+20} -40 {x} -44l-12 -32Z',gilt if j%2 else honey)
        path('M-59 -52Q1 -33 57 -55L42 -39Q12 -21 -52 -38Z',ink)
        path('M-41 -38Q12 -30 46 -46M-11 -32L-15 -39',s=red,w=4)
    if i==17:
        for x,y,r in [(-38,-41,-27),(27,-66,31)]:
            group(x,y,1,r)
            circle(0,0,18,ink,gilt,3)
            path('M0 0V79',s=ink,w=10)
            path('M0 0V79',s=honey,w=5,a='stroke-dasharray="4 3"')
            end()
        path('M-73 21Q-50 8 -28 16L-3 21L-25 24Z',gilt)
    if i==18:
        for x,y,z in [(-79,-13,.7),(-13,-31,1),(59,-5,.73)]:
            group(x,y,z)
            path('M0 26V66',s=ink,w=10)
            circle(0,0,38,paint('metal'),ink,3)
            circle(0,0,28,deep,gilt,3)
            circle(0,0,16,ink,honey,5)
            circle(0,0,5,sun)
            end()
    if i==19:
        path('M39 -105H62L-28 26H-87Z',sun,a='opacity=".54"')
        path('M42 -81L-42 27L54 -82Z',sun)
        path('M-71 19L-28 18L-64 29L-20 25L-98 33Z',gilt)
    if i==20:
        rock(-65,64,1.68,True)
        rock(66,62,.94)
        path('M-70 -70H17V-58L-58 -53ZM2 -58L-47 -11L-49 -26L-14 -55Z',red,ink,3)
        path('M-65 -69H22M-14 -55L-44 -27',s=gilt,w=3)
        ribbon(-38,-87,.8)
    if i==21:
        group(0,11,'1 .41')
        circle(0,0,106,paint('metal'),ink,9)
        circle(0,0,89,deep,gilt,4)
        circle(0,0,78,s=gilt,w=12,a='stroke-dasharray="4 17"')
        wheel(0,0,1.55)
        end()
        for x in [-98,92]:
            post(x,17,1.07)
            ribbon(x,-71,.66)
    if i==22:
        path('M-68 23Q-32 -48 64 -66Q19 -61 61 -5L27 -13L21 -4L-5 -13L0 0L-30 -2Z',sun,ink,3)
        path('M-60 20Q-20 -42 64 -66Q6 -42 -5 -13L-13 -19L-31 -8Z',peach)
        path('M-68 23Q-32 -48 64 -66M-61 28Q-14 -25 52 -35',s=ink,w=4)


# Room origins, cut in section at the level of the landmark
pos = [None,(425,1113),(696,1202),(1210,962),(653,924),(576,672),(1670,714),(2021,738),(2502,762),
       (2863,888),(1678,1215),(1717,936),(2317,182),(1207,214),(2719,1210),(2371,1382),
       (619,1469),(1198,1468),(3069,512),(1660,1488),(1871,383),(2719,415),(493,404)]
ext={
    'F01':(155,677,'林缘岩阶'),'F08':(194,1183,'林缘回廊'),'F16':(910,371,'高冠远眺'),
    'G01':(3117,888,'城外卸货街'),'G05':(3101,1210,'外街折返台'),
    'M01':(2371,1583,'天然入穴坡'),'Z01':(2855,182,'停摆主轴前厅')}
shapes=[
    '',
    'M-108 21V-36L-85 -36V-51Q-21 -103 50 -76L76 -58V-40H102V18H114V81H89L75 96H-92V62H-109Z',
    'M-113 67V-17H-93V-46L-40 -66L62 -76H95V-16H108V76H79V96H-89V68Z',
    '',
    'M-105 20V-29L-77 -38V-72H-14L12 -61H109V-3H126V47H103V87L69 96H-91V45H-111Z',
    'M-112 29V-55L-85 -65L-74 -117L-17 -130L12 -97L31 -47H109V3H92L86 47H91V98H-96L-115 56Z',
    'M-124 80V14H-144V-37H-103V-76Q-42 -111 25 -94L100 -88V-46H127V-8H143V39H117V78L70 95H-116Z',
    'M-124 -36H-94V-55L-69 -89H-37L-23 -67H22L36 -98H90V-22H123V33H98V96H-92V31H-124Z',
    'M-124 60V-46H-101V-86L-45 -103L-11 -144L19 -139L47 -88H104V-46H133V40L116 59V101H-110Z',
    'M-103 33V-19H-116V-67L-65 -75V-94H21L43 -48L109 -44V46H97V96H-92V38Z',
    'M-94 96V7H-108V-55H-71V-100L-28 -123H65V-56L94 -38V40H107V96Z',
    'M-106 92V20H-115V-18H-99V-44H-56V-61H118V-28L90 -5V54H102V92Z',
    'M-117 25V-85H12L27 -101H73L86 -74V-33H124V10H99V94H-90V28Z',
    'M-132 52V-34H-77Q-12 -133 78 -65L89 -23H132V29H101V97H-101V51Z',
    'M-130 -5L-114 -77H-68L-29 -43L16 -34L44 -93H102V-31H135V9H104V95H-116V42H-130Z',
    'M-99 96V33L-111 9L-76 -48V-112H53V-72H95V95Z',
    'M-120 18V-46L-86 -61L-40 -107H39L69 -70L87 -34H124V18H109V96H-88V63Z',
    'M-140 -28L-84 -40L-46 -92H48L61 -63L120 -52V-10H145V41H111L96 96H-103V29H-140Z',
    'M-121 -12V-56H-71V-91L-54 -96H58V-62H118V34H98V96H-100V45Z',
    'M-114 88V40H-135V-9H-117V-42H-35V-77H53L96 -26H127V40L100 59V96H-90Z',
    'M-96 -116H-15V-63L20 -38L30 -84H99V39L90 96H-98V23H-110V-34H-90Z',
    'M-130 -33H-102L-78 -85L-34 -75L-16 -100H83V-38H127V35H115V81H81V96H-96V58H-130Z',
    'M-132 22V-21H-77Q-7 -100 92 -103V-77H124V8H104V96H-107V50Z']
mainshape='M-213 51V-18H-233V-59H-204Q-158 -157 0 -165Q150 -160 208 -65H226V-18H214V52H234V95H213V129H164L142 146H-151L-169 129H-219V96H-235V56H-212Z'
# Each line starts and ends just inside the two relevant cutaways.
links=[
('M519 1113H566V1202H643',566,1163),
('M775 1202H814Q841 1148 868 1202H885V1057H967',),('M979 955H798V917H747',),('M608 871V740',),
('M610 673H834V885H953',834,743),
('M1460 1066H1534V1190H1596',),('M1680 1104V998',),
('M1626 928H1455',1567,928),
('M1448 874H1495V709H1553',1495,773),
('M1791 730H1932',),('M2100 739H2170Q2198 683 2226 739H2398',2319,739),
('M2410 791V552H2226Q2198 496 2170 552H1724Q1696 496 1668 552H1624Q1596 502 1568 552H1221V490Q1177 467 1221 444V423Q1177 400 1221 377V282',),('M1296 211H2234',),
('M2362 250V393H2510V651',2510,483),
('M2599 731H2661V463H2708',2661,579),
('M2804 431H2892V502H2984',2892,472),
('M3068 552V690H2842V838',2950,690),
('M2779 886H2704V765H2592',2704,815),
('M727 987H841V1406H644V1428',),
('M716 1456H941V1477H1094',),('M1310 1472H1429V1503H1544',),
('M1665 1450V1268',),
('M2555 833V1020H2677V1166',2555,954),
('M2666 1251V1346H2420',),
('M2317 1355H2198V379H1950',2198,958),
('M1795 355H1413V259H1279',1520,355),
('M2629 1211H2226Q2198 1155 2170 1211H1978V1484H1760',2344,1211),
('M1696 665V467H1621Q1596 423 1571 467H676V390H587',920,467),
('M388 407H325V773H78V1426H549',191,773),
('M2953 888H3060',),
('M2827 1204H3031',2920,1204),
('M480 682H353Q325 625 297 682H221',),
('M351 1115H194V1183',254,1115),
('M1596 665V400H1065V371H990',1407,400),
('M2371 1454V1565',),('M2421 174H2781',)]
marks=['枪','','','','西梯','','','东梯','登岸','','篱战','','','调查','米拉＋调查','主战','胜＋领技','东闩','','','','','攀','','攀＋跳','攀＋跳','攀＋篱战','钩','钩＋篱战','','攀','','林闩','钩','','']
def edge(i):
    d=links[i][0]
    put(f'<g id="edge-{i}">')
    path(d,s=ink,w=46)
    path(d,s=honey,w=16)
    path(d,s=sun,w=8,a='class="traverse"')
    end()
def mark(i):
    if not marks[i]:
        return
    _,x,y=links[i]
    w=max(20,len(marks[i])*12+7)
    group(x,y)
    path(f'M{-w} -9l9 -10H{w-9}l9 10V9l-9 10H{-w+9}l-9 -10Z',ink,gilt,2.7)
    label(0,9,marks[i],23,sun,'sans')
    end()
def exterior(num):
    x,y,t=ext[num]
    group(x,y,a=f'id="room-{num}" data-name="{t}"')
    w=max(93,len(t)*14+9)
    path(f'M{-w} 0l17 -37H{w-17}l17 37l-17 37H{-w+17}Z',deep,gilt,3,a='class="cavity"')
    label(0,-6,num,22,gilt,'sans')
    label(0,24,t,25)
    circle(0,0,1,'transparent',a='data-center=""')
    end()
def legend():
    for x,y,name,col in [(392,956,'旧草径','#eab59e'),(1170,658,'悬钟湾','#ffc460'),(1998,884,'风铃镇','#efdbb1'),(2884,1031,'东闸台','#b4c6ee'),(1214,1306,'埋风井','#b4c899')]:
        group(x,y)
        label(0,0,'  '.join(name),34,col)
        path('M-78 -11H-120L-129 -15L-120 -19M78 -11H120L129 -15L120 -19',s=col,w=2)
        end()
    path('M147 1674H3116',s=gilt,w=2)
    for x,lines in [(430,['金线双向通行，拱起处不换道。','六角框通往区外。小牌标出通行条件。']),
                    (1184,['西梯、东梯需到对应岸放下。','西岸登梯后搭屋过湾，东岸直入晨潮。']),
                    (1987,['篱战须在两道篱低台上划。见米拉并调查后，','可进踏钟场主战。胜后在试鸣台领取技能。']),
                    (2814,['林闩从林缘回廊开，东闩从东引道开。','攀为攀墙，跳为二段跳，钩为钩索。'])]:
        for i,line in enumerate(lines):
            label(x,1722+i*45,line,29,gilt if i else sun,'sans')
def engraving():
    # Arc of the pendulum, engraved faintly behind the cutaway.
    group(1210,953,a='opacity=".32"')
    for i in [315,326,361,378]:
        circle(0,0,i,s=gilt,w=1.7 if i==361 else 1)
    for k in range(90):
        group(r=k*4)
        path('M0 330v25' if k%5==0 else 'M0 344v11',s=gilt,w=2.5)
        end()
    end()
    group(a='opacity=".23"')
    path('M38 1604Q386 1226 754 1473T1416 1491Q2070 1170 2515 1458Q2740 1612 3242 1399V1662H38Z',ink)
    path('M38 1608Q270 1353 531 1401T934 1340Q1070 1286 1422 1450T2174 1361Q2596 1140 2880 1353T3242 1400V1662H38Z',deep)
    end()
    group(a='opacity=".18"')
    # The towers fall away behind the town, tied by slack ringing cords.
    for x,y,z in [(2257,1197,2.45),(2383,1126,2.64),(2490,1157,1.65),(2632,1163,1.47),(1760,1190,1.42),(2028,1210,2.28),(1904,1230,1.33)]:
        group(x,y,z)
        path('M-50 0L-45 -53L-32 -59L-29 -102L-25 -115L-41 -112Q0 -142 0 -176Q7 -142 39 -113H28L36 -63L48 -49L52 0Z',ink)
        path('M-39 -112Q0 -150 0 -176L-17 -116L4 -118L-28 -110L-28 -63L-34 -56L-36 -41L-41 -56L-34 -65L-31 -110Z',dim)
        path('M-15 -96H-10V-85H-15ZM-4 -96H1V-85H-4ZM7 -96H12V-85H7Z',gilt)
        end()
    path('M1742 903Q1909 1043 2045 804Q2180 1015 2393 755Q2572 1082 2724 943M1742 930Q1910 1074 2045 820Q2180 1035 2393 789',s=dim,w=3)
    path('M1609 1299Q1732 1051 2062 1120T2573 1041T3185 835L3227 1346Q2763 1351 2410 1198T1668 1442Z',deep)
    end()
    group(a='opacity=".24"')
    for x,y,z,r in [(158,1648,3.4,-29),(199,1660,2,-26),(225,1610,1.2,-18),
                    (719,1562,1.9,3),(2675,1508,2.6,9),(3038,1593,3.7,-36),(2838,1604,2.4,-35)]:
        group(x,y,z,r)
        path('M0 5Q1 -49 51 -92Q7 -48 0 5M1 -7Q-6 -20 -31 -29Q-5 -27 1 -7M6 -27Q28 -57 50 -50Q22 -44 6 -27',dim)
        for j in range(5):
            group(20+6*j,-59-7*j,1,6*j)
            path('M0 0Q3 -1 18 -7Q17 -3 0 1M2 -3Q0 -16 4 -23Q8 -17 2 -3Z',gilt)
            end()
        end()
    end()
    group(a='opacity=".13"')
    for x,y,z in [(185,955,2.8),(922,1272,1.4),(2995,1454,3.1),(1933,1082,1.2)]:
        flock(x,y,z)
    end()

def draw():
    plan=json.loads((here/'data/plan.json').read_text())
    w,h=3280,1840
    begin(w,h)
    ridge(w,h)
    engraving()
    frame(w,h)
    crest(177,164,1)
    label(575,183,'风 铃 平 原',91)
    label(575,244,'逆 风 的 窗',32,gilt)
    for i in [24,28,18,33,27]+[i for i in range(36) if i not in (24,28,18,33,27)]:
        edge(i)
    for r in plan['rooms']:
        i=int(r['id'][1:])
        x,y=pos[i]
        c={'旧草径':'#eab59e','风铃镇':'#efdbb1','悬钟湾':'#ffc460','东闸台':'#b4c6ee','埋风井':'#b4c899'}[r['zone']]
        if i==3:
            room(x,y,r['name'],r['id'],mainshape,swing,color=c,ty=125)
        else:
            sky='pool' if i in (15,16,17,19,20) else ('steel' if i in (9,12,18,21) else 'dawn')
            room(x,y,r['name'],r['id'],shapes[i],lambda:scene(i),sky,c)
    for num in ext:
        exterior(num)
    for i in range(36):
        mark(i)
    group(255,1033)
    label(0,5,'起 点',30,gilt)
    path('M41 -6H88L69 -17L80 -6L69 5L88 -6',s=gilt,w=3)
    end()
    legend()
    put('</svg>')
    (here/'world.svg').write_text('\n'.join(out)+'\n')
if __name__=='__main__':
    draw()

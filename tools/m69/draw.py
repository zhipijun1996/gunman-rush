"""Draw the V45 survey in layer pixels. Only the vignettes use local coordinates."""
from pathlib import Path
import random
from xml.sax.saxutils import escape

import source

INK = '#112634'
PAPER = '#ffefcc'
COLD = '#a0c9c8'
WARM = '#ffc16f'
# Optical centres and name sizes. The label in a small alcove must clear its mouth.
CAPTIONS = {
    'P01': (16380, 18535, 204), 'P02': (18850, 18745, 194), 'P03': (20970, 17675, 170),
    'P04': (18375, 16490, 205), 'P05': (16025, 16400, 189), 'P06': (16640, 14730, 201),
    'P07': (19130, 14825, 193), 'P08': (21920, 14870, 210), 'P09': (24080, 15065, 183),
    'P10': (15990, 12555, 189), 'P11': (18500, 13110, 195), 'P12': (21090, 12890, 199),
    'P13': (22465, 18291, 147), 'P14': (24240, 17745, 173), 'P15': (22880, 20035, 179),
    'P16': (17880, 20033, 155), 'P17': (18510, 17730, 175), 'P18': (23620, 16565, 151),
    'P19': (19264, 20079, 150), 'P20': (18725, 21166, 151), 'P21': (22025, 16057, 140),
    'P22': (17250, 9935, 197), 'F01': (14024, 16612, 158), 'F08': (14343, 18614, 166),
    'F16': (14110, 14625, 180), 'G01': (26080, 15155, 176), 'G05': (25940, 17880, 176),
    'M01': (22400, 21335, 169), 'Z01': (23550, 13170, 194)
}
SKIES = {
    'day': ('#59969f', '#ffe4ac', '#d77753'), 'sun': ('#e4876a', '#ffe6ad', '#ad4c54'),
    'dusk': ('#535d7e', '#ffc693', '#803d50'), 'mint': ('#59928a', '#e7e5ad', '#406363'),
    'stone': ('#495574', '#a0c5c2', '#44516c'), 'high': ('#35768d', '#b1dedd', '#efa47b'),
    'outer': ('#183543', '#28515c', '#162f40'), 'paper': ('#1f414b', '#112937', '#0b1c2b')
}
PALETTES = 'sun day day day mint sun dusk sun stone high high high stone dusk stone mint dusk dusk mint dusk dusk high'.split()
parts = []
add = parts.append


def path(d, fill, extra=''):
    add(f'<path d="{d}" fill="{fill}" {extra}/>')


def pen(d, color, width, extra=''):
    path(d, 'none', f'stroke="{color}" stroke-width="{width}" {extra}')


def disc(x, y, r, color, extra=''):
    add(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" {extra}/>')


def label(x, y, size, value, fill=PAPER, extra=''):
    add(f'<text x="{x}" y="{y}" font-size="{size}" fill="{fill}" {extra}>{escape(value)}</text>')


def definitions():
    add('<defs>')
    for key, (a,b,c) in SKIES.items():
        add(f'<linearGradient id="air-{key}" x2="0" y2="1"><stop stop-color="{a}"/>'
            f'<stop offset=".62" stop-color="{b}"/><stop offset="1" stop-color="{c}"/></linearGradient>')
    for n,(color,shine) in enumerate(EARS):
        add(f'<g id="ear-{n}">')
        sprig(color,shine)
        end()
    add('</defs>')


def caption(i, name, outer):
    x, y, size = CAPTIONS[i]
    add('<g class="caption" text-anchor="middle" font-weight="bold" stroke-linejoin="round" paint-order="stroke">')
    shade, color = (INK, COLD) if outer else ('#fff1cc', INK)
    block = f'stroke="{shade}" stroke-width="27"'
    label(x, y-14, round(size * 1.28), i, color, block + ' font-family="DejaVu Sans,Arial,sans-serif"')
    label(x, y+size+11, size, name, color, block)
    add('</g>')


def local(x, y, scale=1, angle=0, opacity=1):
    add(f'<g transform="translate({x} {y}) rotate({angle}) scale({scale})" opacity="{opacity}">')


def end():
    add('</g>')


EARS = [(INK, WARM), (INK, '#ec9280'), ('#18323e','#416265'),
        ('#d56660', PAPER), ('#37616d','#82b3ac'), ('#305664','#618780')]


def ears(x, y, scale, color, gleam, angle=0):
    idx = EARS.index((color,gleam))
    add(f'<use xlink:href="#ear-{idx}" transform="translate({x} {y}) rotate({angle}) scale({scale:.3f})"/>')


def sprig(color,gleam):
    path('M-12 50Q0 -520 265 -767Q25 -480 13 50', color)
    path('M0 -110Q-80 -460 -173 -510Q-34 -330 -1 -58M-4 -160Q61 -390 310 -486Q92 -360 -4 -125', color)
    local(189, -677, 1, 37)
    path('M-5 12Q13 -290 48 -425Q21 -258 6 13', color)
    for j in range(7):
        for sign in [-1,1]:
            side = j*4
            local(side,-j*46+sign*11, round(1-.06*j,2), sign*(22-j))
            path('M0 5Q-40 -43 3 -97Q31 -61 0 5',color)
            path('M-7 -23Q-24 -58 5 -100L18 -151L7 -74Z',gleam)
            end()
    end()


def sail(x, y, scale, angle):
    local(x, y, scale, angle)
    for j in range(4):
        local(0, 0, 1, j*90)
        path('M-16 16L-12 -497L14 -496L14 12M5 -475L151 -506L82 -150L0 -117', INK)
        path('M10 -466L137 -489L101 -349L115 -380L74 -162L11 -134', '#bf6242')
        path('M10 -462L128 -483L116 -431L5 -409M8 -381L108 -403L100 -361L7 -335M7 -253L83 -269L70 -181L5 -145', '#ffe2a2')
        pen('M4 -479L5 -127M-12 -462L141 -504M-9 -323L119 -356M-12 -177L88 -195', '#54363b', 9)
        end()
    disc(0,0,60, INK)
    disc(0,0,39, '#af5f34')
    disc(-6,-9,22, WARM)
    end()


def mill(x, y, scale):
    local(x, y, scale)
    path('M-110 0L-173 698L160 701L95 -12L-27 -101Z', '#47313a')
    path('M-106 5L-153 698L-7 698L-10 -49', '#ce784a')
    path('M-154 6Q-91 -40 -27 -184Q28 -80 133 -12L122 26L-154 30', INK)
    path('M-135 -4L-27 -182L-79 -11', '#c16241')
    pen('M-47 103v86M-67 280v100M-193 439h356M-188 467h364', INK, 32)
    pen('M-180 387v72m60 -72v72m69 -72v72m70 -72v72m70 -72v72m60 -72v72', INK, 11)
    sail(0,0,1,32)
    end()


def town(x, y, scale, rng, industrial=False, opacity=1):
    local(x,y,scale,0,opacity)
    for j in range(16):
        h = rng.randrange(145,425)
        u = j*128
        color = rng.choice([INK,'#394051','#77424a'])
        if industrial:
            path(f'M{u} 0v-{h}h32v-220h51v220h60V0',color)
            pen(f'M{u+17} {-h-220}h86m-71 93h55', WARM, 24)
        else:
            path(f'M{u} 0v-{h}l71 -102 81 102V0', color)
            path(f'M{u-16} {-h}l87 -126 99 126 -66 -17 -44 -62 -27 64', '#bb5743')
        pen(f'M{u+35} {-h+37}v53m43 -53v53', '#ffc76c', 20)
    end()


def tower(x, y):
    local(x,y)
    path('M-116 0L-96 -505L-138 -535L-87 -666L-85 -819L-125 -813Q-10 -956 0 -1120Q32 -920 119 -820L92 -823L88 -666L136 -535L106 -529L124 0', INK)
    path('M-96 -32L-76 -510L-35 -510L-56 -45M-77 -841L-6 -1030L-37 -847', '#c8573e')
    path('M-58 -666V-765Q-2 -842 59 -765V-666M-133 -549H129L132 -520H-135', WARM)
    disc(0,-393,73,'#d99853')
    disc(0,-393,54,PAPER)
    pen('M-24 -415L0 -393L12 -435M0 -1037v-152', INK, 11)
    end()


def dial(x, y, scale, color):
    local(x,y,scale)
    for r,w in [(478,23),(423,9),(320,18),(81,12)]:
        disc(0,0,r,'none',f'stroke="{color}" stroke-width="{w}"')
    for j in range(12):
        local(0,0,1,j*30)
        pen('M0 -468v104M-49 -449v28M49 -449v28',color,16)
        path('M-14 -316L0 -87L7 -316',color)
        end()
    path('M-36 26L-235 -222L31 -38L257 -331L33 42L-71 96',color)
    end()


def bell(x,y,scale,angle,top):
    local(x,y,scale,angle)
    pen(f'M0 -147V{top}',INK,17)
    path('M-153 98Q-95 61 -97 -68Q-96 -164 1 -160Q110 -158 102 -51Q99 67 164 90Q28 127 -153 98',INK)
    path('M-114 67Q-73 0 -79 -74Q-76 -141 0 -134Q-35 -66 -14 42M-129 69L108 52L120 69L-120 86','#f1ae56')
    path('M-135 76L-65 53L-75 -78L-94 44M-78 -71Q-63 -131 -15 -133Q-63 -108 -61 -54', PAPER)
    disc(0,102,34,INK)
    pen('M-3 124L6 235',INK,11)
    path('M2 193L32 233L21 421L-21 363L-29 219','#bf4e3a')
    path('M-23 251L28 299L28 322L-22 276',PAPER)
    end()


def crag(x,y,scale):
    local(x,y,scale)
    path('M-135 75L482 836L756 1759L623 1941L718 2472L850 2756L781 2970L1138 3333L1138 3770H-135', '#223848')
    path('M-31 -441L143 -166L207 101L340 177L313 369L387 431L550 811L503 1351L643 1316L705 1525L855 1853H-53', '#223848')
    path('M48 -298L165 85L44 149L187 121L292 194L283 351L178 453L361 435L479 763L216 854L-80 587V-82M100 1121L474 993L471 1345L343 1448L141 1373', '#395667')
    path('M204 102L341 178L330 258L313 199L214 151L86 175M344 438L509 772L346 560L168 508M477 1242L510 1323L632 1304L548 1373L311 1432', '#d59771')
    end()


def picture(room, palette):
    i = room['id']
    x, y, w, h = (int(room[k]) for k in ('x','y','w','h'))
    rng = random.Random(i)
    if palette == 'outer':
        if i == 'Z01':
            dial(23700, 12330, 1.76, '#43707a')
        elif i.startswith('G'):
            town(x+304,y+h,.82,rng,True,.35)
        elif i.startswith('F'):
            for j in range(4):
                ears(x+155+j*275,y+h,.77, '#18323e','#416265',-27+j*12)
        elif i == 'M01':
            crag(21513, 21080, .54)
        return
    local(x,y)
    # Sky ribbons and tails of cloud.
    for j in range(5):
        a,b = rng.randrange(w),rng.randrange(h//2)
        local(a,b,rng.randrange(30,100)*.01,-7,.44)
        path('M-724 50Q-82 4 134 -44L94 -21Q220 -58 423 -53L292 -41L649 -38Q272 -33 48 1L94 -12Z',PAPER)
        end()
    if i in ['P01','P03','P06','P08','P11','P22']:
        u,v = {'P01':(1650,431),'P03':(590,430),'P06':(741,525),'P08':(694,700),'P11':(2143,373),'P22':(2007,313)}[i]
        disc(u,v,309,PAPER,'opacity=".22"')
        disc(u,v,213,'#fff9ce')
    for j in range(2):
        b = round(h*(.55+j*.19))
        d = f'M-20 {b}'
        for u in range(0,w+301,240):
            r = rng.randrange(-180,140)
            d += f'L{u} {b+r}l87 14 23 -17'
        path(d+f'V{h+10}H-20Z', '#45576a' if not j else '#183c4b', f'opacity="{.23+j*.18}"')
    end()
    if i == 'P01':
        pen('M15670 19105l-28 -920',INK,22)
        path('M15642 18205Q15816 18165 16290 18296L16079 18308L16168 18385Q15778 18282 15642 18431','#9c2832')
        path('M15646 18216Q15765 18180 16091 18247Q15740 18217 15646 18261',WARM)
        disc(15641,18187,31,INK)
        bell(15482,18458,.48,7,-790)
    if i == 'P08':
        town(20250,15590,1.25,rng)
        tower(20840,15557)
        town(20320,15691,.87,rng)
    if i == 'P22':
        sail(15890,10260,1.88,27)
    if i == 'P10':
        path('M15390 12156L15623 12386L15837 12290L16167 12305L16353 12495L16136 12690L16098 12726L16061 12953L15947 12968L15778 13401L15613 13423L15426 13723H15390','#445461')
        path('M15417 12162L15636 12366L15953 12340L15648 12444L15412 12258','#c9604d')
        mill(15950,11756,1.04)
        mill(15839,13366,.68)
    if i == 'P21':
        mill(21420,16044,.39)
    if i == 'P12':
        dial(21007,12360,1.1,'#375966')
    if i == 'P11':
        bell(17410,12920,.96,12,-750)
        bell(17830,12734,.69,12,-750)
        bell(19416,12997,.76,21,-750)
    if i == 'P07':
        for k in range(5):
            local(18142+452*k,15174, .9,-8)
            pen('M0 0V-650', INK, 17)
            path('M0 -635Q76 -681 334 -588L222 -587L290 -545Q54 -638 0 -519','#963231')
            end()
    if i in ['P09','P14']:
        town(x+31,y+h-110,.84,rng,True)
    if i in ['P03','P05','P13','P15','P18','P19']:
        crag(x+74 if i=='P03' else x+20,y+236, .73 if i == 'P03' else .55)
    if i == 'P03':
        path('M20446 18443L20790 18311L20770 18580L20635 18714L20605 18990L20300 18990','#395667')
        path('M20770 18580L20812 18412L20793 18599L20635 18714','#d59771')
        for j in range(4):
            local(21036,18554+j*68,.87,-28,.42)
            pen('M-340 228Q-33 26 134 24T653 -109',PAPER,10)
            end()
    # A brush of foreground, tied to the clipped foot of each silhouette.
    base = {'P01':18959,'P02':19125,'P03':19101,'P04':16845,'P05':16770,'P06':15160,
            'P07':15128,'P08':15441,'P09':15581,'P10':13641,'P11':13374,'P12':13366,
            'P13':18930,'P14':18066,'P15':20265,'P16':20258,'P17':17958,'P18':16826,
            'P19':20345,'P20':21392,'P21':16311,'P22':10490}[i]
    for k,color in enumerate(['#8d5453',INK]):
        j = int(i[1:])
        # Follow each horizon from its shaded to its sunlit side.
        y0 = base-34+k*108
        a = (-61,44,135,-143,84)[j%5]
        b = (122,-76,-21,-75,-23)[j%5]
        c = (-65,-129,-179,71,-108)[j%5]
        path(f'M{x} {y0+a} Q{x+w//3} {y0+b} {x+w//2} {y0+b}T{x+w} {y0+c}V{y+h+30}H{x}Z',color,'opacity=".9"')
    if i in ['P01','P02','P04','P05','P06','P07','P11','P16','P17','P20','P22']:
        for k in range(int(w/95)):
            x0 = rng.randrange(x,x+w)
            height = rng.randrange(25,70) if i in ('P01','P05','P06') else rng.randrange(12,42)
            u = 2*(x0-x)/w
            level = b+(a-b)*(1-u)**2 if u <= 1 else b+(c-b)*(u-1)**2
            ears(x0,round(y0+level)+rng.randrange(14,70),height/100,INK,
                 '#ec9280' if k%3 else WARM,rng.randrange(-22,22))
    if i == 'P06':
        for k in range(7):
            ears(15514+k*113,15805-k*9,1.03-.036*k,'#d56660',PAPER,5+k*3)



def render_room(room, palette):
    i = room['id']
    outer = palette == 'outer'
    d = 'M ' + ' L '.join(f'{x} {y}' for x,y in room['outline']) + ' Z'
    add(f'<g id="room-{i}" class="land{" outer" if outer else ""}">')
    add(f'<title>{i} {room["name"]}</title>')
    path(d, f'url(#air-{palette})', f'class="ground" id="shape-{i}"')
    add(f'<clipPath id="mask-{i}"><use xlink:href="#shape-{i}"/></clipPath>')
    add(f'<g clip-path="url(#mask-{i})" pointer-events="none">')
    picture(room, palette)
    pen(d, '#679898' if outer else '#ffdc94', 89, 'stroke-linejoin="round"')
    add('</g>')
    pen(d, INK, 49, 'class="rim" stroke-linejoin="round"')
    caption(i, room['name'], outer)
    add('</g>')


def port(x, y, u, v, kind, legend=False):
    seg = f'x1="{x}" y1="{y}" x2="{u}" y2="{v}"'
    add(f'<line {seg} stroke="#091624" stroke-width="135"/>')
    color = '#ff8c4f' if kind == 'locked' else '#fffee4'
    dash = 'stroke-dasharray="80 80"' if kind == 'found' else ''
    mark = 'legend-sample' if legend else 'seam'
    add(f'<line class="{mark}" {seg} stroke="{color}" stroke-width="79" {dash}/>')
    for a,b in [(x,y),(u,v)]:
        pen(f'M{a-81} {b}h162' if x == u else f'M{a} {b-81}v162', '#091624', 27)
    if not legend:
        add(f'<line class="hit" {seg} stroke="transparent" stroke-width="240"/>')


def margins():
    # Long wind strokes in the paper only. None of these paths indicate exits.
    rng = random.Random('dawn')
    for j in range(5):
        local(12600, 11300+j*67, 1, -9, .6)
        pen('M-150 0C1804 716 4130 -675 6293 47S9890 538 10633 128',
            '#42626a', 10 if j == 0 else 5)
        end()
    for j in range(7):
        local(27700, 18415+j*85, 1, -15, .52)
        pen('M325 -74Q-1322 409 -1734 4T-5173 -87T-8583 273', '#315162', 6)
        end()
    for j in range(6):
        local(12600, 19844+j*74,1,20,.41)
        pen('M-170 0Q2309 -910 3817 -191T6950 45T10892 418','#365866', 10)
        end()
    for _ in range(180):
        a,b = rng.randrange(12700,27500),rng.randrange(9030,22200)
        if a>19200 and b<11700:
            continue
        local(a,b,rng.randrange(28,109)*.01,-16,.38)
        path('M-72 13Q-20 4 18 -23Q21 -4 -72 13', '#8cb1a8')
        end()
    # A pair of wind chimes outlined in aged brass.
    local(13941,10626,2.45,13,.7)
    for r in (353,364):
        disc(0,0,r,'none','stroke="#709396" stroke-width="3"')
    pen('M-327 132Q-83 274 284 137M-339 79Q-65 248 455 29', '#759b99',4)
    for j in [0,90,180,270]:
        local(0,0,1,j)
        path('M-11 359L0 412L11 359L0 331','#f1c577')
        end()
    end()
    bell(13891,10425,2.37,16,-959)
    bell(13258,10923,1.42,19,-1859)
    for j in range(10):
        ears(12480+j*356, 22523, 1.35+j*.126,'#305664','#618780',rng.randrange(-18,23))
    for j in range(5):
        ears(27920-j*221,22420, 3.4-j*.37,'#37616d','#82b3ac', -44+j*8)
    add('<rect x="12753" y="9053" width="14794" height="13194" fill="none" stroke="#729294" stroke-width="9"/>')
    for a,b,j in [(12753,9053,0),(27547,9053,90),(27547,22247,180),(12753,22247,270)]:
        local(a,b,1,j)
        path('M-36 -36L778 -3L85 19L-3 318L-9 792Z','#d0aa6c')
        pen('M21 319Q13 35 391 12','#d0aa6c',10)
        disc(112,101,23, '#d0aa6c')
        end()


def furniture():
    add('<g pointer-events="none">')
    margins()
    label(19500, 9700, 285, 'V45    /    22 房    ·    30 门    ·    7 处区界', COLD)
    label(19450, 10540, 685, '风铃平原', PAPER, 'font-family="Noto Serif CJK SC,serif" font-weight="bold"')
    label(19500, 11020, 188, '同层等比    /    画中风物仅示意', COLD)
    for j,(kind, desc) in enumerate([('open','门本身无锁'),('locked','条件开口'),('found','靠近发现')]):
        x = 24750
        y = 9500+440*j
        port(x, y, x+400, y, kind, legend=True)
        label(x+570,y+72,205,desc)
    label(24900, 10896, 179, '青字标房内动作', '#8defde')
    label(24900, 11200, 179, '暗底标示区外房间', COLD)
    label(24900, 11500, 179, '区外仅标通往平原的门', COLD)
    add('<g stroke="#0b1c2b" stroke-width="40" paint-order="stroke">')
    label(13160, 20560, 212, '跟随视口', COLD)
    label(13160,20950,218,'800 × 450 px')
    add('<rect x="14900" y="20500" width="800" height="450" fill="#223c48" stroke="#f0d998" stroke-width="13"/>')
    pen('M15234 20725h132m-66 -66v132', WARM, 9)
    pen('M13160 21300h2400m-2400 -90v180m800 -180v180m800 -180v180m800 -180v180', PAPER, 23)
    for j,v in enumerate(['0','800','1600','2400 px']):
        label(13160+j*800,21640,171,v,PAPER,'text-anchor="middle"')
    end()
    add('</g>')


def movement_notes():
    # Cyan describes the approach inside one room. Amber here belongs to a gate.
    cyan = '#8defde'
    add('<g class="movement" pointer-events="none" font-weight="bold" '
        'stroke-linejoin="round" paint-order="stroke" stroke="#112634" stroke-width="43">')
    label(16645, 14044, 185, '↑ 需壁攀　↓ 可直接落下', cyan)
    label(20800, 18172, 186, '需壁攀 →', cyan)
    label(16355, 11086, 190, '需钩索', '#ffaf78')
    end()


def generate():
    parts.clear()
    data = source.load()
    add('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
        'viewBox="12600 8900 15100 13500" width="4530" height="4050" '
        'font-family="Noto Sans CJK SC,Microsoft YaHei,PingFang SC,sans-serif">')
    add('<title>风铃平原 · V45 同层等比图</title>')
    definitions()
    add('<rect x="12600" y="8900" width="15100" height="13500" fill="url(#air-paper)"/>')
    furniture()
    for room in data['external']:
        render_room(room, 'outer')
    for room in data['rooms']:
        render_room(room, PALETTES[int(room['id'][1:])-1])
    for door in data['doors']:
        kind = 'found' if door['id'] in ('d009', 'd010') else 'locked' if door['gate'] else 'open'
        add(f'<g id="door-{door["id"]}" class="port {kind}">')
        add(f'<title>{door["id"]}  {door["a"]} ↔ {door["b"]}  {escape(door["gate"])}</title>')
        port(*door['p'][0], *door['p'][1], kind)
        add('</g>')
    movement_notes()
    add('</svg>')
    return '\n'.join(parts) + '\n'


if __name__ == '__main__':
    Path(__file__).with_name('world.svg').write_text(generate(), encoding='utf-8')

"""Fit P04's timber walks, field verge and recessed earth face to the production collision."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageOps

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


def darken(image, factor):
    result=ImageEnhance.Brightness(image).enhance(factor)
    result.putalpha(image.getchannel("A"))
    return result


def field_walks():
    # Native oak and iron from the same plains mill pack that supplies P01's loft
    # and P04's stream crossing. Keep the world scale of the wood grain and joins.
    bent=Image.open(NATIVE/"mill_timber_bent.png").convert("RGBA")
    bent=bent.crop(bent.getbbox())
    elbow=Image.open(NATIVE/"orchard_frame_brace.png").convert("RGBA")
    elbow=elbow.crop(elbow.getbbox())
    shaft=bent.crop((24,110,70,392))
    shoe=bent.crop((0,393,97,448))
    beam=bent.crop((72,50,324,85))

    def pier(panel, axis, top, ground, width):
        # One scarf joint at the natural stock length rather than stretching
        # a short post texture along a four-hundred-unit support.
        stock=resize(shaft,(width,round(shaft.height*width/shaft.width)))
        y=ground-8
        count=0
        while y>top:
            length=min(y-top,stock.height)
            plank=stock if count%2==0 else ImageOps.mirror(stock)
            panel.alpha_composite(plank.crop((0,0,width,length)),(axis-width//2,y-length))
            y-=length
            count+=1
        socket=resize(shoe,(width+14,13))
        panel.alpha_composite(socket,(axis-socket.width//2,ground-socket.height))

    def branch_saddle(panel, axis, top, length, width):
        # A short oak saddle and an iron strap between the walking plank and
        # the bearing branch. The bottom tapers into the branch instead of a
        # stone shoe hanging in the canopy.
        peg=resize(shaft.crop((0,0,shaft.width,round(length*shaft.width/width))),(width,length))
        panel.alpha_composite(peg,(axis-width//2,top))
        ferrule=resize(bent.crop((20,253,72,265)),(width+5,4))
        panel.alpha_composite(ferrule,(axis-(width+5)//2,top+length-7))

    def soffit(panel, x, y, width):
        # The registered collision already renders the walking board.
        panel.alpha_composite(resize(beam,(width,7)),(x,y-2))

    def bracket(panel, x, y, left, size):
        part=resize(elbow,(size,round(size*elbow.height/elbow.width)))
        if left: part=ImageOps.mirror(part)
        panel.alpha_composite(part,(x-part.width if left else x,y))

    road_y=rect("patrol_road")[1]
    relay=rect("turnback_bent")
    upper=rect("relic_overlook")
    low=rect("rail_runup")
    # Each image is a separately replaceable, bottom-centred assembly fitting the
    # original game platforms. The west end is on the existing incline.
    west=Image.new("RGBA",(relay[2],road_y-relay[1]))
    soffit(west,0,relay[3]-1,relay[2])
    profile=ROOM["entities"]["east_bridge_bank"]["properties"]["points"][:4]
    axis=17
    floor=round(np.interp(relay[0]+axis,[v[0] for v in profile],[v[1] for v in profile]))
    pier(west,axis,relay[3],floor-relay[1],11)
    bracket(west,axis,relay[3],False,29)
    branch_saddle(west,115,relay[3],26,10)
    bracket(west,115,relay[3],True,26)
    save(darken(west,.85),"west_field_walk")

    # The upper deck rests between the mature willow and an outside post.
    # The low stile uses the same outside post, with a short foot at either end.
    left=upper[0]
    right=max(upper[0]+upper[2], low[0]+low[2])
    top=upper[1]-27
    east=Image.new("RGBA",(right-left,road_y-top))
    pier(east,upper[0]+123-left,upper[1]+upper[3]-top,road_y-top,14)
    branch_saddle(east,upper[0]+18-left,upper[1]+upper[3]-top,35,11)
    pier(east,low[0]+10-left,low[1]+low[3]-top,road_y-top,9)
    for floor in (upper,low):
        x,y,w,h=floor
        soffit(east,x-left,y+h-top-1,w)
        for axis,flip in [((upper[0]+18 if floor==upper else low[0]+10),False),(upper[0]+123,True)]:
            bracket(east,axis-left,y+h-top,flip,28 if floor==upper else 20)
    # Low beam projects a short distance beyond the old posts over the east verge.
    pier(east,right-left-15,low[1]+low[3]-top,road_y-top,8)
    fence=Image.open(NATIVE/"orchard_fence.png").convert("RGBA")
    fence=fence.crop(fence.getbbox())
    # Keep just the timber gate peg and the little split cross-rail; the field moss
    # and orchard floor of the source belong at ground level.
    end=resize(fence.crop((42,1,125,52)),(48,29))
    east.alpha_composite(end,(8,1))
    save(darken(east,.84),"upper_road_posts")


def windbreak():
    # This native sheet contains two disjoint painted silhouettes. Flood the tree
    # component, retaining antialiasing without carrying the adjacent shelter.
    art=Image.open(ROOT/"assets/visual_development/p1_environment/shelter_tree.png").convert("RGBA")
    alpha=art.getchannel("A")
    islands=alpha.point(lambda v:255 if v>=35 else 0)
    ImageDraw.floodfill(islands,(1090,690),127)
    mask=Image.fromarray(np.where(np.asarray(islands)==127,np.asarray(alpha),0).astype('uint8'))
    art.putalpha(mask)
    art=art.crop(art.getbbox())
    # The tree is the common bearing: one fork touches the west relay,
    # the other climbs to the left end of the gear platform.
    tree=ImageOps.mirror(resize(art,(566,round(566*art.height/art.width))))
    colour=ImageEnhance.Color(tree.convert("RGB")).enhance(.58)
    colour=Image.blend(ImageEnhance.Brightness(colour).enhance(.70),Image.new("RGB",tree.size,"#807d66"),.13)
    colour.putalpha(tree.getchannel("A").point(lambda a:0 if a<27 else a))
    save(colour,"road_willow")


def verge():
    # A single native waist-low field fence and a ground-hugging clump tie the
    # footings to the roadside. Neither supplies a floating grass platform.
    spr=Image.new("RGBA",(173,42))
    fence=Image.open(NATIVE/"orchard_fence.png").convert("RGBA")
    fence=fence.crop(fence.getbbox())
    fence=resize(fence,(88,41))
    spr.alpha_composite(darken(fence,.84),(78,1))
    grass=Image.open(ROOT/"art/world-art-v2/assets/pixel/v2/windchime_plains_near_v2.png").convert("RGBA")
    grass=grass.crop(grass.getbbox())
    spr.alpha_composite(darken(resize(grass,(84,24)),.76),(0,18))
    save(spr,"field_verge")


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
    # Recessed, softly reflected light along the west wall. Its route widens
    # and loses energy with depth. This separates the native stair caps at
    # x500 and x545 without lighting the deep shaft along the opposite wall.
    depth=np.maximum(yy-59,0)
    bounce=(.15*np.exp(-depth/440)*np.exp(-((xx-(64+.255*depth))/(23+.045*depth))**2)
            *np.clip((yy-46)/32,0,1)*np.clip((332-yy)/40,0,1))
    intensity=(daylight+cold_glint+bounce)[:,:,None]
    rgb=shadow + (sample-shadow)*intensity + np.clip((sample-46)*.035,-1.1,2.5)
    face=Image.fromarray(np.uint8(np.clip(rgb,0,255))).convert("RGBA")
    # Fading the ragged edge into daylight avoids a vertical rectangular wallpaper seam.
    margin=15+8*np.sin(yy/19)+12*np.exp(-((yy-74)/30)**2)
    alpha=np.clip((xx-margin)/18,0,1)*255
    face.putalpha(Image.fromarray(alpha.astype("uint8")))
    save(face,"buried_track")


def chime():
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
    field_walks()
    windbreak()
    verge()
    earth()
    chime()
    crossing()
    middle_distance()

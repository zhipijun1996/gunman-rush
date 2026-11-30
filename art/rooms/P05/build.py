"""Build the P05 parallax coppice and native field marker from their masters."""
from pathlib import Path

import math
import numpy as np
from PIL import Image, ImageOps

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUT = ROOT / "production/assets/scenery/p05"


def coppice():
    source = Image.open(HERE / "coppice_master.webp").convert("RGBA")
    native = source.resize((1320, 440), Image.Resampling.LANCZOS)
    alpha = native.getchannel("A")
    native = Image.blend(native, Image.new("RGBA", native.size, "#b8b7a5"), .17)
    native.putalpha(alpha)
    # The camera can descend another half-screen when walking into the lower wood.
    # Continue the nearest turf below its existing opaque edge so the sky never
    # cuts through the foot of the distant hillside.
    landscape = Image.new("RGBA", (1320, 700))
    landscape.paste(native, (0, 0))
    underside = ImageOps.flip(native.crop((0, 280, 1320, 440))).resize((1320, 260))
    landscape.paste(underside, (0, 440))
    landscape.save(OUT / "wood_edge.webp", lossless=True, method=4)


def lower_wood():
    """The clearing's tree line bends into the western cut, below the real headland."""
    scene = ROOT / "production/assets/scenery/forest"
    inner = Image.open(scene / "hollow.webp").convert("RGBA").resize((410,231), Image.Resampling.LANCZOS)
    colour = np.array(inner)
    x = np.arange(inner.width)[None, :]
    y = np.arange(inner.height)[:, None]
    # The right end tapers into the outdoor glade, along the crowns rather
    # than creating a doorway or a cut vertical image border.
    edge = 382 - .26*(231-y) + 8*np.sin(y/28)
    fade = np.clip((edge-x)/105,0,1)
    colour[..., 3] = np.rint(245 * fade)
    Image.fromarray(colour).save(OUT / "western_underwood.webp", lossless=True, method=4)

    pods = np.array(Image.open(scene / "thorn_forest_v2_seed_pods.png").convert("RGBA"))
    # Only the luminous seed coats take on the cool flank light of the wood;
    # their bark and moss keep the forest palette shared with the other side.
    red, green, blue = (pods[...,i].astype(float) for i in range(3))
    light = np.clip((red-green+6)/38,0,1)*np.clip((green-blue-34)/45,0,1)
    pods[...,0] = (red*(1-.54*light)).astype(np.uint8)
    pods[...,1] = np.minimum(255,green*(1+.16*light)).astype(np.uint8)
    pods[...,2] = np.minimum(255,blue+100*light).astype(np.uint8)
    Image.fromarray(pods).save(OUT / "seed_light.png", optimize=True)


def pocket():
    earth = Image.open(ROOT / "production/assets/scenery/p20/silt_inner_wall.webp").convert("RGB")
    earth = earth.crop((77,152,326,400))
    tex = np.array(earth.convert("RGBA"))
    x = np.arange(earth.width)[None, :]
    y = np.arange(earth.height)[:, None]
    # Stationary earth at the back of the undercut. The west-facing cheek
    # feathers into daylight while the remaining edges overlap collision.
    edge = 12 + .13*y + 6*np.sin(y/24)
    tex[...,3] = np.rint(255*np.clip((x-edge)/58,0,1))
    Image.fromarray(tex).save(OUT / "marker_bank.webp",lossless=True,method=4)


def receiver_root():
    """Wrap the registered forest bark around the F01 contact polygon."""
    raw = Image.open(ROOT / "art/rooms/thorn_forest/branch_construction_source.webp").convert("RGBA")
    bark = np.array(raw.crop((145,386,562,1002)))
    r,g,b = (bark[...,c].astype(float) for c in range(3))
    bark[...,3] = np.where((r>125)&(b>105)&(r-g>65)&(b-g>65),0,bark[...,3])
    ys,xs = np.where(bark[...,3]>128)
    bark = bark[ys.min():ys.max()+1,xs.min():xs.max()+1]
    # Canvas origin in F01 is (278,395). These two tops are the real walk and
    # last climbing grip. On the right the bark terminates *inside* x708.
    y,x = np.mgrid[395:826,278:738]
    depth = np.clip((y-405)/371,0,1)
    left = 498 - 173*depth**1.8 + 12*np.sin(depth*4.2)
    span = 718-left
    u = (x-left)/span
    v = (y-393)/421
    yy = np.clip(np.rint(v*(bark.shape[0]-1)),0,bark.shape[0]-1).astype(int)
    xx = np.clip(np.rint(u*(bark.shape[1]-1)),0,bark.shape[1]-1).astype(int)
    tex = bark[yy,xx].copy()
    outside = (u<0)|(u>1)
    top = np.where(x<669,419,397)
    contact = np.minimum(y-top,707-x)
    grain = np.sin((y+x*.16)/12.0)*6 + np.sin(y/33)*7
    mask = np.clip((x-left+grain)/69,0,1)*np.clip((contact-3)/11,0,1)
    mask *= np.clip((819-y+10*np.sin(x/27))/57,0,1)
    mask[outside] = 0
    tex[...,3] = (mask*tex[...,3]).astype(np.uint8)
    # Keep the shaded flank quiet; grazed golden moss faces the outside path.
    lit = np.clip((x-left)/span,0,1)
    shade = (.59 + .33*lit)[...,None]
    tex[...,:3] = np.minimum(255,tex[...,:3].astype(float)*shade + np.array([6,8,10])).astype(np.uint8)
    face = Image.fromarray(tex)
    # A low buttress curls into the soil on the other side of the collision
    # corner. All its visible pixels are below the real forecourt floor.
    roots = ImageOps.mirror(Image.open(ROOT/"production/assets/scenery/forest/leaning_root.png").convert("RGBA"))
    roots = roots.resize((128,82),Image.Resampling.LANCZOS)
    foot = Image.new("RGBA",(582,431))
    foot.alpha_composite(face,(0,0))
    contact_roots = Image.new("RGBA",foot.size)
    contact_roots.alpha_composite(roots,(380,317))
    pix=np.array(contact_roots)
    fy,fx=np.mgrid[395:826,278:860]
    contact_depth=fy-np.where(fx<708,np.where(fx<669,419,397),764)
    fade=np.clip((contact_depth-3)/8,0,1)*np.clip((801-fy)/21,0,1)
    pix[...,3]=(pix[...,3]*fade).astype(np.uint8)
    foot.alpha_composite(Image.fromarray(pix))
    foot.save(OUT/"root_face.png",optimize=True)


def ridge_walk():
    timber = Image.open(ROOT / "production/assets/scenery/plains_trail/mill_timber_bent.png").convert("RGBA")
    # Width 164, world x481..645. Its sole y165..171 engages the actual y155
    # beam; both feet enter the y342 grass shelf. A second raked leg carries
    # the end towards the east and leaves the open route visible between legs.
    panel = Image.new("RGBA",(164,178))
    shaft = timber.crop((160,41,183,191))
    def oak(top,foot,width,shade):
        length = round(math.dist(top,foot))
        member = shaft.resize((width,length),Image.Resampling.NEAREST)
        px = np.array(member)
        px[...,:3] = (px[...,:3]*shade).astype(np.uint8)
        # Rotate about the midpoint so both saw cuts meet the prescribed seats.
        angle = math.degrees(math.atan2(foot[0]-top[0],foot[1]-top[1]))
        member = Image.fromarray(px).rotate(angle,Image.Resampling.NEAREST,expand=True)
        x = round((top[0]+foot[0]-member.width)*.5)
        y = round((top[1]+foot[1]-member.height)*.5)
        panel.alpha_composite(member,(x,y))

    oak((78,3),(103,177),11,.76)
    oak((115,4),(62,71),9,.87)
    oak((31,4),(60,43),8,.83)
    oak((60,3),(56,178),15,.87)
    sole = timber.crop((37,21,153,37)).resize((127,7),Image.Resampling.NEAREST)
    panel.alpha_composite(sole,(14,0))
    shoe = timber.crop((148,183,194,217)).resize((25,16),Image.Resampling.NEAREST)
    panel.alpha_composite(shoe,(44,162))
    panel.save(OUT / "ridge_pier.png",optimize=True)

    # One half of the native bent, with the diagonal tenoned into its post.
    # The tie and walking surface are already rendered by platform.beam.
    stay = timber.crop((108,36,185,147)).resize((46,67),Image.Resampling.NEAREST)
    stay.save(OUT / "upper_stay.png",optimize=True)


def field_marker():
    kit = ROOT / "art/world-art-v2/assets/pixel/v2"
    marker = Image.open(kit / "windchime_plains_v2_bell_wheel.png").convert("RGBA")
    marker.save(OUT / "ridge_chime.png", optimize=True)
    stone = Image.open(kit / "windchime_plains_v2_road_marker.png").convert("RGBA")
    stone.save(OUT / "road_stone.png",optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    coppice()
    field_marker()
    lower_wood()
    pocket()
    receiver_root()
    ridge_walk()

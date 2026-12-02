"""Bake the ridge's recessed limestone strata and the freight lock's masonry from native plates."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps
import numpy as np
root=Path(__file__).resolve().parents[3]/"production/assets"
scenery=root/"scenery"
rock=Image.open(root/"plains_v8/painted_limestone_material.png").convert("RGB")
cave=Image.open(scenery/"mushroom_caverns/entrance.webp").convert("RGB")

def layer(size,rect,mirror,brightness,tone):
    src=rock.crop(rect)
    if mirror: src=ImageOps.mirror(src)
    src=src.resize(size,Image.Resampling.LANCZOS)
    value=np.asarray(src,dtype=np.float32)
    luma=value[:,:,0]*.28+value[:,:,1]*.52+value[:,:,2]*.20
    return np.clip(np.array(tone)+luma[:,:,None]*brightness+(value-luma[:,:,None])*.08,0,255)

def stone_wall(id,path,w,h,mine):
    # Draw at half world density. Subordinate rock faces suit the middle distance.
    x,y=np.meshgrid(np.arange(w),np.arange(h))
    deep=y/h
    # Bedding changes direction at two faults. Breaks in the seams reveal deeper rock.
    fault=x + np.maximum(0,y-h*.47)*.20 + 10*np.sin(y*.038)
    seam1=h*.18+fault*.16+6*np.sin(x*.027)
    seam2=h*.64-fault*.18+12*np.sin(x*.013)
    facets=[layer((w,h),(40,160,1530,992),False,.20,[31,43,43]),layer((w,h),(145,85,1210,1005),True,.14,[27,38,43]),layer((w,h),(584,191,1480,1004),False,.13,[24,34,39])]
    face=np.where((y<seam1)[:,:,None],facets[0],np.where((y<seam2)[:,:,None],facets[1],facets[2]))
    seam=np.maximum(np.exp(-abs(y-seam1)/3),np.exp(-abs(y-seam2)/4));face*=1-.17*seam[:,:,None]
    left=(1-np.clip(x/w,0,1))*.20
    # Cool reflected light on the low mouth; daylight rakes the upper diagonal only.
    sky=np.clip(1-deep,0,1)**2
    face+=sky[:,:,None]*np.array([15,13,8])+left[:,:,None]*np.array([6,7,8])
    distant=np.asarray(cave.resize((w,h),Image.Resampling.LANCZOS),dtype=np.float32)
    blend=np.clip((deep-.62)*2.3,0,.53)*(1-np.clip(np.abs(x/w-.55)*2,0,1))
    face=face*(1-blend[:,:,None])+distant*blend[:,:,None]
    plate=Image.fromarray(np.uint8(face),"RGB").convert("RGBA")
    if mine:
        # This plate hangs behind the actual freight shaft. Near its head the
        # eroded, irregular margin blends continuously into the P03 horizon.
        edge=45+20*np.sin(x*.010)+48*np.cos(x*.025)
        alpha=(np.clip((y-edge)/92,0,1)*255).astype('uint8')
        plate.putalpha(Image.fromarray(alpha))
    plate.resize((2*w,2*h),Image.Resampling.NEAREST).save(scenery/id/path,"WEBP",lossless=True,method=6)
stone_wall("p13","quarry_backcut.webp",500,710,True)
stone_wall("p15","limestone_gallery.webp",660,375,False)

# The original P17 bridge uses the same masonry and feed pipe as this yard.
# Isolate a single 1:1 stone bay. The actual opening shows the city's distant
# floor; grass is visible around both independent piers.
source=Image.open(scenery/"p17/flood_arch.webp").convert("RGBA")
bay=source.crop((452,63,1033,648))
mask=Image.new("L",bay.size); pen=ImageDraw.Draw(mask)
pen.polygon([(25,584),(25,278),(2,278),(2,258),(24,257),(27,200),(61,145),(150,81),(219,40),(299,32),(363,53),(408,91),(486,112),(540,172),(561,236),(580,237),(580,276),(555,281),(555,584)],fill=255)
# Impost corners and the center opening are the same outlines as the source.
opening=[(167,516),(167,276),(154,276),(154,271),(161,248),(169,227),(182,204),(199,184),(217,171),(241,160),(262,155),(288,154),(316,157),(340,165),(361,176),(380,192),(401,218),(416,248),(421,275),(411,275),(411,516)]
pen.polygon(opening,fill=0)
bay.putalpha(mask)
bay.save(scenery/"p14/freight_arch.webp","WEBP",lossless=True,method=6)

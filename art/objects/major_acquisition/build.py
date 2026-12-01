"""Bake the two grounded courier keyframes, four ability pictures and acquisition cadence."""
from pathlib import Path
import json
import wave

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
OUTPUT = HERE.parents[2] / "production/assets/world_interactions/major_acquisition"


def clean(image):
    image = image.convert("RGBA")
    image.putalpha(image.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    return image


def pose_sheet():
    source = clean(Image.open(HERE / "courier_poses.webp"))
    sheet = Image.new("RGBA", (160, 80))
    # Both feet use the same 0.086 source-to-world scale. Each pivot is the
    # midpoint of the boots instead of the bounding box that includes the scarf.
    for frame, (box, foot_x) in enumerate([((208,145,786,676),586),((1239,156,1865,676),1670)]):
        pose = source.crop(box)
        pose = clean(pose.resize((round(pose.width*.086),round(pose.height*.086)),Image.Resampling.LANCZOS))
        sheet.alpha_composite(pose,(80*frame+44-round((foot_x-box[0])*.086),68-pose.height))
    sheet.save(OUTPUT / "raise.png", optimize=True)


def ability_sheet():
    source = clean(Image.open(HERE / "ability_icons.webp"))
    sheet = Image.new("RGBA",(144,36))
    # W: climbing claws. H: grappling hook. D: double-jump boot. Q: recoil ward.
    for frame, box in enumerate([(70,24,618,600),(748,15,1197,593),(32,678,594,1172),(711,638,1188,1195)]):
        icon=source.crop(box)
        icon.thumbnail((32,32),Image.Resampling.LANCZOS)
        sheet.alpha_composite(clean(icon),(36*frame+(36-icon.width)//2,(36-icon.height)//2))
    sheet.save(OUTPUT / "ability_relics.png",optimize=True)


def collection_sheet():
    # Each row contains one set of related finds. Temple cores and the bandage
    # were exploratory sketches on the third master and are never exported.
    sheet = Image.new("RGBA", (9 * 36, 3 * 36))
    for row, (name, slots) in enumerate([
        ("workshop", list(range(9))),
        ("quests", list(range(9))),
        ("keepsakes", [0, 1, 2, 8]),
    ]):
        source = clean(Image.open(HERE / (name + ".webp")))
        for column, slot in enumerate(slots):
            x, y = slot % 3, slot // 3
            box = (round(x * source.width / 3), round(y * source.height / 3),
                   round((x + 1) * source.width / 3), round((y + 1) * source.height / 3))
            if name == "workshop":
                # The spindle crosses the nominal grid line on this wide master.
                box = [(283,22,676,224), (876,59,1277,207), (1571,11,1804,240),
                       (264,257,701,485), (848,296,1299,424), (1482,259,1908,483),
                       (226,487,740,711), (862,532,1286,686), (1459,515,1905,692)][slot]
            icon = source.crop(box)
            icon = icon.crop(icon.getbbox())
            icon.thumbnail((32, 32), Image.Resampling.LANCZOS)
            sheet.alpha_composite(clean(icon), (36 * column + (36 - icon.width) // 2,
                                                36 * row + (36 - icon.height) // 2))
    sheet.save(OUTPUT / "collection_items.png", optimize=True)


def visible_bounds():
    """Record the ink in each original source region so even thin items touch a palm."""
    production = HERE.parents[2] / "production"
    bounds = {}

    def add(path, regions=None):
        image = Image.open(path).convert("RGBA")
        rows = {}
        for region in regions or [(0, 0, image.width, image.height)]:
            x, y, w, h = region
            alpha = image.crop((x, y, x+w, y+h)).getchannel("A")
            box = alpha.point(lambda a: 255 if a >= 96 else 0).getbbox()
            if box is None:
                continue
            x0, y0, x1, y1 = box
            rows[",".join(str(v) for v in region)] = [x+x0, y+y0, x1-x0, y1-y0]
        bounds["res://" + path.relative_to(production).as_posix()] = rows

    for icon in sorted((production / "assets/equipment/icons").glob("*.png")):
        add(icon)
    for name, cols, rows in [("ability_relics", 4, 1), ("collection_items", 9, 3)]:
        add(OUTPUT / (name + ".png"), [(36*x,36*y,36,36) for y in range(rows) for x in range(cols)])
    weapons = production / "assets/actor_actions"
    catalog = json.loads((weapons / "weapon_catalog.json").read_text())
    add(weapons / "weapon_families.png", catalog["regions"])
    add(weapons / "machine_gun.png")
    add(production / "assets/plains_v3/hero/weapon.png", [(292,218,1040,601)])
    add(production / "assets/plains_refresh/objects.png", [(482,140,304,468)])
    (OUTPUT / "visible_bounds.json").write_text(json.dumps(bounds, ensure_ascii=False, sort_keys=True, indent=2) + "\n")


def fanfare():
    # Four hammer strikes, answered by a sustained resolving sixth. Keep all
    # fundamentals in the useful range of a small phone speaker.
    rate=44100
    seconds=1.64
    time=np.arange(round(rate*seconds))/rate
    mix=np.zeros(len(time))
    for onset,midi,level,decay in [(0,62,.54,.24),(.13,69,.53,.22),(.26,73,.60,.24),(.43,78,.78,.36),(.57,81,.48,.36),(.63,74,.39,.49),(.63,78,.33,.46),(.63,81,.24,.48)]:
        t=np.maximum(0,time-onset)
        note=440*2**((midi-69)/12)
        attack=(1-np.exp(-t/.007))*(time>=onset)
        for multiple,weight,tail in [(1,1,1),(2.003,.35,.61),(3.01,.12,.42),(4.18,.15,.20)]:
            mix+=level*weight*attack*np.exp(-t/(decay*tail))*np.sin(2*np.pi*note*multiple*t)
    mix*=np.clip((seconds-time)/.12,0,1)
    mix*=.83/np.max(np.abs(mix))
    with wave.open(str(OUTPUT/"field_fanfare.wav"),"wb") as sound:
        sound.setparams((1,2,rate,0,"NONE","not compressed"))
        sound.writeframes((32767*mix).astype("<i2").tobytes())


if __name__=="__main__":
    OUTPUT.mkdir(parents=True,exist_ok=True)
    pose_sheet()
    ability_sheet()
    collection_sheet()
    visible_bounds()
    fanfare()

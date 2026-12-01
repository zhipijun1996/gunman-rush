"""Combine the four unmodified, equally framed culvert observations for mobile review."""
import argparse
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def build(directory):
    font_file = subprocess.check_output(
        ["fc-match", "-f", "%{file}", "Noto Sans CJK SC"], text=True
    )
    font = ImageFont.truetype(font_file, 27)
    sheet = Image.new("RGB", (1304,1040), "#1d241e")
    draw = ImageDraw.Draw(sheet)
    states = [
        ("closed", "桥上石肩 · 草岸遮住井道"),
        ("open", "走进草丛 · 显出木道和石阶"),
        ("return", "从 P17 跳回 · 草内看清踏面"),
        ("closed-again", "离开草口 · 草岸重新闭合"),
    ]
    for index, (state, caption) in enumerate(states):
        with Image.open(directory/f"P04.grass-{state}.png") as frame:
            if frame.size != (1280,720):
                raise ValueError(f"{state} needs a 1280×720 gameplay frame")
            # The same screen pixels in every view keep avatar, ground and well proportional.
            crop = frame.convert("RGB").crop((190,78,830,542))
        x, y = 8 + index%2*648, 8 + index//2*516
        draw.text((x+5,y), caption, font=font, fill="#f3ebd8")
        sheet.paste(crop, (x,y+43))
    sheet.save(directory/"P04-cover-compare.jpg", quality=90, optimize=True)


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("directory", type=Path)
    build(args.parse_args().directory)

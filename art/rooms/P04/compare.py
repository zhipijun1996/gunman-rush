"""Combine the four unmodified production-camera culvert observations for mobile review."""
import argparse
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


def build(directory):
    font_file = subprocess.check_output(
        ["fc-match", "-f", "%{file}", "Noto Sans CJK SC"], text=True
    )
    font = ImageFont.truetype(font_file, 27)
    sheet = Image.new("RGB", (1304,840), "#1d241e")
    draw = ImageDraw.Draw(sheet)
    states = [
        ("closed", "从桥下看草岸"),
        ("opening", "走近时草叶开始让开"),
        ("inside", "井内踏在东岸砾土上"),
        ("return-sill", "从 P17 跳回西侧井肩"),
    ]
    for index, (state, caption) in enumerate(states):
        with Image.open(directory/f"P04.player-{state}.png") as frame:
            if frame.size != (1280,720):
                raise ValueError(f"{state} needs a 1280×720 gameplay frame")
            # Preserve the complete viewport and the surface under the actor.
            crop = frame.convert("RGB").resize((640,360), Image.Resampling.LANCZOS)
        x, y = 8 + index%2*648, 8 + index//2*416
        draw.text((x+5,y), caption, font=font, fill="#f3ebd8")
        sheet.paste(crop, (x,y+43))
    sheet.save(directory/"P04-cover-compare.jpg", quality=90, optimize=True)


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("directory", type=Path)
    build(args.parse_args().directory)

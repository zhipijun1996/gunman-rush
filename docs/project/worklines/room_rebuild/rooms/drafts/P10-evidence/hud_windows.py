"""Compare complete door-guard warnings in two real approach logs per revision."""
from itertools import groupby
from math import hypot
from pathlib import Path
import re

DIRECTORY = Path(__file__).resolve().parent
FRAME = re.compile(
    r"HUD_BIRD (\d+) telegraph ([01]) \(([-.\d]+), ([-.\d]+)\) "
    r"\(([-.\d]+), ([-.\d]+)\) ([-.\d]+)"
)


def door_warning(path, from_p06):
    rows = []
    at_gate = not from_p06
    for line in path.read_text().splitlines():
        if "CONTACT arrive inside the door guard's reach" in line:
            at_gate = True
        match = FRAME.fullmatch(line)
        if match and at_gate:
            frame, overlap, x, y, cx, cy, radius = match.groups()
            margin = hypot(float(x) - float(cx), float(y) - float(cy)) - float(radius)
            rows.append((int(frame), int(overlap), margin))
    for _, run in groupby(enumerate(rows), key=lambda entry: entry[1][0] - entry[0]):
        window = [sample for _, sample in run]
        if len(window) >= 2:
            return window
    raise ValueError(f"no door warning in {path}")


if __name__ == "__main__":
    print("revision  entry    frames   center_in_button    nearest_center_to_button_edge")
    for revision, forward, reverse in [
        ("89db9e94", "previous-gate-hud.log", "previous-return-hud.log"),
        ("90d9e92d", "gate-wait.log", "hud-return.log"),
    ]:
        for entry, filename in [("P06", forward), ("P11", reverse)]:
            window = door_warning(DIRECTORY / filename, entry == "P06")
            frames = f"{window[0][0]}–{window[-1][0]}"
            overlaps = sum(point[1] for point in window)
            margin = min(point[2] for point in window)
            print(f"{revision}  {entry}     {frames}  {overlaps:>2}/{len(window):<2}                {margin:>8.2f} logical px")

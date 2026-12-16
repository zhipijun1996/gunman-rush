"""Check live pilot traces from run.sh check or film. No judgement of fun."""
import argparse
import csv
import json
import math
from pathlib import Path

EXITS = {"forward": 2, "chase": 1, "fall": 1, "wall": 3, "hook": 4}


def check_surfaces(layout):
    """Y points down. Only the outward, upward-facing edges can support the actor."""
    # solid and oneway are axis-aligned boxes. The bridge is a separate polygon.
    a, b = layout["bridge"]
    if a[1] != b[1]:
        raise ValueError(f"sloped bridge {a} -> {b}")
    for index, polygon in enumerate(layout["poly"]):
        edges = list(zip(polygon, polygon[1:] + polygon[:1]))
        area = sum(x * v - u * y for (x, y), (u, v) in edges)
        if not area:
            raise ValueError(f"degenerate polygon {index}")
        for (x, y), (u, v) in edges:
            if (u - x) * area > 0 and y != v:
                raise ValueError(f"sloped top on poly {index}: {x},{y} -> {u},{v}")


def verify(path, route):
    with path.open(encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))

    def require(ok, message):
        if not ok:
            raise ValueError(f"{route}: {message}")

    require(rows, "missing ticks")
    for tick, row in enumerate(rows):
        require(int(row["tick"]) == tick, f"discontinuity at {tick}")
        require(int(row["exit"]) == (EXITS[route] if tick == len(rows) - 1 else 0),
                f"unexpected exit at {tick}")
        x, y, cx, cy = (float(row[k]) for k in ("x", "y", "cx", "cy"))
        require(all(map(math.isfinite, (x, y, cx, cy))), f"invalid sample {tick}")
        require(399.9 <= cx <= 2550.1 and 224.9 <= cy <= 1475.1, f"camera outside room at {tick}")
        if not int(row["exit"]):
            require(abs(x - cx) <= 400.1 and abs(y - cy) <= 225.1, f"off screen at {tick}")

    def events(key):
        return {r[key] for r in rows}

    end = rows[-1]
    if route in ("forward", "chase", "fall"):
        require(events("traversal") == {"free"}, "unexpected ability")
    if route == "forward":
        require(end["bridge"] == end["R"] == end["L"] == "0", "unintended shell activation")
    if route in ("chase", "wall", "fall"):
        require(events("bridge") == set("0123"), "missing bridge phase")
    if route == "chase":
        require(end["big"] == "2" and end["R"] == end["L"] == "5", "incomplete exchange")
    elif route == "fall":
        # After the bridge breaks, land on both ledges in order, then return to the bridgehead.
        landings = iter((float(r["x"]), float(r["y"])) for r in rows
                        if r["bridge"] == "3" and r["grounded"] == "1")
        for x0, x1, y0, y1 in [(1720, 1850, 1330, 1340), (1830, 1960, 1170, 1180),
                               (1606, 1728, 984, 988)]:
            require(any(x0 <= x <= x1 and y0 <= y <= y1 for x, y in landings),
                    f"missed recovery near {x0},{y0}")
    elif route == "wall":
        require("wall" in events("accepted_jump"), "climb did not use wall")
        # A succession of wall kicks on the same wall must not keep reversing the look-ahead.
        first = next(i for i, r in enumerate(rows) if r["traversal"].startswith("wall"))
        positions = [float(r["cx"]) for r in rows[first:]]
        travel = sum(abs(b - a) for a, b in zip(positions, positions[1:]))
        require(travel - abs(positions[-1] - positions[0]) < 0.1, "sideways wobble on wall kicks")
    elif route == "hook":
        require("hook_pull" in events("traversal"), "latch bypass")
    print(f"{route}: {len(rows)} ticks, exit {end['exit']}, pickups {end['small']} + {end['big']}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", nargs="?", type=Path, default=Path("build/space2/evidence"))
    parser.add_argument("--geometry-only", action="store_true")
    args = parser.parse_args()
    check_surfaces(json.loads(Path(__file__).with_name("layout.json").read_text()))
    print("OK: horizontal polygon tops and bridge")
    if args.geometry_only:
        raise SystemExit(0)
    for case in EXITS:
        verify(args.folder / f"{case}.csv", case)

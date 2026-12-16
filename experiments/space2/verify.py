"""Check live pilot traces from run.sh check or film. No judgement of fun."""
import argparse
import csv
import json
import math
from pathlib import Path

EXITS = {"forward": 2, "chase": 2, "left": 2, "fall": 1, "wall": 3, "hook": 4, "rescue": 1}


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


def check_ferry(rows, rescued=False):
    """Follow real contacts all the way to the nest, independently of the saved flag."""
    layout = json.loads(Path(__file__).with_name("layout.json").read_text())["ferry"]
    x, y, width, _ = layout["nest"]
    bottom = layout["deck"][1]
    top = layout["top"]
    boarded = arrived = delivered = settled = False
    for r in rows:
        phase = r["ferry"]
        deck = float(r["deck_y"])
        on_board = r["riding"] == "1"
        saved = r["saved"] == "1"
        if not top - 0.1 <= deck <= bottom + 0.1:
            raise ValueError(f"carrier outside travel range: {deck}")
        if r["L"] != "2" or r["R"] != "2":
            if phase != "bound" or saved or on_board:
                raise ValueError("carrier activated without both winds")
        if phase in ("ready", "returning"):
            boarded = arrived = False
        if phase == "rising" and on_board and deck > bottom - 30:
            boarded = True
        if phase == "high" and abs(deck - top) < 1 and boarded:
            arrived = True
        if saved and not delivered:
            if not (arrived and phase == "joining" and not on_board and r["grounded"] == "1"
                    and x - 12 <= float(r["x"]) <= x + width + 12 and abs(float(r["y"]) - (y - 18)) < 1):
                raise ValueError(f"delivery without a ride and nest landing at {r['tick']}")
            delivered = True
        if delivered and not saved:
            raise ValueError("lost delivery state on return")
        if phase == "home" and delivered:
            settled = True
    if delivered != rescued or settled != rescued:
        raise ValueError("unexpected reunion outcome")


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

    check_ferry(rows, rescued=route == "rescue")
    end = rows[-1]
    if route in ("forward", "chase", "fall", "left", "rescue"):
        require(events("traversal") == {"free"}, "unexpected ability")
    expected = {"chase": "RL", "rescue": "RL", "left": "L", "fall": "R"}.get(route, "")
    order = []
    previous = {"R": "0", "L": "0", "bridge": "0", "shortcut": "0"}
    for r in rows:
        for key in ("R", "L", "bridge", "shortcut"):
            step = int(r[key]) - int(previous[key])
            require(step in (0, 1), f"invalid {key} transition at tick {r['tick']}")
        for side in "RL":
            if previous[side] == "0" and r[side] != "0":
                require(r["fired"] == "1", f"passive trigger {side}")
                order.append(side)
        require(int(r["bells"]) == len(order), "counter mismatch")
        if r["shortcut"] == "1":
            require(r["L"] == r["R"] == "2", "lift used before both bells settled")
        if r["bridge"] != "0":
            require("R" in order, "bridge opened without the right bell")
        previous = r

    require("".join(order) == expected, f"unexpected bell order {order}")
    require(all(end[k] == "2" for k in expected), "unfinished lift")
    require(events("port") == {rows[0]["port"]}, "port switch in a continuous run")
    if "R" in expected:
        require(events("bridge") == set("0123"), "missing bridge phase")
    if route == "chase":
        require(end["shortcut"] == "1", "missing double-bell connection")
        # Walk the newly extended deck between the first hollow and the opposite bank.
        deck = [r for r in rows if r["shortcut"] == "1" and 1980 <= float(r["x"]) <= 2220]
        require(deck and all(float(r["y"]) < 1300 for r in deck)
                and any(r["grounded"] == "1" for r in deck), "route does not use the high crossing")
    elif route == "fall":
        landings = iter((float(r["x"]), float(r["y"])) for r in rows
                        if r["bridge"] == "3" and r["grounded"] == "1")
        for x0, x1, y0, y1 in [(1720, 1850, 1355, 1365), (1830, 1960, 1215, 1225),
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
    print(f"{route}: {len(rows)} ticks, exit {end['exit']}, bells {order}, crossing {end['shortcut']}")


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

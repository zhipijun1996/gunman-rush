"""Static checks for the visible room, excluding main.gd's invisible outer guards."""
import json
import re
from operator import gt, lt
from pathlib import Path

HERE = Path(__file__).resolve().parent
HALF = (12, 18)  # Player half extents in main.gd


def spans(poly, axis, cut, upper=False):
    """Slice from inside the room. A lone tip produces a zero-length interval."""
    hits = []
    inside = lt if upper else gt
    for i, a in enumerate(poly):
        b = poly[i - 1]
        u, v = a[axis], b[axis]
        if inside(u, cut) != inside(v, cut):
            x, y = a[1 - axis], b[1 - axis]
            hits.append(x + (y - x) * (cut - u) / (v - u))
    hits.sort()
    return zip(hits[::2], hits[1::2])


def openings(solids, axis, edge, length):
    covered = sorted(s for p in solids for s in spans(p, axis, edge, edge > 0))
    start = 0
    for lo, hi in covered:
        if lo == hi or hi <= 0 or lo >= length:
            continue
        if start < lo:
            yield start, lo
        start = max(start, hi)
    if start < length:
        yield start, length


def overlaps(poly, x, y):
    # Center inside, or a polygon edge cuts the open body box. Touching is OK.
    if any(lo < x < hi for lo, hi in spans(poly, 1, y)):
        return True
    w, h = HALF
    for i, (ax, ay) in enumerate(poly):
        bx, by = poly[i - 1]
        if max(ax, bx) <= x - w or min(ax, bx) >= x + w:
            continue
        if max(ay, by) <= y - h or min(ay, by) >= y + h:
            continue
        dx, dy = bx - ax, by - ay
        if abs(dx * (y - ay) - dy * (x - ax)) < w * abs(dy) + h * abs(dx):
            return True
    return False


def check(plan):
    host = (HERE / "main.gd").read_text()
    dims = {key: (int(x), int(y)) for key, x, y in
            re.findall(r"const (SIZE|VIEW) := Vector2\((\d+),\s*(\d+)\)", host)}
    size, view = dims["SIZE"], dims["VIEW"]
    if not all(2 * r <= v <= s for r, v, s in zip(HALF, view, size)):
        raise ValueError(f"camera {view} must fit player and stay inside {size}")
    solids = list(plan.get("polys", []))
    for x, y, w, h in plan["ground"]:
        if min(w, h) <= 0:
            raise ValueError("ground needs positive width and height")
        solids.append([(x, y), (x + w, y), (x + w, y + h), (x, y + h)])

    # v45 construction.opening_world, in host port order. Ledges allow drop-through.
    ports = [("bottom", 1, size[1], (700, 1100)), ("right", 0, size[0], (550, 950)),
             ("top", 1, 0, (1075, 1425)), ("left", 0, 0, (575, 925))]
    if len(plan["spawns"]) != len(ports):
        raise ValueError("expected one spawn per port")
    for (name, axis, edge, expected), (x, y) in zip(ports, plan["spawns"]):
        gaps = list(openings(solids, axis, edge, size[1 - axis]))
        if gaps != [expected]:
            raise ValueError(f"{name} openings {gaps}, expected {[expected]}")
        if not all(r <= c <= s - r for r, c, s in zip(HALF, (x, y), size)):
            raise ValueError(f"{name} spawn outside room at {(x, y)}")
        c, r = (x, y)[1 - axis], HALF[1 - axis]
        if not expected[0] + r <= c <= expected[1] - r:
            raise ValueError(f"{name} spawn misaligned with port at {(x, y)}")
        if any(overlaps(p, x, y) for p in solids):
            raise ValueError(f"{name} spawn intersects solid at {(x, y)}")
        if name == "bottom":
            feet = y + HALF[1]
            if not any(a <= x <= a + w and b == feet for a, b, w in plan["ledges"]):
                raise ValueError(f"missing drop-through ledge at {(x, feet)}")


if __name__ == "__main__":
    check(json.loads((HERE / "layout.json").read_text()))
    print("OK: four openings, spawn clearance, bottom ledge and camera dimensions")

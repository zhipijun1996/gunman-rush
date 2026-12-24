"""Check the three tower-side controls alongside the full traversal."""
from pathlib import Path
import json
import sys


def verify(folder):
    def trace(name, wall, double):
        steps = json.loads((folder / (name + ".json")).read_text())
        assert all(row["hp"] == 5 and row["t"] == i for i, row in enumerate(steps)), name
        if name == "tower-west":
            assert steps[0]["room"] == "P12" and steps[-1]["room"] == "P11"
            assert steps[-1]["floor"] and not steps[-1]["crossing"] and abs(steps[-1]["y"] - 750) < 1
            receiving = next(i for i, row in enumerate(steps) if row["room"] == "P11")
            assert all(row["room"] == "P11" and row["entry"] == "d013" and row["gun"]
                       for row in steps[receiving:])
            steps = steps[:receiving]
        assert all(row["room"] == "P12" and row["W"] == wall and row["D"] == double for row in steps), name
        return steps

    w = trace("tower-wall", True, False)
    d = trace("tower-double", False, True)
    west = trace("tower-west", False, False)
    both = trace("descend", True, True)
    assert all(not row["reward"] and not row["equipment99"] for route in (w, d, west) for row in route)
    assert min(row["y"] for row in w) > 42 and w[-1]["floor"] and abs(w[-1]["y"] - 407) < 1
    assert not any(row["wall"] for row in d) and min(row["y"] for row in d) > 980
    assert d[-1]["floor"] and abs(d[-1]["y"] - 1722) < 1
    assert all(row["volley_cues"] > 0 for row in both[295:334])
    assert not any(row["volley_cues"] for row in both[435:])
    assert all(row["equipment99"] == int(i >= 579) for i, row in enumerate(both))
    print("Tower controls verified. Only these inputs were tested.")


if __name__ == "__main__":
    verify(Path(sys.argv[1]))

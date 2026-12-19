"""Compare the same inputs on returning to the bottom port after different visits."""
from pathlib import Path
import csv
import json
import os
import subprocess
import tempfile

if __package__:
    from .verify import check_ferry
else:
    from verify import check_ferry

ROOM = Path(__file__).resolve().parent


def replay(folder, steps):
    env = dict(os.environ, SPACE_PROBE=json.dumps(steps), SPACE_OUT=str(folder))
    trace = folder / "probe.csv"
    trace.unlink(missing_ok=True)
    result = subprocess.run(["bash", str(ROOM / "run.sh"), "check", "probe"],
                            env=env, capture_output=True, text=True, timeout=120)
    if result.returncode or "ERROR:" in result.stdout + result.stderr:
        raise RuntimeError(result.stdout + result.stderr)
    with trace.open(newline="") as f:
        rows = list(csv.DictReader(f))
    if not rows:
        raise ValueError("empty input trace")
    return rows


def check_west(folder):
    actions = json.loads((ROOM / "study/reentry/west.json").read_text())
    rows = replay(folder, actions)
    # An approach on foot, then an upward diagonal attempt below the west latch.
    if any(int(r["exit"]) or int(r["latch"]) for r in rows):
        raise ValueError("escaped through the lower west wall")
    if int(rows[-1]["step"]) != len(actions["steps"]) - 1:
        raise ValueError("west probe did not finish")
    walk = [r for r in rows if r["command"] == "left" and r["grounded"] == "1"]
    jump = [r for r in rows if r["command"] == "boost" and float(r["y"]) < 960]
    for approach in (walk, jump):
        if not approach or abs(min(float(r["x"]) for r in approach) - 96) > 0.2:
            raise ValueError("west contact moved or was not reached")
    if not any(int(r['fired']) for r in jump) or any(float(r["x"]) < 95.8 for r in rows):
        raise ValueError("west diagonal attempt missed or breached the wall")
    if rows[-1]["grounded"] != "1" or abs(float(rows[-1]["y"]) - 1082) > 0.2:
        raise ValueError("west recovery missed")
    print("west: both approaches blocked, recovered on the lower shelf", flush=True)


def check_reentry(folder):
    inputs = {}
    for name in ("left_off", "left_L", "right_off", "right_R", "over_off", "over_L", "over_R", "over_LR"):
        target, state = name.split("_")
        steps = json.loads((ROOM / "study" / "reentry" / f"{name}.json").read_text())
        tail = steps[steps.index(["port", 1]) + 1:]
        if inputs.setdefault(target, tail) != tail:
            raise ValueError(f"{name}: return inputs differ")
        rows = replay(folder, steps)
        check_ferry(rows)
        switches = [i for i, r in enumerate(rows) if r["command"] == "port"]
        if len(switches) != 1 or switches[0] == 0 or switches[0] >= len(rows) - 1:
            raise ValueError(f"{name}: missing return")
        first = switches[0]
        earned = [r for r in rows[:first] if r["fired"] == "1"]
        actual = "".join(k for k in "LR" if rows[first - 1][k] != "0")
        if (actual or "off") != state or len(earned) < len(actual):
            raise ValueError(f"{name}: starting state not earned")
        for r in rows[first:]:
            if (r["port"] != "1" or int(r["shortcut"]) != int(state == "LR")
                    or any(int(r[k]) != (2 if k in actual else 0) for k in "LR")):
                raise ValueError(f"{name}: incorrect settled state at {r['tick']}")
        x, y = (float(rows[-1][k]) for k in ("x", "y"))
        if target == "over":
            crossed = x > 2252 and y < 1300 and all(r["beetle"] == "0" for r in rows[first:])
            ok = crossed if actual == "LR" else x < 2252 and y > 1300
        else:
            opposite = x > 1048 if target == "left" else x < 820
            ok = (opposite and y < 1310) if actual else y > 1600
        if not ok or rows[-1]["grounded"] != "1":
            raise ValueError(f"{name}: unexpected landing ({x}, {y})")
        print(f"{name}: ({x:.0f}, {y:.0f})", flush=True)


def check_locks(folder):
    # Use the same two entrances and movements after earning different bell states.
    common = None
    for state in ("off", "L", "R", "RL"):
        steps = json.loads((ROOM / "study/ferry" / f"test_{state}.json").read_text())
        tail = steps[steps.index(["port", 3]):]
        if common is not None and common != tail:
            raise ValueError(f"{state}: comparison inputs differ")
        common = tail
        rows = replay(folder, steps)
        check_ferry(rows)
        top = [r for r in rows if r["port"] == "3"]
        if not any(r["grounded"] == "1" and abs(float(r["y"]) - 554) < 1 for r in top):
            raise ValueError(f"{state}: did not touch empty nest")
        end = rows[-1]
        got = "".join(k for k in "RL" if end[k] == "2") or "off"
        lift = end["ferry"] == "rising" and end["riding"] == "1"
        if got != state or end["port"] != "1" or lift != (state == "RL"):
            raise ValueError(f"{state}: incorrect bell or carrier state")
        print(f"{state}: nest alone did not rescue, lifted={lift}", flush=True)


def check_rescue(folder):
    miss = replay(folder, json.loads((ROOM / "study/ferry/miss.json").read_text()))
    check_ferry(miss)
    if not any(r["ferry"] == "high" and r["riding"] == "1" for r in miss) or miss[-1]["ferry"] != "ready":
        raise ValueError("expected a ride to the top followed by an empty return")
    print("miss: reached the top but missed the nest, basket returned", flush=True)
    for name in ("reverse", "recall", "revisit"):
        steps = json.loads((ROOM / "study/ferry" / f"{name}.json").read_text())
        rows = replay(folder, steps)
        check_ferry(rows, rescued=True)
        phases = [r["ferry"] for i, r in enumerate(rows)
                  if not i or r["ferry"] != rows[i - 1]["ferry"]]
        if phases.count("joining") != 1 or rows[-1]["exit"] != "1":
            raise ValueError(f"{name}: duplicate rescue or missing bottom exit")
        if name == "reverse":
            left = next(i for i, r in enumerate(rows) if r["L"] != "0")
            right = next(i for i, r in enumerate(rows) if r["R"] != "0")
            if left >= right:
                raise ValueError("expected left bell first")
        if name == "recall" and phases[:6] != ["bound", "ready", "rising", "returning", "ready", "rising"]:
            raise ValueError("abandoned basket did not return for a second ride")
        if name == "revisit":
            old = [i for i,r in enumerate(rows) if r["command"] == "port"]
            if [rows[i]["port"] for i in old] != ["2", "1"] or rows[old[0]]["saved"] != "1":
                raise ValueError("expected earned reunion before changing ports")
            if not any(r["riding"] == "1" and r["ferry"] == "high" for r in rows[old[1]:]):
                raise ValueError("could not return on the empty carrier")
        print(f"{name}: {' > '.join(phases)}", flush=True)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        check_west(Path(folder))
        check_reentry(Path(folder))
        check_locks(Path(folder))
        check_rescue(Path(folder))

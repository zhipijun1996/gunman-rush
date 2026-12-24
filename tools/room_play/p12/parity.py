"""Exercise P12 controls in normal, alternate and switching modes in one Godot process."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[3]
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
from tools.room_play import replay
from tools.room_play.p12.check import check
from tools.room_play.p12.variants.verify import verify

# Check toggles on the bridge, at the door, on the wall, during attacks and after claiming.
TOGGLES = {"first": [66, 171, 336, 405], "descend": [123, 227, 283, 437, 530, 601, 757, 911]}


def compare(actual, reference, label):
    if actual != reference:
        detail = replay.compare(reference, actual)
        raise ValueError(f"{label}: {detail}")


def run(out, approved):
    out.mkdir(parents=True, exist_ok=True)
    if any(out.iterdir()):
        raise ValueError(f"expected an empty destination: {out}")
    log = out / "godot.log"
    with tempfile.TemporaryDirectory() as tmp, log.open("w") as stream, log.open("rb") as reader:
        request = Path(tmp).resolve() / "request.json"
        cmd = ["godot", "--headless", "--fixed-fps", "60", "--path", str(ROOT / "production"),
               "--script", "res://game/room_play/run.gd", "--", f"server={request}"]
        server = subprocess.Popen(cmd, env={**os.environ, "HOME": tmp},
                                  stdout=stream, stderr=subprocess.STDOUT)
        try:
            for source in sorted(HERE.rglob("*.keys")):
                name = source.stem
                entry = {"first": "bottom", "west": "bottom", "return": "left"}.get(name, "right")
                flags = {"tower-wall": ["W"], "tower-double": ["D"]}.get(name, [])
                if name in ("descend", "high", "fault"):
                    flags = ["W", "D"]
                modes = {"formal": []}
                if name in TOGGLES:
                    modes.update(geometry=["view=geometry"],
                                 switch=["toggle=" + ",".join(map(str, TOGGLES[name]))])
                for mode, args in modes.items():
                    trace = out / (name + ("" if mode == "formal" else "." + mode) + ".json")
                    replay.request(request, ["P12", entry, str(source), str(trace), *flags, *args])
                    replay.wait_for(server, reader, trace)
                    rows = json.loads(trace.read_bytes())
                    if not name.startswith("tower-"):
                        check(name, rows)
                    if mode == "formal":
                        original = rows
                        if approved:
                            folder = {"first": "", "descend": "right-replay",
                                      "fault": "right-replay"}.get(name, "evidence")
                            compare(rows, json.loads((approved / folder / trace.name).read_bytes()), name)
                    else:
                        expected = []
                        for i, row in enumerate(original):
                            flipped = mode == "geometry" or sum(t <= i for t in TOGGLES[name]) % 2
                            expected.append(dict(row, view="geometry" if flipped else "formal"))
                        compare(rows, expected, trace.name)
            replay.request(request, ["quit"])
            replay.wait_for(server, reader, timeout=45)
        finally:
            if server.poll() is None:
                server.terminate()
                server.wait()
    verify(out)
    print("P12 parity OK. Headless input and state only. Visuals require a separate review.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--approved", type=Path, help="P12 grey v2 evidence folder, if available")
    args = parser.parse_args()
    run(args.out.resolve(), args.approved)

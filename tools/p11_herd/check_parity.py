"""Verify the exact P11 input tapes and all logged physics ticks against sealed G3."""
import argparse
from hashlib import sha256
from io import BytesIO
from itertools import zip_longest
import json
from pathlib import Path
from zipfile import ZipFile

GOLD = Path(__file__).resolve().parents[2] / "docs/project/worklines/plains_herd/g3.zip"
SOURCE = "build/p11-herd/g3/source.zip"
DIGEST = "76aed2b07bb70d2719b2e8b0b448ba16b711fbad600e02b7335f7ce920d68746"


def verify(batch, gold):
    with ZipFile(gold) as archive:
        data = archive.read(SOURCE)
    if sha256(data).hexdigest() != DIGEST:
        raise ValueError(f"unexpected G3 source digest in {gold}")
    routes = {}
    with ZipFile(BytesIO(data)) as baseline:
        for route in ("ride", "low", "back"):
            tape = f"source/{route}.json"
            ticks = f"{route}/ticks.jsonl"
            digests = {}
            for name in (tape, ticks):
                expected = baseline.read(name)
                actual = (batch / name).read_bytes()
                if expected != actual:
                    lines = zip_longest(expected.splitlines(True), actual.splitlines(True))
                    line = next(i for i, (a, b) in enumerate(lines) if a != b)
                    where = f"tick {line}" if name == ticks else f"input tape line {line + 1}"
                    raise ValueError(f"{name}: first difference at {where}")
                digests[name] = sha256(actual).hexdigest()
            routes[route] = {
                "ticks": json.loads(baseline.read(tape))["ticks"],
                "ticks_sha256": digests[ticks],
                "input_sha256": digests[tape],
            }
    return {"source": SOURCE, "sha256": DIGEST, "byte_identical": True, "routes": routes}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batch", type=Path)
    parser.add_argument("gold", type=Path, nargs="?", default=GOLD)
    args = parser.parse_args()
    print(json.dumps(verify(args.batch, args.gold), indent=2))

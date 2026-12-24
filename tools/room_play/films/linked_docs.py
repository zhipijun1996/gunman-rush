"""Recheck an otherwise complete take if the room README alone changed."""
import argparse
from pathlib import Path

from linked import read, write, digest, sources, ROOT


def validate(base):
    version = read(base/"version.json")
    if digest(base/"source.json")!=version["source_sha256"]:
        raise ValueError("Original manifest changed")
    before = read(base/"source.json")
    after = sources()
    drift = sorted(k for k in before.keys()|after.keys() if before.get(k)!=after.get(k))
    if drift != read(base/"drift.json"):
        raise ValueError("Additional source drift")
    if not drift: return
    if drift!=["production/rooms/play/README.md"]:
        raise ValueError(drift)


def recover(base):
    validate(base)
    if (base/"complete.json").exists() or not read(base/"drift.json"):
        raise ValueError("Expected an unsealed take with documentation drift")
    log = (base/"godot.log").read_text()
    if read(base/"exit.json") or "ERROR:" in log or "LINKED CAPTURE failures=0" not in log:
        raise ValueError("Engine failure")
    count = len(read(base/"trace.json")["rows"])
    if count%2 or {p.name for p in (base/"raw").iterdir()} != {f"{i:05}.jpg" for i in range(count//2)}:
        raise ValueError("Frame mismatch")
    name, = read(base/"drift.json")
    write(base/"documentation.json",dict(name=name,before=read(base/"source.json")[name],
        after=digest(ROOT/name),runtime_sources_unchanged=True,verified_by=digest(Path(__file__))))
    write(base/"hashes.json",{str(p.relative_to(base)):digest(p) for p in sorted([*(base/"raw").iterdir(),*base.glob("*.*")])})
    write(base/"complete.json",True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("take",type=Path)
    recover(parser.parse_args().take.resolve())

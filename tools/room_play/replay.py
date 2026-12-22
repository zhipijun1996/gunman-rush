"""M12.4 production replay at 60 Hz. No cases verifies the M12.0 archives only.

main runs the three rooms independently. chain feeds the same keys in one run
without injecting resources between rooms. All comparisons are exact.
--server --confirm reruns mismatches in fresh processes. Only <=0.01 px
player position drift with an exact independent replay can be confirmed.
"""
import argparse
from dataclasses import dataclass
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
from zipfile import ZipFile, BadZipFile


ROOT = Path(__file__).resolve().parents[2]
ARCHIVES = ROOT / "docs/project/worklines/plains_m12"
DIGESTS = {
    "opening.zip": "c546406e79a5728f855f72f2b9abc9fec8e98eac4e425553d9cc7dba14ec3277",
    "p02-west.zip": "78e4ea95527307b4106f29987fb1b9eea7f4091e79f2a8e946dd6e9d1abdddd4",
}
ROOMS = {"one": "P01", "two": "P02", "three": "P03"}
FILTERS = {"room": [], "control": ["filter=none"], "silent": ["filter=none"], "lower": ["filter=west"]}
SHOTS = ["open", "hide", "edge", "twostop", "drill", "skip", "rise", "east"]
BACK = ["three.return", "two.return"]


@dataclass
class Case:
    args: list[str]
    keys: list
    rows: list[dict]


def verify(directory=ARCHIVES):
    # The west patch replaces detail.gd, so check both originals before any overlay.
    for name, expected in DIGESTS.items():
        path = directory / name
        if hashlib.sha256(path.read_bytes()).hexdigest() != expected:
            raise ValueError(f"SHA256 mismatch: {path}")
        with ZipFile(path) as archive:
            for line in archive.read("SHA256SUMS").decode().splitlines():
                digest, member = line.split("  ", 1)
                if hashlib.sha256(archive.read(member)).hexdigest() != digest:
                    raise ValueError(f"SHA256 mismatch: {path}/{member}")


def references(directory=ARCHIVES):
    verify(directory)
    with ZipFile(directory / "opening.zip") as archive:
        def read(name):
            return json.loads(archive.read(name + ".json"))

        def load(name):
            return read("chain/" + name)

        meter = load("meter")
        if [{k: v for k, v in row.items() if k != "energy"} for row in meter] != load("one"):
            raise ValueError("P01 meter drift")
        cases = {"one": Case(["P01", "wake"], load("one.keys"), meter)}
        for path in sorted(archive.namelist()):
            if not path.startswith("chain/") or not path.endswith(".receipt.json"):
                continue
            name = Path(path).name.removesuffix(".receipt.json")
            if name != "return":
                rec = load(name + ".receipt")
                args = [ROOMS[rec["tag"]], rec["entry"], *load(name + ".args")]
                args.extend(FILTERS[rec.get("source", "room")])
                cases[name] = Case(args, load(name + ".keys"), load(name))

        for hop in load("return.receipt"):
            tag = hop["room"]
            flags = [f"{k}={v}" for k, v in hop["from_prior"].items()]
            if tag == "two" and cases["two"].rows[-1]["discovered"]:
                flags.append("discovered")
            name = tag + ".return"
            cases[name] = Case([ROOMS[tag], hop["entry"], *flags], read(tag + "/back"), load(name))

    for name, case in cases.items():
        if sum(key[0] for key in case.keys) != len(case.rows):
            raise ValueError(f"{name}: keys/trace length mismatch")

    # P01's legacy trace records the crossing by position only.
    keys, rows = [], []
    for tag, room in ROOMS.items():
        keys.extend(cases[tag].keys)
        for frame in cases[tag].rows:
            row = dict(frame, room=room)
            if tag == "one":
                row["exit"] = "d001" if row["x"] >= 2600 else ""
            rows.append(row)
    cases["chain"] = Case(["P01", "wake", "chain"], keys, rows)
    return cases


def select(cases, names):
    branches = [name for name in cases if name not in (*ROOMS, *BACK, "chain")]
    groups = {"main": list(ROOMS), "shots": SHOTS, "branches": branches, "backtrack": BACK,
              "all": [*ROOMS, *branches, *BACK, "chain"], "meter": ["one"]}
    groups.update({room: [tag] for tag, room in ROOMS.items()})
    return {name: cases[name] for expr in names for name in groups.get(expr, [expr])}


MISSING = object()


def changes(a, b, path=""):
    if isinstance(a, dict) and isinstance(b, dict):
        for key in sorted(a.keys() | b.keys()):
            yield from changes(a.get(key, MISSING), b.get(key, MISSING), f"{path}.{key}" if path else key)
    elif isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            yield path, a, b
        else:
            for i, (left, right) in enumerate(zip(a, b)):
                yield from changes(left, right, f"{path}[{i}]")
    elif a != b or isinstance(a, bool) != isinstance(b, bool):
        yield path or "row", a, b


def compare(expected, actual):
    if not isinstance(actual, list):
        raise ValueError("trace must be an array")
    fields = {}
    bad = abs(len(actual) - len(expected))
    position_only = not bad
    for index, (a, b) in enumerate(zip(expected, actual)):
        changed = False
        for path, left, right in changes(a, b):
            item = fields.setdefault(path, {
                "index": index, "t": a["t"], "room": a.get("room"), "count": 0,
                "expected": "<missing>" if left is MISSING else left,
                "actual": "<missing>" if right is MISSING else right,
            })
            position_only &= (path in ("x", "y") and type(left) is type(right) is float
                              and abs(left - right) <= 0.01)
            changed = True
            item["count"] += 1
            if type(left) in (float, int) and type(right) in (float, int):
                item["max_abs"] = max(item.get("max_abs", 0), abs(left - right))
        bad += changed
    kind = "exact" if not bad else "position_drift" if position_only else "mismatch"
    return {"kind": kind, "expected": len(expected), "actual": len(actual), "bad_frames": bad, "fields": fields}


def write(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False) + "\n", encoding="utf-8")


def wait_for(proc, reader, trace=None, timeout=300):
    deadline = time.monotonic() + timeout
    pending = b""
    try:
        while True:
            code = proc.poll()
            pending += reader.read()
            if b"ERROR:" in pending:
                raise RuntimeError("Godot error")
            pending = pending[-5:]
            if code is not None:
                if code or trace:
                    raise RuntimeError(f"Godot exited ({code})" + (f" before {trace.name}" if trace else ""))
                return
            if trace and trace.exists():
                return
            if time.monotonic() > deadline:
                raise TimeoutError(trace.name if trace else "Godot")
            time.sleep(.01)
    except BaseException:
        proc.kill()
        proc.wait()
        raise


def request(inbox, args):
    pending = inbox.with_suffix(".tmp")
    write(pending, args)
    pending.replace(inbox)


def batch(selected, opts, home, out, use_server):
    cmd = [opts.godot, "--headless", "--fixed-fps", "60", "--path", str(opts.project.resolve()),
           "--script", "res://game/room_play/run.gd", "--"]
    inbox = home / "request.json"
    results = {}
    log = out / "run.log"
    with log.open("w") as stream, log.open("rb") as reader:
        io = dict(env={**os.environ, "HOME": str(home)}, stdout=stream, stderr=subprocess.STDOUT)
        server = subprocess.Popen([*cmd, f"server={inbox}"], **io) if use_server else None
        try:
            for name, case in selected.items():
                keys, trace = out / f"{name}.keys.json", out / f"{name}.json"
                write(keys, case.keys)
                write(out / f"{name}.args.json", case.args)
                args = [*case.args[:2], str(keys), str(trace), "legacy", *case.args[2:]]
                if server:
                    request(inbox, args)
                    wait_for(server, reader, trace)
                else:
                    wait_for(subprocess.Popen(cmd + args, **io), reader)
                result = results[name] = compare(case.rows, json.loads(trace.read_bytes()))
                if result["bad_frames"]:
                    print(f"{name} FAIL {result['kind']} {result['bad_frames']} frames "
                          f"expected={result['expected']} actual={result['actual']}", flush=True)
                    for path, diff in result["fields"].items():
                        print(f"  {path} {diff}", flush=True)
                        if opts.quiet:
                            break
                elif not opts.quiet:
                    print(f"{name} OK {len(case.rows)}", flush=True)
            if server:
                request(inbox, ["quit"])
                wait_for(server, reader, timeout=30)
        finally:
            if server and server.poll() is None:
                server.kill()
                server.wait()
    failed = [name for name, result in results.items() if result["bad_frames"]]
    write(out / "report.json", {"archives": DIGESTS, "command": cmd, "server": use_server,
                                "failed": failed, "results": results})
    print(f"{len(selected)} cases, {sum(v['actual'] for v in results.values())} frames, {len(failed)} failed")
    return {name: results[name]["kind"] for name in failed}


def run(selected, opts, home, out):
    failed = batch(selected, opts, home, out, opts.server)
    if not opts.confirm or not failed:
        return int(bool(failed))
    confirm = out / "confirm"
    confirm.mkdir()
    print("Fresh process replay:", ", ".join(failed), flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        repeated = batch({k: selected[k] for k in failed}, opts, Path(tmp).resolve(), confirm, False)
    confirmed = [k for k in failed if failed[k] == "position_drift" and k not in repeated]
    unresolved = [k for k in failed if k not in confirmed]
    verdict = {"server_failed": failed, "fresh_failed": repeated, "confirmed": confirmed, "unresolved": unresolved}
    write(out / "verdict.json", verdict)
    print(f"Exact on retry (position drift only): {confirmed}, unresolved: {unresolved}")
    return int(bool(unresolved))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cases", nargs="*", help="main, chain, shots, branches, backtrack, all, P01/P02/P03 or a receipt name")
    parser.add_argument("--server", action="store_true", help="reuse a single Godot process")
    parser.add_argument("--confirm", action="store_true", help="independently rerun server mismatches")
    parser.add_argument("--out", type=Path, help="keep inputs, traces, log and report in a new or empty directory")
    parser.add_argument("--project", type=Path, default=ROOT / "production")
    parser.add_argument("--godot", default="godot")
    parser.add_argument("-q", "--quiet", action="store_true")
    opts = parser.parse_args()
    if opts.confirm and not opts.server:
        parser.error("--confirm requires --server")
    cases = references()
    if not opts.cases:
        print(f"SHA256 OK, {len(cases) - 1} references + chain")
        return 0
    try:
        selected = select(cases, opts.cases)
    except KeyError as exc:
        parser.error(f"unknown case: {exc}")
    if opts.confirm and not opts.out:
        opts.out = Path(tempfile.mkdtemp(prefix="room-replay-"))
        print(f"Reports: {opts.out}", flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        home = Path(tmp).resolve()
        out = opts.out.resolve() if opts.out else home / "results"
        out.mkdir(parents=True, exist_ok=True)
        if any(out.iterdir()):
            parser.error(f"output directory must be empty: {out}")
        try:
            return run(selected, opts, home, out)
        except (OSError, RuntimeError, ValueError, subprocess.SubprocessError):
            log = (out / "confirm" if (out / "confirm").exists() else out) / "run.log"
            if log.exists():
                print(log.read_text(errors="replace")[-1500:], file=sys.stderr)
            raise


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (BadZipFile, OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        sys.exit(str(error))

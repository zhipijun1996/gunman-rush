"""M12.4 replay checks against the archived inputs, independent of Godot."""
from copy import deepcopy
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
from unittest.mock import patch
import json
import subprocess
import sys
import unittest

from tools.room_play import replay


class ReplayTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.cases = replay.references()

    def test_archive_tampering(self):
        with TemporaryDirectory() as tmp:
            (Path(tmp) / "opening.zip").write_bytes(b"altered")
            with self.assertRaisesRegex(ValueError, "SHA256 mismatch"):
                replay.verify(Path(tmp))

    def test_routes(self):
        def select(*names):
            return replay.select(self.cases, names)

        self.assertEqual(select("main"), select("P01", "P02", "P03"))
        self.assertEqual(len(select("shots")), 8)
        self.assertEqual(len(select("branches")), 71)
        self.assertEqual(select("main", "branches", "backtrack", "chain"), select("all"))
        self.assertEqual(len(select("all")), 77)
        self.assertEqual(self.cases["hurtin"].args[2], "hp=4.0")
        self.assertEqual(self.cases["gear_repeat"].args[-3:], ["W", "coins=5", "gear=1"])
        for name, expected in (("edgeclear", "none"), ("skipquiet", "none"), ("skipclear", "west")):
            self.assertEqual(self.cases[name].args[-1], "filter=" + expected)
        reverse = self.cases["three.return"]
        self.assertEqual(reverse.args[:2], ["P03", "p04"])
        self.assertEqual(next(r["t"] for r in reverse.rows if r["exit"]), 473)
        self.assertEqual(len(reverse.rows), 480)
        self.assertEqual(self.cases["two.return"].args[:2], ["P02", "right"])
        with self.assertRaises(KeyError):
            select("unknown")

    def test_continuous_input(self):
        chain = self.cases["chain"]
        self.assertEqual(chain.args, ["P01", "wake", "chain"])
        self.assertEqual(sum(k[0] for k in chain.keys), 2488)
        self.assertEqual(len(chain.rows), 2488)
        self.assertEqual([(i, r["room"]) for i, r in enumerate(chain.rows) if r["t"] == 0],
                         [(0, "P01"), (1034, "P02"), (1684, "P03")])
        self.assertEqual([(r["t"], r["exit"]) for r in chain.rows if r["exit"]],
                         [(1033, "d001"), (649, "d002"), (803, "d003")])
        self.assertIn("energy", self.cases["one"].rows[0])
        self.assertNotIn("exit", self.cases["one"].rows[-1])
        self.assertEqual(replay.compare(chain.rows, deepcopy(chain.rows))["bad_frames"], 0)

    def test_exact_comparison(self):
        expected = self.cases["chain"].rows
        rows = deepcopy(expected)
        rows[0]["energy"] -= 1e-10
        rows[1]["energy"] -= 0.5
        rows[1]["floor"] = 0
        del rows[2]["gun"]
        rows[3]["new"] = None
        rows[1034]["events"] = []
        rows[1034]["enemies"][0]["state"] = "wrong"
        rows[1684]["room"] = "P02"
        delta = replay.compare(expected, rows[:-1])
        self.assertEqual(delta["bad_frames"], 7)
        fields = delta["fields"]
        self.assertEqual(set(fields), {"energy", "floor", "gun", "new", "events", "enemies[0].state", "room"})
        self.assertEqual(fields["energy"]["count"], 2)
        self.assertEqual(fields["energy"]["max_abs"], .5)
        self.assertEqual(fields["events"]["index"], 1034)
        self.assertEqual(fields["events"]["t"], 0)
        self.assertEqual(fields["events"]["expected"], ["land"])

    def test_position_drift_requires_only_small_float_coordinates(self):
        row = {"x": 1.0, "y": 5.0, "t": 0, "hp": 5.0}
        self.assertEqual(replay.compare([row], [dict(row, x=1.002)])["kind"], "position_drift")
        for bad in ([], [dict(row, x=1.02)], [dict(row, hp=4.9999)], [dict(row, x=1.0002, t=1)],
                    [dict(row, x=1.0002), row], [dict(row, x=1.0002, events=[])],
                    [dict(row, x=1.0002), dict(row, x=1.003, hp=0)]):
            self.assertEqual(replay.compare([row], bad)["kind"], "mismatch")

    def test_confirm_retains_server_failures(self):
        opts = SimpleNamespace(server=True, confirm=True)
        selected = replay.select(self.cases, ["drill", "twostop", "chain"])
        for first, again, status in [
            ("position_drift", {}, 0), ("position_drift", {"drill": "position_drift"}, 1),
            ("mismatch", {}, 1),
        ]:
            with TemporaryDirectory() as tmp, patch.object(replay, "batch", side_effect=[{"drill": first}, again]) as run:
                out = Path(tmp)
                self.assertEqual(replay.run(selected, opts, out, out), status)
                self.assertEqual(list(run.call_args.args[0]), ["drill"])
                self.assertFalse(run.call_args.args[-1])
                verdict = json.loads((out / "verdict.json").read_bytes())
                self.assertEqual(verdict["server_failed"], {"drill": first})
                self.assertEqual(verdict["unresolved"], ["drill"] if status else [])

    def test_compilation_error_terminates_wait(self):
        script = "import time; print('SCRIPT ERROR: Parse Error', flush=True); time.sleep(10)"
        with TemporaryDirectory() as tmp:
            log = Path(tmp) / "run.log"
            with log.open("w") as stream, log.open("rb") as reader:
                proc = subprocess.Popen([sys.executable, "-c", script], stdout=stream)
                with self.assertRaisesRegex(RuntimeError, "Godot error"):
                    replay.wait_for(proc, reader, Path(tmp) / "trace.json", timeout=2)
                self.assertIsNotNone(proc.poll())


if __name__ == "__main__":
    unittest.main()

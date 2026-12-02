"""Exercise the phase acceptance consumer with controlled changes to a real record."""
import json
from pathlib import Path
import tempfile
import unittest

from room_review.production_context import RECORDS, evaluate, read_record
from room_review.production_sources import World


class PhaseAcceptance(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = World()

    def test_real_sketch_and_changed_evidence(self):
        _, record = read_record("P14")
        self.assertEqual(evaluate(self.world, "P14", record, "design")[0]["status"], "通过")
        sketch = record["checks"]["sketch"]
        sketch["artifacts"][0]["path"] = "build/evidence-deliberately-missing.svg"
        sketch["input_sha256"] = "0" * 64
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)
            (path / "P14.json").write_text(json.dumps(record), encoding="utf-8")
            result = evaluate(self.world, "P14", read_record("P14", path)[1], "design")[0]
        self.assertEqual(result["status"], "失败")
        self.assertIn("证据缺失", result["action"])
        self.assertIn("来源已变", result["action"])

    def test_not_applicable_is_local(self):
        _, record = read_record("P15", RECORDS)
        result = {row["item"]: row["status"] for row in evaluate(self.world, "P15", record, "implementation")}
        self.assertEqual(result["recovery"], "不适用")
        self.assertEqual(result["approval"], "未验")
        self.assertEqual(result["runtime"], "未验")


    def test_whole_room_gate_exposes_a_visual_failure(self):
        _, record = read_record("P14")
        record["checks"]["normal_camera"] = {"status": "失败", "next": "复核右侧拱门硬边"}
        results = {row["item"]: row for row in evaluate(self.world, "P14", record, "delivery")}
        self.assertEqual(results["sketch"]["status"], "通过")
        self.assertEqual(results["normal_camera"]["stage"], "art")
        self.assertEqual(results["normal_camera"]["status"], "失败")
        self.assertIn("first_encounter", results)

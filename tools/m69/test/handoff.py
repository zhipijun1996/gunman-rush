"""Regression cases for the read-only world-design sidecar checker."""
from copy import deepcopy
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check_handoff as handoff


PROPOSAL = {
    "affected_rooms": ["P01", "F08"],
    "affected_doors": ["d223"],
    "problem": "测试假设：接收侧余量不足。",
    "unchanged_option": "保持开口，调整接收平台。",
    "before": "同层世界像素 x=15000, y=18575..18925",
    "after": "同层世界像素 x=15000, y=18585..18935",
    "outside_impact": "复核林地接收段。",
    "save_impact": "保留首开收据。",
    "verification": "复测两侧首开与返程。",
    "decision": "待确认。",
}


class Handoff(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.atlas = handoff.source.load()
        cls.lock = handoff.read_json(handoff.source.WORLD / "current.lock.json")
        cls.cards = handoff.read_json(handoff.DATA / "rooms.json")
        cls.sample = handoff.read_json(handoff.SAMPLE)

    def check(self, doc, builtin=False):
        return handoff.validate(doc, self.atlas, self.lock, self.cards, builtin=builtin)

    def test_synchronized_sample_and_reordering(self):
        doc = deepcopy(self.sample)
        doc["external"].reverse()
        doc["rooms"][0]["ports"].reverse()
        doc["rooms"].reverse()
        self.assertEqual(self.check(doc, builtin=True), [])

    def test_review_is_not_a_synchronization_pass(self):
        doc = deepcopy(self.sample)
        doc["rooms"][0]["hard"] = ["安全重试。"]
        doc["rooms"][2]["soft"] = "能否在制高点找到回程的路？"
        doc["rooms"][4].update(kind="体验", place_name="北岸")
        doc["rooms"][5].update(place_name="北岸")
        doc["proposals"] = [PROPOSAL]
        self.assertEqual(self.check(doc), ["P01 hard", "P03 soft", "P05 kind/place_name",
                                           "P06 place_name", "proposals[0] P01 F08"])
        with self.assertRaisesRegex(ValueError, "内置"):
            self.check(doc, builtin=True)

    def test_version_and_coverage(self):
        for mutation in [
            lambda d: d.update(format="world-design-handoff/2"),
            lambda d: d.update(region="F"),
            lambda d: d["rooms"].pop(),
            lambda d: d["rooms"].append(d["rooms"][0]),
            lambda d: d["external"].pop(),
            lambda d: d["external"].append("d220"),
            lambda d: d["external"].__setitem__(0, "d001"),
            lambda d: d["rooms"][0]["ports"].pop(),
            lambda d: d["rooms"][1]["ports"].remove("d001"),
            lambda d: d["rooms"][0]["ports"].append("d001"),
            lambda d: d["rooms"][0].update(ports=["d001", "d222"]),
        ]:
            doc = deepcopy(self.sample)
            mutation(doc)
            with self.subTest(case=mutation), self.assertRaises(ValueError):
                self.check(doc)
        for key in handoff.BASE:
            doc = deepcopy(self.sample)
            doc["base"][key] = "wrong"
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, key):
                self.check(doc)

    def test_fields_and_identity(self):
        for change in [
            {"id": "风铃坡起点"}, {"id": "d001"}, {"work_name": "P01"}, {"work_name": "低坡藏物"},
            {"place_name": ""}, {"place_name": "P01"}, {"kind": "普通"}, {"hard": "门槛"},
            {"hard": [""]}, {"hard": ["去Ｐ０２"]}, {"hard": ["去低坡藏物"]},
            {"soft": "过 d223"}, {"soft": []}, {"soft": "一个\n两个"},
            {"kind": "开放", "soft": "预填体验"}, {"kind": "开放", "soft": " "},
            {"ports": [["d001"]]}, {"outline_world": []},
        ]:
            doc = deepcopy(self.sample)
            doc["rooms"][0].update(change)
            with self.subTest(change=change), self.assertRaises(ValueError):
                self.check(doc)

    def test_proposal_scope_and_completeness(self):
        doc = deepcopy(self.sample)
        doc["proposals"] = [dict(PROPOSAL, affected_rooms=["P01"], affected_doors=[],
                                 before="保留原任务顺序。", after="调整首段任务顺序。")]
        self.assertEqual(self.check(doc), ["proposals[0] P01"])
        for change in [
            {"affected_rooms": ["P01"]}, {"affected_rooms": ["F08"], "affected_doors": []},
            {"affected_rooms": ["P01", "P01", "F08"]}, {"affected_rooms": ["P01", "F08", "X99"]},
            {"affected_doors": ["d001"]}, {"affected_doors": ["P01"]}, {"affected_doors": "d223"},
            {"after": PROPOSAL["before"]}, {"before": {}}, {"verification": " "}, {"decision": None},
        ]:
            doc["proposals"] = [dict(PROPOSAL, **change)]
            with self.subTest(change=change), self.assertRaises(ValueError):
                self.check(doc)
        for key in PROPOSAL:
            doc["proposals"] = [{k: v for k, v in PROPOSAL.items() if k != key}]
            with self.subTest(missing=key), self.assertRaises(ValueError):
                self.check(doc)

    def test_cli_is_read_only(self):
        command = [sys.executable, "-B", handoff.__file__]
        with TemporaryDirectory() as directory:
            path = Path(directory) / "candidate.json"
            doc = deepcopy(self.sample)
            doc["rooms"][2]["soft"] = ""
            raw = json.dumps(doc, ensure_ascii=False)
            path.write_text(raw, encoding="utf-8")
            run = subprocess.run([*command, path], cwd=directory, capture_output=True, text=True)
            self.assertEqual(run.returncode, 0, run.stderr)
            self.assertIn("P03 soft", run.stdout)
            self.assertEqual(path.read_text(encoding="utf-8"), raw)
            path.write_text('{"region":"F",' + raw[1:], encoding="utf-8")
            run = subprocess.run([*command, path], cwd=directory, capture_output=True, text=True)
            self.assertEqual(run.returncode, 1)
            self.assertIn("重复字段", run.stderr)


if __name__ == "__main__":
    unittest.main()

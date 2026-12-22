"""Role routing and selection authority, using temporary evidence only."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from room_review.production_context import evaluate, read_record, routes
from room_review.production_sources import ROOT, World, digest, rel
from work_roles import roles, route, validate_roles


class RoutingTest(unittest.TestCase):
    def test_every_skill_has_one_role_and_one_bounded_entry(self):
        names = {p.parent.name for p in (ROOT / ".agents/skills").glob("*/SKILL.md")}
        owners = validate_roles(names)
        self.assertEqual(len(owners), 33)
        self.assertEqual(owners["region-ideation"], "region_ideation")
        self.assertEqual(set(owners.values()), set(roles()))
        for skill, role in owners.items():
            with self.subTest(skill=skill):
                packet = route(role, skill)
                self.assertEqual(packet["read"], [
                    f"docs/project/flows/{role}.md", f".agents/skills/{skill}/SKILL.md"])
                self.assertEqual(packet["sha256"], {p: digest(ROOT / p) for p in packet["read"]})
                self.assertEqual(packet["budget"], roles()[role]["budget"])
                self.assertGreater(packet["tokens_estimate"], 0)
                self.assertEqual(packet["skill"], skill)

    def test_integration_keeps_default_and_isolates_review_skills(self):
        self.assertEqual(route("integration")["skill"], "project-integration")
        for skill in ("review-capture", "review-delivery"):
            self.assertEqual(route("integration", skill)["read"], [
                "docs/project/flows/integration.md", f".agents/skills/{skill}/SKILL.md"])
            for role in ("coordinator", "quality", "blind", "gameplay_review", "art_review"):
                with self.subTest(role=role, skill=skill), self.assertRaises(ValueError):
                    route(role, skill)

    def test_protected_roles_and_stage_routes(self):
        for role, skill in {"ideation": "level-ideation", "blind": "godot-room-playtest-review",
                            "global_director": "global-creative-director",
                            "region_director": "regional-director", "region_review": "region-reviewer",
                            "director": "region-creative-director", "coordinator": "orchestrator",
                            "system_review": "system-integration-review",
                            "curator": "knowledge-curator", "art_review": "visual-director"}.items():
            self.assertEqual(route(role)["skill"], skill)
        for stage, role in {"design": "level", "implementation": "engineer",
                            "art": "environment", "compare": "gameplay_review"}.items():
            self.assertEqual(routes()[stage]["worker"], route(role))
            self.assertEqual(routes()[stage]["skills"], [route(role)["skill"]])

    def test_reject_unowned_duplicate_and_cross_role_requests(self):
        for role, skill in [("blind", "gameplay-reviewer"), ("ideation", "godot-room-art"),
                            ("director", "regional-director"), ("region_director", "region-reviewer"),
                            ("region_review", "global-creative-director"), ("global_director", "regional-director"),
                            ("../ideation", None), ("coordinator", "../orchestrator")]:
            with self.assertRaises(ValueError):
                route(role, skill)
        registry = roles()
        names = {s for spec in registry.values() for s in spec["skills"]}
        with self.assertRaisesRegex(ValueError, "不一致"):
            validate_roles(names | {"extra"})
        registry["blind"]["budget"] = [1, 2]
        with patch("work_roles.roles", return_value=registry), self.assertRaisesRegex(ValueError, "超出"):
            validate_roles(names)
        registry = roles()
        registry["blind"]["skills"].append("orchestrator")
        with patch("work_roles.roles", return_value=registry), self.assertRaisesRegex(ValueError, "重复分配"):
            validate_roles(names)


class SelectionTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = World()

    def setUp(self):
        self.record = read_record("P12")[1]
        self.evidence = self.record["checks"]["approval"]
        folder = tempfile.TemporaryDirectory(dir=ROOT)
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)

    def approval(self):
        rows = evaluate(self.world, "P12", self.record, "implementation")
        return next(row for row in rows if row["item"] == "approval")

    def install(self, grant=None, selection=None):
        def proof(role, data):
            path = self.root / f"{role}.json"
            path.write_text(json.dumps(data), encoding="utf-8")
            return dict(path=rel(path), sha256=digest(path), role=role)

        auth = proof("authorization", dict(authority="user", scope="room_selection",
                                           rooms=["P12"], source="unit test") | (grant or {}))
        choice = proof("selection", dict(authority="director", scope="room_selection", room="P12",
                                         choice="02", reason="test choice", input_sha256=self.evidence["input_sha256"],
                                         authorization_sha256=auth["sha256"]) | (selection or {}))
        self.evidence.update(authority="director", artifacts=[auth, choice])

    def test_existing_user_approval_is_preserved(self):
        self.assertEqual(self.approval()["status"], "通过")
        self.record["approval"][0]["authority"] = "director"
        self.assertEqual(self.approval()["status"], "失败")
        self.record["approval"] = []
        self.assertEqual(self.approval()["status"], "失败")

    def test_selection_is_not_a_user_approval(self):
        self.install()
        self.evidence.pop("authority")
        self.assertEqual(self.approval()["status"], "失败")
        for entry in self.evidence["artifacts"]:
            entry.pop("role")
            self.evidence["artifacts"] = [entry]
            self.assertEqual(self.approval()["status"], "失败")
        self.install()
        self.record["approval"] = []
        result = self.approval()
        self.assertEqual(result["status"], "通过")
        self.assertIn("不代表用户认可", result["action"])
        self.assertFalse(self.record["approval"])
        self.evidence["artifacts"].pop()
        self.assertEqual(self.approval()["status"], "失败")

    def test_reject_wrong_authority_scope_source_and_version(self):
        for key, value in dict(authority="director", scope="delivery", rooms=["P13"], source="  ").items():
            with self.subTest(grant=key):
                self.install(grant={key: value})
                self.assertEqual(self.approval()["status"], "失败")
        for key, value in dict(authority="user", scope="delivery", room="P13", choice="", reason=None,
                               input_sha256="0"*64, authorization_sha256="0"*64).items():
            with self.subTest(selection=key):
                self.install(selection={key: value})
                self.assertEqual(self.approval()["status"], "失败")
        self.install()
        (self.root / "authorization.json").write_text("{")
        self.assertEqual(self.approval()["status"], "失败")


if __name__ == "__main__":
    unittest.main()

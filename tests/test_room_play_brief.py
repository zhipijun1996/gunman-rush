"""Incremental handoff regressions against the actual room documents and receipts."""
from copy import deepcopy
import json
from pathlib import Path
import unittest

from tools.room_play import brief, replay


class BriefTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rooms = brief.documents()
        cls.cases = replay.references()

    def plan(self, role, *changed, **opts):
        return brief.packet(role, changed, self.rooms, self.cases, **opts)

    def test_west_view_keeps_all_room_cases_and_continuous_replay(self):
        view = brief.VIEWS / "waterside.gd"
        plan = self.plan("engineer", view)
        self.assertEqual(plan["rooms"], ["P02"])
        self.assertIn("library/interruptible_sentry.gd", plan["reuse"]["P02"])
        self.assertEqual(set(plan["read"][2:]), {str(view), str(brief.ROOMS / "P02.json"),
                                                str(brief.LIB / "bell.gd"), str(brief.LIB / "bell_art.gd")})
        selected = replay.select(self.cases, plan["replay"].split("-q ")[1].split())
        expected = {name for name, c in self.cases.items() if c.args[0] == "P02"}
        self.assertEqual(set(selected), expected | {"chain"})
        self.assertTrue({"hide", "open", "reopen", "edgeclear", "two.return"} <= set(selected))
        self.assertFalse(plan["missing_replay"])
        counts = brief.measure(plan)
        packet = json.dumps(plan, ensure_ascii=False) + "\n"
        body = packet + "".join((brief.ROOT / f).read_text() for f in plan["read"])
        self.assertEqual(counts["selected"]["chars"], len(body))
        self.assertEqual(counts["selected"]["utf8_bytes"], len(body.encode()))
        self.assertLess(counts["selected"]["chars"], counts["full"]["chars"])

    def test_role_and_expansion(self):
        sentry = brief.LIB / "interruptible_sentry.gd"
        extra = brief.HOST / "session.gd"
        enemy = self.plan("enemy", sentry)
        self.assertIn(str(brief.LIB / "encounters.gd"), enemy["read"])
        self.assertNotIn(str(brief.LIB / "fixed_dive.gd"), enemy["read"])
        integration = self.plan("integration", sentry, extra=[extra])
        self.assertIn(str(extra), integration["read"])
        self.assertNotIn(str(brief.LIB / "encounters.gd"), integration["read"])
        self.assertEqual(integration["rooms"], enemy["rooms"])
        self.assertNotEqual(integration["sha256"], enemy["sha256"])
        self.assertEqual(self.plan("integration", sentry, expand=True)["rooms"], sorted(self.rooms))
        for role in ("ideation", "blind", "director"):
            self.assertRaises(ValueError, self.plan, role, sentry)
        self.assertRaises(ValueError, self.plan, "engineer", Path("production/../AGENTS.md"))

    def test_changes_union_and_shared_code(self):
        plan = self.plan("engineer", brief.LIB / "straw_screen.gd", brief.LIB / "finch.gd")
        self.assertEqual(plan["rooms"], ["P01", "P03"])
        self.assertIn(str(brief.LIB / "devices.gd"), plan["read"])
        shared = self.plan("system_review", brief.LIB / "setup.gd")
        self.assertEqual(shared["rooms"], sorted(self.rooms))
        self.assertEqual(shared["shared_or_unknown"], [str(brief.LIB / "setup.gd")])
        self.assertTrue(shared["replay"].endswith(" all"))
        self.assertIn(str(brief.HOST / "session.gd"), shared["read"])

    def test_bell_moves_independently_of_canal_which_keeps_its_guide(self):
        rooms = deepcopy(self.rooms)
        rooms["P03"]["enemies"] = rooms["P02"].pop("enemies")
        art = brief.LIB / "bell_art.gd"
        plan = brief.packet("enemy", [art], rooms, self.cases)
        self.assertEqual(plan["rooms"], ["P02", "P03"])
        self.assertIn(str(brief.VIEWS / "waterside.gd"), plan["read"])
        self.assertIn(str(brief.LIB / "bell.gd"), plan["read"])
        self.assertNotIn("views/waterside.gd", plan["reuse"]["P03"])
        view = brief.packet("engineer", [brief.VIEWS / "waterside.gd"], rooms, self.cases)
        self.assertEqual(view["rooms"], ["P02"])

    def test_another_consumer_is_found_even_without_receipts(self):
        rooms = deepcopy(self.rooms)
        rooms["P01"]["enemies"] = rooms["P03"]["enemies"]
        cases = {k: c for k, c in self.cases.items() if k != "one"}
        plan = brief.packet("enemy", [brief.LIB / "fixed_dive.gd"], rooms, cases)
        self.assertEqual(plan["rooms"], ["P01", "P03"])
        self.assertEqual(plan["missing_replay"], ["P01"])

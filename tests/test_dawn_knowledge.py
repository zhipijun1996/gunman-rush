"""Test live regional handoff and actual worker/reviewer packets, without creating a board."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import dispatch
import work_knowledge as kb
from work_roles import roles

READ = "dawn_readability"
TECH = "dawn_evidence"
HANDOFF = "plains.dawn-handoff"


def identifiers(role, phase, region="P"):
    return {row["id"] for row in kb.select(role, phase, region)}


class DawnKnowledgeTests(unittest.TestCase):
    def test_approved_scope_and_exclusions(self):
        rows, errors = kb.collect()
        self.assertFalse(errors)
        ids = {READ, TECH, HANDOFF}
        self.assertEqual({row["id"]: (row["by"], row["category"]) for row in rows
                          if row["id"] in ids}, {READ: ("art_review", "lesson"),
                                                 TECH: ("quality", "lesson"),
                                                 HANDOFF: ("director", "experience")})
        for role in roles():
            for phase in kb.PHASES:
                self.assertFalse(ids & identifiers(role, phase, "F"))
                if phase == "ideation" or role in ("blind", "coordinator", "ideation"):
                    self.assertFalse(ids & identifiers(role, phase))
        self.assertIn(HANDOFF, identifiers("director", "resume"))
        self.assertIn("lesson.optional-purpose", identifiers("director", "resume"))

    def test_production_and_peer_packets_expose_methods_without_case_details(self):
        rows, _ = kb.collect()
        summary = {row["id"]: row["summary"] for row in rows}
        for author, review, expected_author, expected_review in [
            ("environment", "quality", READ, TECH),
            ("animation", "gameplay_review", READ, READ),
            ("integration", "art_review", TECH, READ),
            ("engineer", "blind", TECH, None),
            ("art", "quality", READ, TECH),
        ]:
            with self.subTest(author=author, review=review):
                job = dict(role=author, region="P", brief="制作", rules=[], free="自主判断",
                           accept="同版对照", read=[], write=["scene.png"],
                           review=dict(mode="blind" if review == "blind" else "peer",
                                       role=review, brief="观察", read=[]))
                info = dispatch.inputs(job)
                for inspecting, expected in [(False, expected_author), (True, expected_review)]:
                    message = dispatch.packet(job, info, review=inspecting)
                    for key in (READ, TECH, HANDOFF):
                        self.assertEqual(summary[key] in message, key == expected)
                    self.assertNotIn("晨潮", message)
                    self.assertNotIn("dawn.md", message)


if __name__ == "__main__":
    unittest.main()

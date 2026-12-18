"""Keep anonymous authors on the same reward limits without sending implementation notes."""
from pathlib import Path
import re
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from work_roles import ROOT, route


RULES = ROOT / "docs/project/rewards.md"


class RewardRules(unittest.TestCase):
    def test_anonymous_limit_matches_policy_without_examples(self):
        policy = RULES.read_text()
        order = "收集要素 ＞ 金币 ＞ 攻击后回复共鸣能量的物件"
        self.assertIn(order, policy)
        flow = (ROOT / route("ideation")["flow"]).read_text()
        self.assertIn(order, flow)
        self.assertIn("仅预留", flow)
        self.assertNotRegex(flow, r"rewards\.md|production/|P\d+|金晶|宝箱|面值")
        for name in route("blind")["read"]:
            text = (ROOT / name).read_text()
            self.assertNotIn(order, text)
            self.assertNotIn("rewards.md", text)

    def test_author_and_review_links_resolve_to_one_policy(self):
        roles = ("level", "director", "encounter", "world", "engineer",
                 "gameplay_review", "quality", "system_review")
        sources = [ROOT / route(role)["flow"] for role in roles]
        sources.append(ROOT / "docs/bible/room_authoring.md")
        for source in sources:
            with self.subTest(source=source):
                links = re.findall(r"\]\(([^)]*/rewards\.md)\)", source.read_text())
                self.assertEqual({(source.parent / target).resolve() for target in links}, {RULES})
        links = re.findall(r"\]\(([^)]*\.gd)\)", RULES.read_text())
        paths = {(RULES.parent / link).resolve() for link in links}
        for source in ("rewards/drops/plains_loot_motion.gd", "presentation/world/art/plains_stage_visual.gd"):
            path = ROOT / "production/game" / source
            self.assertIn(path, paths)
            self.assertTrue(path.is_file())

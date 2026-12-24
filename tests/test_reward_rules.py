"""Keep anonymous authors on the same reward limits without sending implementation notes."""
import json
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

    def test_director_receives_policy_at_merge_only(self):
        import dispatch
        import work_isolate
        from test_work_spatial import SpatialReview

        room = SpatialReview()
        self.addCleanup(room.doCleanups)
        room.setUp()
        dispatch.save(room.contract, dict(dispatch.load(room.contract), mission=dict(primary="connector")))
        room.cmd("freeze", "P06", room.paths[0], "--contract", room.contract, "--counter")
        for stage in ("outline", "revealed"):
            with self.subTest(stage=stage):
                folder = room.group.parent / stage
                for action in ("prepare", "verify"):
                    work_isolate.run(action, str(room.group), str(folder), director=True)
                for name in ("brief.json", "flow.md", "SKILL.md"):
                    self.assertNotIn("rewards.md", (folder / name).read_text())
            if stage == "outline":
                room.base.observe()

        task = dict(room.base.task(), role="director", phase="merge", rewards=True,
                    review=dict(mode="peer", brief="复核领取"))
        dispatch.validate(dict(goal="核实奖励", tasks=dict(merge=task)), room.base.root / "board.json")
        with self.assertRaises(ValueError):
            dispatch.inputs(task)
        room.cmd("select", "保留经过的节奏，试走转角可见性")
        info = dispatch.inputs(task)
        message = json.loads(dispatch.packet(task, info).split("\n", 1)[1])
        self.assertEqual(message["角色"], "director")
        self.assertIn("唯一入选稿", message)
        self.assertEqual([ROOT / path for path in message["按需读取"]], [RULES])
        self.assertIn(dispatch.REWARD_RULES, info["files"])

    def test_author_and_review_links_resolve_to_one_policy(self):
        roles = ("level", "encounter", "world", "engineer",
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

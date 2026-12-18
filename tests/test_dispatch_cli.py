"""Exercise handoffs through separate CLI processes from the repository root."""

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


class DispatchCliTest(unittest.TestCase):
    def setUp(self):
        Path("build").mkdir(exist_ok=True)
        temp = tempfile.TemporaryDirectory(dir="build")
        self.addCleanup(temp.cleanup)
        root = Path(temp.name).resolve().relative_to(Path.cwd())
        self.board = root / "board.json"
        self.a = root / "a.txt"
        self.b = root / "b.txt"
        self.task = {
            "role": "story",
            "brief": "制作内部说明",
            "accept": "内部验收标准",
            "write": [str(self.a)],
            "read": [],
            "needs": [],
            "rules": ["制作私有规则"],
            "free": "自行决定措辞",
            "review": {"mode": "blind", "brief": "只给玩家看这句", "read": [str(self.a)]},
        }
        followup = {
            "role": "integration",
            "brief": "整理结果",
            "accept": "给出摘要",
            "write": [str(self.b)],
            "read": [str(self.a)],
            "needs": ["a"],
            "rules": ["保留原意"],
            "free": "自定格式",
            "review": {"mode": "peer", "brief": "核对摘要", "read": [str(self.a)]},
        }
        plan = {"goal": "完成两份文稿", "tasks": {"a": self.task, "b": followup}}
        self.init_plan(plan)

    def init_plan(self, plan, fails=False):
        path = self.board.with_suffix(".plan.json")
        path.write_text(json.dumps(plan, ensure_ascii=False), encoding="utf-8")
        self.cli("init", str(path), fails=fails)

    def cli(self, *args, fails=False):
        result = subprocess.run(
            [sys.executable, "tools/dispatch.py", "-b", str(self.board), *args],
            capture_output=True, encoding="utf-8", timeout=15,
        )
        diagnostic = f"{args} -> {result.returncode}\n{result.stdout}\n{result.stderr}"
        if fails:
            self.assertNotEqual(result.returncode, 0, diagnostic)
            return
        self.assertEqual(result.returncode, 0, diagnostic)
        return json.loads(result.stdout)

    def blind_review(self, reviewer, *private):
        review = self.cli("review", "a", reviewer)
        message = review["message"]
        self.assertIn(self.task["review"]["brief"], message)
        for secret in (self.task["brief"], self.task["accept"], *self.task["rules"], *private):
            self.assertNotIn(secret, message)
        return review["token"]

    def test_system_review_is_independent_and_bound_to_current_outputs(self):
        self.board = self.board.with_name("system.json")
        before = dict(self.task, role="integration",
                      review={"mode": "peer", "role": "system_review", "brief": "制前审查"})
        after = dict(before, role="engineer", needs=["a"], read=[str(self.a)], write=[str(self.b)],
                     review={"mode": "peer", "role": "system_review", "brief": "接入复核"})
        for invalid in (dict(before, role="system_review"), dict(before, role="art", phase="ideation"),
                        dict(before, review=dict(self.task["review"], role="system_review"))):
            self.init_plan({"goal": "非法派工", "tasks": {"a": invalid}}, fails=True)
        self.init_plan({"goal": "系统接入", "tasks": {"a": before, "b": after}})
        for name, path, role in [("a", self.a, "planner"), ("b", self.b, "checker")]:
            author = "author_" + name
            token = self.cli("start", name, author)["token"]
            path.write_text("当版交付", encoding="utf-8")
            self.cli("submit", name, token, "交付记录")
            self.cli("review", name, author, fails=True)
            if name == "b":
                self.cli("review", name, "planner", fails=True)
            packet = self.cli("review", name, role)
            self.assertEqual(packet["fork_turns"], "none")
            self.assertIn("system-integration-review/SKILL.md", packet["message"])
            self.cli("approve", name, packet["token"], "核对当版通过")
        self.b.write_text("改版交付", encoding="utf-8")
        self.cli("finish", "旧版通过", fails=True)

    def test_region_review_is_fresh_and_peer_only(self):
        self.board = self.board.with_name("region.json")
        plan = dict(self.task, role="region_director", region="P",
                    review={"mode": "peer", "role": "region_review", "brief": "独立查连续体验"})
        for invalid in (dict(plan, role="region_review"), dict(plan, role="art", phase="ideation"),
                        dict(plan, review=dict(self.task["review"], role="region_review")),
                        dict(plan, scope="global"), dict(plan, region="*")):
            self.init_plan({"goal": "非法派工", "tasks": {"a": invalid}}, fails=True)
        self.init_plan({"goal": "区域检查", "tasks": {"a": plan}})
        job = self.cli("start", "a", "regional")
        self.assertIn("regional-director/SKILL.md", job["message"])
        self.a.write_text("区域候选", encoding="utf-8")
        self.cli("submit", "a", job["token"], "区域判断")
        self.cli("review", "a", "regional", fails=True)
        review = self.cli("review", "a", "outsider")
        self.assertEqual(review["fork_turns"], "none")
        self.assertIn("region-reviewer/SKILL.md", review["message"])
        self.assertNotIn("区域判断", review["message"])
        self.a.write_text("另一版", encoding="utf-8")
        self.cli("approve", "a", review["token"], "覆核", fails=True)

    def test_m8_board_matches_role_projections_and_isolates_review(self):
        self.board = self.board.with_name('m8.json')
        peer = dict(mode='peer', role='region_review', brief='独立推演')
        planning = dict(self.task, role='region_director', region='P', m8=True, review=peer)
        local = dict(self.task, role='director', room='P11', m8=True, write=[str(self.b)], review=peer)
        self.init_plan({'goal': '派发测试', 'tasks': {'a': planning, 'b': local}})
        for name, args in [('a', ['region_director']), ('b', ['director', '--room', 'P11'])]:
            expected = json.loads(subprocess.check_output(
                [sys.executable, 'tools/m8/region.py', 'packet', *args], encoding='utf-8', timeout=15))
            job = self.cli('start', name, 'author_' + name)
            message = job['message']
            self.assertEqual(json.loads(message[message.index('{'):])['区域交接'], expected)
            self.assertFalse(expected['construction'])
            self.assertNotIn('画风未定', message)
            if name == 'a':
                self.a.write_text('仅测试', encoding='utf-8')
                self.cli('submit', name, job['token'], '测试')
                review = self.cli('review', name, 'independent')['message']
                self.assertNotIn('区域交接', review)
                self.assertNotIn(expected['identity'], review)

    def test_blind_rework_and_dependent_delivery(self):
        first = self.cli("start", "a", "author_a")["token"]
        self.a.write_text("初稿初稿", encoding="utf-8")
        self.cli("submit", "a", first, "初稿提交记录")
        self.cli("start", "b", "editor", fails=True)
        self.cli("review", "a", "author_a", fails=True)
        review = self.blind_review("reviewer_a", "author_a", "初稿提交记录")
        defect = ("首行文字重复", "读者会误读", "复查首行字数")
        self.cli("reject", "a", review, *defect)
        self.cli("start", "b", "editor", fails=True)

        revision = self.cli("start", "a", "author_b")
        self.assertIn(defect[0], revision["message"])
        self.a.write_text("修订稿", encoding="utf-8")
        self.cli("submit", "a", first, "过期提交", fails=True)
        self.cli("submit", "a", revision["token"], "修订提交记录")
        second = self.blind_review(
            "reviewer_b", "author_a", "author_b", "初稿提交记录", "修订提交记录", *defect
        )
        self.cli("approve", "a", review, "过期审核", fails=True)
        self.cli("approve", "a", second, "首行无重复")
        self.cli("finish", "文稿已核对", fails=True)

        editor = self.cli("start", "b", "editor")["token"]
        self.b.write_text("摘要", encoding="utf-8")
        self.cli("submit", "b", editor, "摘要已整理")
        packet = self.cli("review", "b", "peer_reviewer")
        self.assertIn(str(self.a), packet["message"])
        peer = packet["token"]
        self.cli("finish", "文稿已核对", fails=True)
        self.cli("approve", "b", peer, "摘要与原文一致")
        self.cli("finish", "文稿已核对")


if __name__ == "__main__":
    unittest.main()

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
        path = root / "plan.json"
        path.write_text(json.dumps(plan, ensure_ascii=False), encoding="utf-8")
        self.cli("init", str(path))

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

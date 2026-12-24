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

    def lean(self, *args):
        job = self.cli('--lean', *args)
        if 'packet' in job:
            path = Path(job['packet'])
            self.addCleanup(path.unlink, missing_ok=True)
            body = path.read_text()
            self.assertIn(job['token'], body)
        else:
            body = job['message']
        return job, body, json.loads(body[body.index('{'):])

    def test_room_initial_materials_and_reveal_are_separate(self):
        self.board = self.board.with_name('check.json')
        media = self.a.with_name('PRIVATE_P11.png')
        peer = dict(mode='peer', role='gameplay_review', brief='PRIVATE review ' * 150)
        source = dict(self.task, room='P11', role='director', phase='resume', m8=True,
                      write=[str(media)], brief='PRIVATE 创作', rules=['PRIVATE 机关'],
                      accept='PRIVATE reward', free='PRIVATE 题材', review=peer)
        self.init_plan(dict(goal='PRIVATE', tasks={'check': source}))
        job, raw, body = self.lean('start', 'check', 'check_a')
        self.assertIn('packet', job)
        self.assertTrue(body['硬条件']['接口'])
        self.assertTrue(body['硬条件']['基础运动'])
        for forbidden in ('PRIVATE', 'runtime', 'other_room', 'unlock_flag', '已确认摘要', '唯一入选稿'):
            self.assertNotIn(forbidden, raw + job['message'])
        media.write_bytes(b'fixture')
        self.cli('submit', 'check', job['token'], 'PRIVATE verdict')
        review, first, view = self.lean('review', 'check', 'peer')
        for forbidden in ('PRIVATE', 'P11', '房间事实', '已确认摘要', '区域交接', '复测', str(media)):
            self.assertNotIn(forbidden, first)
        copy = Path(view['可见材料'][0])
        self.addCleanup(copy.unlink, missing_ok=True)
        self.assertEqual(copy.read_bytes(), media.read_bytes())
        self.cli('approve', 'check', review['token'], 'premature', fails=True)
        self.cli('reveal', 'check', 'wrong', 'untrusted', fails=True)
        followup, text, _ = self.lean('reveal', 'check', review['token'], 'first observation')
        self.assertEqual(followup['target'], review['task_name'])
        self.assertIn('PRIVATE reward', text)
        self.assertNotIn('PRIVATE verdict', text)
        self.assertNotIn('runtime', text)
        self.cli('reveal', 'check', review['token'], 'replacement', fails=True)
        copy.write_bytes(b'edited')
        self.cli('approve', 'check', review['token'], 'edited', fails=True)
        self.assertEqual(self.cli('status')['states']['check'], 'stale')

    def test_room_blind_without_visible_media_cannot_approve(self):
        self.board = self.board.with_name('empty.json')
        task = dict(self.task, role='integration', room='P11')
        self.init_plan(dict(goal='缺媒体', tasks={'capture': task}))
        job, _, _ = self.lean('start', 'capture', 'capture')
        self.a.write_text('PRIVATE', encoding='utf-8')
        self.cli('submit', 'capture', job['token'], 'PRIVATE')
        review, text, view = self.lean('review', 'capture', 'observer')
        self.assertNotIn('PRIVATE', text)
        self.assertEqual(view['可见材料'], [])
        self.cli('approve', 'capture', review['token'], 'premature', fails=True)
        self.cli('reject', 'capture', review['token'], '缺媒体', '无法观察', '补采')

    def test_room_blind_receives_no_prompt_or_prior_solution(self):
        self.board = self.board.with_name('blind.json')
        paths = [self.a.with_name(f'PRIVATE_P11_{n}.png') for n in range(13)]
        names = list(map(str, paths))
        task = dict(self.task, role='integration', room='P11', write=names,
                    review=dict(mode='blind', brief='PRIVATE question', read=names))
        self.init_plan(dict(goal='blind', tasks={'capture': task}))
        job, raw, _ = self.lean('start', 'capture', 'capture')
        self.assertNotIn('runtime', raw)
        for i, path in enumerate(paths):
            path.write_bytes(f'frame{i}'.encode())
        self.cli('submit', 'capture', job['token'], 'PRIVATE')
        review, text, view = self.lean('review', 'capture', 'observer')
        self.assertIn('packet', review)
        for forbidden in ('PRIVATE', 'P11', '区域交接', '已确认摘要', 'runtime'):
            self.assertNotIn(forbidden, text + review['message'])
        self.assertEqual(len(view['可见材料']), len(paths))
        for path, name in zip(paths, view['可见材料']):
            alias = Path(name)
            self.addCleanup(alias.unlink, missing_ok=True)
            self.assertNotEqual(alias, path)
            self.assertEqual(alias.read_bytes(), path.read_bytes())
        self.cli('reveal', 'capture', review['token'], 'first impression', fails=True)
        self.cli('approve', 'capture', review['token'], 'independent observation')

    def test_room_maintenance_requires_the_bound_document(self):
        self.board = self.board.with_name('maintenance.json')
        doc = 'production/rooms/world/P11.json'
        base = dict(self.task, role='engineer', phase='maintenance', room='P11',
                    read=[doc], review=dict(mode='peer', brief='核接口'))
        self.init_plan(dict(goal='维护', tasks={'invalid': dict(base, role='director')}), fails=True)
        history = dict(base, read=[doc, 'tools/m8/data/inventory.json'], write=[str(self.b) + '.aux'])
        self.init_plan(dict(goal='维护', tasks={'valid': base, 'history': history,
                                           'bad': dict(base, room='P06', write=[str(self.b)])}))
        self.cli('start', 'bad', 'bad', fails=True)
        self.cli('start', 'history', 'archive', fails=True)
        _, _, raw = self.lean('start', 'valid', 'engineer')
        self.assertEqual(raw['按需读取'], [doc])
        self.assertIn('runtime', raw['房间事实'])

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

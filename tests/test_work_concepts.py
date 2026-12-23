"""Actual projection and separation of draft, implementation and review."""
from pathlib import Path
import sys
import tempfile
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import ROOT, load, save
from work_concepts import run, projections, SEATS
from work_isolate import digest


V2_SHA = '5729836a3395e4b59f5e12534794c0537c623d099878425ab70c4f9a4f41f226'


class Concepts(unittest.TestCase):
    def setUp(self):
        (ROOT / 'build').mkdir(exist_ok=True)
        tmp = tempfile.TemporaryDirectory(dir=ROOT / 'build')
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.base = self.root.relative_to(ROOT).as_posix()
        save(self.root / 'contract.json', dict(entry='d330', goal='d331', abilities=[],
                                               mission=dict(primary='play', mode='solo')))
        save(self.root / 'public.json', {'共同事实': '双向无锁。'})
        (self.root / 'climate.txt').write_text('青色暖光。')
        (self.root / 'focus.txt').touch()
        (self.root / 'intent.md').write_text('保密的区域判断')
        (self.root / 'drafts').mkdir()

    def check_guide(self, folder):
        guide = (folder / 'craft.md').read_text()
        for phrase in ('细化平台前', '人物移动路线骨架', '同时推敲场景结构', '远看整房', '走近看',
                       '平台', '危险', '构图', '造型、数量和走法自定', '不另交'):
            self.assertIn(phrase, guide)

    def test_idea_handoff(self):
        from work_market import issue
        with self.assertRaises(ValueError):
            issue(self.base, 'P19')
        path = self.root / 'expectation.json'
        req = dict(room='P19', quote='私有原话', source='本轮用户', mode='experience', ideas=['parasol'])
        save(path, req)
        with self.assertRaises(ValueError):
            issue(self.base, 'P19')
        focus = '路过时能留意到藏起来的地方。'
        (self.root / 'focus.txt').write_text(focus)
        issued = issue(self.base, 'P19')
        self.assertEqual(issued['craft_version'], 3)
        self.assertEqual(issued, run(self.base, 'P19', 'verify'))
        for seat in SEATS:
            brief = load(self.root / 'packets' / seat / 'brief.json')
            self.check_guide(self.root / 'packets' / seat)
            self.assertEqual(focus, brief['体验'])
            self.assertEqual('可选创意' in brief, seat == 'c')
            for hidden in ('私有原话','本轮用户','parasol','铃禾','P19','兜粉虫'):
                self.assertNotIn(hidden, str(brief))
        save(path, dict(req, quote='修改过'))
        with self.assertRaises(ValueError):
            run(self.base, 'P19', 'verify')

    def test_free_single(self):
        from work_market import issue
        save(self.root / 'expectation.json', dict(room='P19', mode='free', source='测试', quote='自由发挥'))
        issue(self.base, 'P19', single=True)
        brief = load(self.root / 'packet' / 'brief.json')
        self.assertEqual(load(self.root / 'focus.issue.json')['craft_version'], 3)
        self.check_guide(self.root / 'packet')
        self.assertNotIn('可选创意', brief)
        self.assertNotIn('体验', brief)

    def test_legacy_single_handoff_preserves_original_guide(self):
        self.legacy_single(1, '91c3d6016aaa4b346df09746b153e60f9a3db56494e1e30ffe77f0a6affbda11')

    def test_v2_single_handoff_preserves_original_guide(self):
        self.legacy_single(2, V2_SHA)

    def legacy_single(self, version, expected):
        from work_focus import run as focus, ASSIGN
        bag = self.root / 'packet'
        bag.mkdir()
        _, files, sources = next(p for p in projections(self.base, 'P19', 7, craft_version=version)
                                 if p[0] == 'c')
        self.assertEqual(digest(files['craft.md']), expected)
        for name, raw in files.items():
            (bag / name).write_bytes(raw)
        issue = dict(room='P19', seed=7, sources=sources, fork_turns='none',
                     message=ASSIGN, packet={k: digest(v) for k, v in files.items()})
        if version != 1:
            issue['craft_version'] = version
        save(self.root / 'focus.issue.json', issue)
        (self.root / 'draft.md').write_text('旧稿')
        focus(self.base, 'P19', 'freeze')
        focus(self.base, 'P19', 'handoff')
        self.assertEqual(load(self.root / 'focus.issue.json'), issue)
        (bag / 'craft.md').write_text('替换指引')
        with self.assertRaises(ValueError):
            focus(self.base, 'P19', 'handoff')

    def test_v2_trio_preserves_original_guide_and_discovery(self):
        self.second_room()
        issue = dict(room='P02', fork_turns='none', seed='old', packets={}, discovery=2, craft_version=2)
        for seat, files, sources in projections(self.base, 'P02', 'old', craft_version=2):
            folder = self.root / 'packets' / seat
            folder.mkdir(parents=True)
            for key, raw in files.items():
                (folder / key).write_bytes(raw)
            self.assertEqual(digest(files['craft.md']), V2_SHA)
            issue['packets'][seat] = {k: digest(v) for k, v in files.items()}
            issue['sources'] = sources
            (self.root / 'drafts' / (seat + '.md')).write_text('原稿' + seat)
        save(self.root / 'issue.json', issue)
        self.assertEqual(run(self.base, 'P02', 'verify'), issue)
        self.assertEqual(run(self.base, 'P02', 'freeze'), run(self.base, 'P02', 'handoff'))
        self.assertEqual(load(self.root / 'issue.json'), issue)
        (self.root / 'packets/a/craft.md').write_text('替换')
        with self.assertRaises(ValueError):
            run(self.base, 'P02', 'handoff')

    def test_unknown_guide_version_never_falls_back(self):
        for version in (True, 2.0, '3', 999):
            with self.subTest(version=version), self.assertRaisesRegex(ValueError, '未知构思指引'):
                next(projections(self.base, 'P19', 7, craft_version=version))

    def test_opt_in_regional_projection(self):
        import json
        from unittest.mock import patch
        from m10.region import current
        score, key, decision = current()
        rule = score['rules'][0]
        save(self.root / 'regional.json', [rule['id']])
        if not decision['approved']:
            with self.assertRaises(ValueError):
                list(projections(self.base, 'P19', 10))
        fixture = dict(approved=True, sha256=key, source='test', quote='test', verified=[rule['id']])
        with patch('m10.region.current', return_value=(score, key, fixture)):
            for seat, files, hashes in projections(self.base, 'P19', 10):
                self.assertEqual(json.loads(files['brief.json'])['区域规则'], [rule['law']])
                self.assertNotIn(rule['depth'], files['brief.json'].decode())
                self.assertIn('tools/m10/decision.json', hashes)

    def test_concept_only(self):
        self.assertEqual(run(self.base,'P19','prepare'),run(self.base,'P19','verify'))
        baseline = []
        for s in SEATS:
            folder = self.root / 'packets' / s
            contents = ''.join(p.read_text() for p in folder.iterdir())
            for key in ('P19','d330','保密的区域判断','wind_direction','plains_','godot','room.json','技术接口','升空','俯冲怪'):
                self.assertNotIn(key,contents.lower() if key.islower() else contents)
            d = load(folder / 'brief.json')
            self.assertEqual('主动探索' in d.pop('权限'),s=='c')
            d['可用行为范围'].sort()
            baseline.append(d)
        self.assertEqual(baseline,[baseline[0]]*3)
        (self.root / 'packets/c/engine.md').touch()
        with self.assertRaises(ValueError):
            run(self.base,'P19','verify')

    def test_ascent_first_visit_and_one_way_ability(self):
        save(self.root / 'contract.json', dict(entry='d002', goal='d003', abilities=[],
                                               mission=dict(primary='play', mode='solo')))
        (self.root / 'focus.txt').write_text('初次登高，回头能认出走过的地方。')
        run(self.base, 'P03', 'prepare')
        for seat in SEATS:
            source = self.root / 'packets' / seat / 'brief.json'
            data = load(source)
            self.assertEqual(data['首访'], {'从口': 1, '到口': 2, '已有额外能力': []})
            self.assertIn('收藏', data['硬职责']['职责1'])
            space = data['空间与动作']
            self.assertEqual(len(space['轮廓']), 28)
            self.assertEqual(len(space['接口']), 3)
            self.assertTrue(all(not x['条件'] for x in space['接口']))
            self.assertEqual(space['区间通行'], [
                {'从': '区1', '到': '区2', '需要': ['爬墙'], '反向需要': []}])
            self.assertNotIn('房间意图', data)
            for name in ('P03','P13','d017','保密的区域判断'):
                self.assertNotIn(name, source.read_text())
        self.assertTrue(run(self.base, 'P03', 'verify'))

    def test_handoff(self):
        run(self.base,'P19','prepare')
        for s in SEATS:
            with self.assertRaises((ValueError,OSError)):
                run(self.base,'P19','freeze')
            (self.root / 'drafts' / (s+'.md')).write_text('独立稿' + s)
        with self.assertRaises((ValueError,OSError)):
            run(self.base,'P19','handoff')
        self.assertEqual(run(self.base,'P19','freeze'),run(self.base,'P19','handoff'))
        (self.root / 'drafts/b.md').write_text('覆盖')
        with self.assertRaises(ValueError):
            run(self.base,'P19','handoff')

    def test_opening_keeps_first_gun_and_both_ports(self):
        save(self.root / 'contract.json', dict(entry='start', goal='d001', abilities=[],
                                               mission=dict(primary='play', mode='solo')))
        save(self.root / 'public.json', {'共同事实': '醒来无枪，主动取得。'})
        run(self.base, 'P01', 'prepare')
        run(self.base, 'P01', 'verify')
        for seat in SEATS:
            brief = load(self.root / 'packets' / seat / 'brief.json')
            self.assertEqual(len(brief['硬职责']), 2)
            self.assertIn('主动拿枪', brief['硬职责']['职责1'])
            self.assertIn('安全', brief['硬职责']['职责2'])
            self.assertEqual(brief['首访']['从口'], '房内出生')
            self.assertEqual(brief['首访']['已有额外能力'], [])
            self.assertEqual(brief['空间与动作']['接口'][1]['初开侧'], '对侧')
            self.assertNotIn('房间意图', brief)
            self.assertNotIn('只读入口', brief)
            self.assertNotIn('保密的区域判断', str(brief))
            self.assertNotIn('P01', str(brief))

    def test_opening_rejects_return_as_first_visit(self):
        save(self.root / 'contract.json', dict(entry='d223', goal='d001', abilities=[],
                                               mission=dict(primary='play', mode='solo')))
        with self.assertRaises(ValueError):
            run(self.base, 'P01', 'prepare')

    def second_room(self):
        save(self.root / 'contract.json', dict(entry='d001', goal='d002', abilities=[],
                                               mission=dict(primary='play', mode='solo')))
        (self.root / 'focus.txt').write_text('自己察觉还有藏起来的去处。')

    def test_single_commission_gates_handoff(self):
        from work_focus import run as focus
        self.second_room()
        focus(self.base, 'P02', 'prepare')
        bag = self.root / 'packet'
        self.assertEqual({p.name for p in bag.iterdir()}, {'brief.json','flow.md','craft.md'})
        self.assertEqual(len(load(bag / 'brief.json')['硬职责']), 2)
        draft = self.root / 'draft.md'
        draft.write_text('完整构思')
        with self.assertRaises(FileNotFoundError):
            focus(self.base, 'P02', 'handoff')
        focus(self.base, 'P02', 'freeze')
        self.assertEqual(focus(self.base, 'P02', 'handoff'), [str(draft)])
        draft.write_text('封存后更换')
        with self.assertRaises(ValueError):
            focus(self.base, 'P02', 'handoff')
        (bag / 'old.txt').write_text('多余参考')
        with self.assertRaises(ValueError):
            focus(self.base, 'P02', 'handoff')

    def test_second_room_keeps_both_duties_and_all_four_ports(self):
        self.second_room()
        issued = run(self.base, 'P02', 'prepare')
        self.assertEqual(issued['discovery'], 2)
        run(self.base, 'P02', 'verify')
        for seat in SEATS:
            brief = load(self.root / 'packets' / seat / 'brief.json')
            self.assertEqual(len(brief['硬职责']), 2)
            self.assertIn('落稳', brief['硬职责']['职责1'])
            self.assertIn('支路', brief['硬职责']['职责2'])
            self.assertEqual(brief['首访'], {'从口': 1, '到口': 2, '已有额外能力': []})
            ports = brief['空间与动作']['接口']
            self.assertEqual(len(ports), 4)
            self.assertIn('双向无实体锁', ports[2]['发现'])
            self.assertIn('通行判定前记录', ports[2]['发现'])
            condition = brief['条件说明'][ports[2]['条件'][0]]
            self.assertIn('地图永久记住', condition)
            self.assertIn('现场只短暂可见', condition)
            self.assertEqual(brief['体验'], '自己察觉还有藏起来的去处。')
            self.assertNotIn('草叶', str(brief))
            self.assertNotIn('发现', ports[3])
            self.assertEqual(ports[3]['条件'], [])
            self.assertNotIn('房间意图', brief)
            self.assertNotIn('只读入口', brief)
            for private in ('P02', 'P19', 'd009', '保密的区域判断'):
                self.assertNotIn(private, str(brief))

    def test_new_discovery_packet_rejects_omission_and_contradiction(self):
        self.second_room()
        save(self.root / 'public.json', {'共同事实': '接近时草叶永久揭示。'})
        with self.assertRaisesRegex(ValueError, '永久揭示'):
            run(self.base, 'P02', 'prepare')
        save(self.root / 'public.json', {'共同事实': '首访有枪。'})
        (self.root / 'focus.txt').write_text('')
        with self.assertRaisesRegex(ValueError, '指定体验'):
            run(self.base, 'P02', 'prepare')

    def test_legacy_discovery_receipt_verifies_without_rewriting(self):
        self.second_room()
        save(self.root / 'public.json', {'共同事实': '接近时草叶永久揭示。'})
        (self.root / 'focus.txt').write_text('')
        issue = dict(room='P02', fork_turns='none', seed='old', packets={})
        for seat, files, sources in projections(self.base, 'P02', 'old', legacy=True, craft_version=1):
            folder = self.root / 'packets' / seat
            folder.mkdir(parents=True)
            for key, raw in files.items():
                (folder / key).write_bytes(raw)
            issue['packets'][seat] = {k: digest(v) for k, v in files.items()}
            issue['sources'] = sources
        save(self.root / 'issue.json', issue)
        self.assertEqual(run(self.base, 'P02', 'verify'), issue)
        target = self.root / 'packets/a/brief.json'
        self.assertIn('草叶永久揭示', target.read_text())
        target.write_text(target.read_text().replace('永久', '暂时'))
        with self.assertRaises(ValueError):
            run(self.base, 'P02', 'verify')

    def test_second_room_rejects_reverse_entry(self):
        save(self.root / 'contract.json', dict(entry='d002', goal='d001', abilities=[],
                                               mission=dict(primary='play', mode='solo')))
        with self.assertRaises(ValueError):
            run(self.base, 'P02', 'prepare')

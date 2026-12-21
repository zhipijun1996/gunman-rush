"""Actual projection and separation of draft, implementation and review."""
from pathlib import Path
import sys
import tempfile
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import ROOT, load, save
from work_concepts import run, SEATS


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

    def test_second_room_keeps_both_duties_and_all_four_ports(self):
        save(self.root / 'contract.json', dict(entry='d001', goal='d002', abilities=[],
                                               mission=dict(primary='play', mode='solo')))
        run(self.base, 'P02', 'prepare')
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
            self.assertEqual(ports[3]['条件'], [])
            self.assertNotIn('房间意图', brief)
            self.assertNotIn('只读入口', brief)
            for private in ('P02', 'P19', 'd009', '保密的区域判断'):
                self.assertNotIn(private, str(brief))

    def test_second_room_rejects_reverse_entry(self):
        save(self.root / 'contract.json', dict(entry='d002', goal='d001', abilities=[],
                                               mission=dict(primary='play', mode='solo')))
        with self.assertRaises(ValueError):
            run(self.base, 'P02', 'prepare')

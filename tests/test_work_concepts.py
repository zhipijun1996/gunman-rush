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

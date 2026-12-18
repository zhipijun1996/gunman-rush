"""Exercise the optional single-author packet against live world data."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import ROOT, load, save
from work_study import run


class Study(unittest.TestCase):
    def setUp(self):
        (ROOT / 'build').mkdir(exist_ok=True)
        tmp = tempfile.TemporaryDirectory(dir=ROOT / 'build')
        self.addCleanup(tmp.cleanup)
        self.path = Path(tmp.name)
        self.base = self.path.relative_to(ROOT).as_posix()
        self.contract = dict(entry='d004', goal='d005', abilities=[],
                             mission=dict(primary='play', mode='solo'))
        save(self.path / 'contract.json', self.contract)
        save(self.path / 'public.json', {'共同事实': '三口可往返。'})
        (self.path / 'climate.txt').write_text('天高云淡。')
        (self.path / 'intent.md').write_text('不对外的区域判断')

    def test_scoped(self):
        for extra in ({'mission': {}}, {'mission': dict(primary='play', mode='duo')}):
            save(self.path / 'contract.json', self.contract | extra)
            with self.assertRaises(ValueError):
                run(self.base, 'P05', True)
        save(self.path / 'contract.json', self.contract)
        (self.path / 'climate.txt').write_text('P05 旧稿')
        with self.assertRaises(ValueError):
            run(self.base, 'P05', True)
        (self.path / 'climate.txt').write_text('晴。')
        save(self.path / 'public.json', {'共同事实': '可往返。', '稿件': '外带'})
        with self.assertRaises(ValueError):
            run(self.base, 'P05', True)

    def test_issued_copy(self):
        record = run(self.base, 'P05', True)
        self.assertEqual(record, run(self.base, 'P05'))
        self.assertEqual(record['fork_turns'], 'none')
        self.assertEqual(set(record['files']), {'brief.json', 'flow.md', 'SKILL.md'})
        desk = self.path / 'desk'
        brief = desk / 'brief.json'
        self.assertTrue(load(brief)['成熟事实'])
        for forbidden in ('P05', 'd004', 'd005', '不对外的区域判断'):
            self.assertNotIn(forbidden, brief.read_text())
        with self.assertRaises(ValueError):
            run(self.base, 'P05', True)
        stray = desk / 'history.md'
        stray.touch()
        with self.assertRaises(ValueError):
            run(self.base, 'P05')
        stray.unlink()
        initial = brief.read_bytes()
        brief.write_bytes(initial + b' ')
        with self.assertRaises(ValueError):
            run(self.base, 'P05')
        brief.write_bytes(initial)
        (self.path / 'climate.txt').write_text('夜色。')
        with self.assertRaises(ValueError):
            run(self.base, 'P05')

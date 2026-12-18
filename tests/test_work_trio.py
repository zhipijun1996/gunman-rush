"""Check the new author's actual isolated inputs, not descriptions of the inputs."""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import ROOT, load, save
from work_trio import run


class Trio(unittest.TestCase):
    def setUp(self):
        (ROOT / 'build').mkdir(exist_ok=True)
        temp = tempfile.TemporaryDirectory(dir=ROOT / 'build')
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.base = self.root.relative_to(ROOT).as_posix()
        save(self.root / 'contract.json', dict(entry='d004', goal='d005', abilities=[],
                                              mission=dict(primary='play', mode='solo')))
        save(self.root / 'public.json', {'共同事实': '三口可往返。'})
        (self.root / 'climate.txt').write_text('清晨远处有云。')
        (self.root / 'intent.md').write_text('不派给作者的区域旅程')
        (self.root / 'focus.txt').touch()
        self.desk = self.root / 'packets'

    def test_same_information_except_permission(self):
        batch = run(self.base, 'P05', True)
        self.assertEqual(batch['fork_turns'], 'none')
        self.assertEqual(batch, run(self.base, 'P05'))
        briefs = []
        rights = []
        for key in ('red', 'blue', 'green'):
            p = self.desk / key / 'brief.json'
            for token in ('不派给作者', 'P05', 'd004', 'd005', '区域旅程', '体验条件'):
                self.assertNotIn(token, p.read_text())
            item = load(p)
            rights.append(item.pop('创作权限'))
            briefs.append(item)
        self.assertEqual(rights[0], rights[1])
        self.assertNotEqual(rights[0], rights[2])
        self.assertEqual(briefs, [briefs[0]] * 3)
        with self.assertRaises(ValueError):
            run(self.base, 'P05', True)

    def test_early_leak_and_version_checks(self):
        focus = self.root / 'focus.txt'
        focus.write_text('P05 旧稿')
        with self.assertRaises(ValueError):
            run(self.base, 'P05', True)
        focus.write_text('渐渐紧张。')
        run(self.base, 'P05', True)
        self.assertEqual(load(self.desk / 'blue/brief.json')['体验条件'], '渐渐紧张。')
        for path in (self.root / 'intent.md', focus, self.desk / 'red/flow.md'):
            initial = path.read_bytes()
            path.write_bytes(initial + b' ')
            with self.assertRaises(ValueError):
                run(self.base, 'P05')
            path.write_bytes(initial)
        (self.desk / 'green/other.json').touch()
        with self.assertRaises(ValueError):
            run(self.base, 'P05')

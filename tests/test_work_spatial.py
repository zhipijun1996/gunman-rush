"""Anonymous graphics, advisor separation and creative evidence integrity."""
from pathlib import Path
import unittest

import test_dispatch_selection as fixture
import dispatch
import work_spatial as spatial


class SpatialReview(unittest.TestCase):
    def setUp(self):
        self.base = fixture.RoomSelection()
        self.addCleanup(self.base.doCleanups)
        self.base.setUp()
        self.group = self.base.group
        self.paths = self.base.concepts()
        for i, p in enumerate(self.paths + [self.base.draft]):
            Path(p).with_suffix('.svg').write_text(
                f'<svg xmlns="{spatial.NS}" viewBox="0 0 10 10"><circle r="{i+1}"/></svg>')
        self.contract = self.base.root / 'visit.json'
        dispatch.save(self.contract, dict(entry='d005', goal='d006', abilities=[]))

    def cmd(self, *args):
        return spatial.run(spatial.parser().parse_args([str(self.group), *map(str, args)]))

    def freeze(self):
        self.cmd('freeze', 'P06', *self.paths, '--contract', self.contract)

    def file(self, name, data=None):
        path = self.base.root / name
        path.write_bytes(data if data is not None else name.encode())
        return path

    def advise(self):
        self.freeze()
        self.base.observe()
        self.cmd('expose')
        self.cmd('advise', self.file('first.md'), self.file('second.md'))
        self.base.distill()

    def test_static_subset(self):
        path = Path(self.paths[0]).with_suffix('.svg')
        original = path.read_text()
        for fragment in ['<script/>', '<text>name</text>', '<!--name-->', '<style/>', '<use/>',
                         '<g id="author"/>', '<circle onload="alert()"/>', '<rect fill="url(#x)"/>']:
            path.write_text(original.replace('</svg>', fragment + '</svg>'))
            with self.assertRaises(ValueError):
                self.freeze()
        path.write_text(Path(self.paths[1]).with_suffix('.svg').read_text())
        with self.assertRaises(ValueError):
            self.freeze()

    def test_anonymous_pairs(self):
        self.freeze()
        with self.assertRaises(ValueError):
            self.cmd('expose')
        self.base.observe()
        self.cmd('expose')
        for role in ('composition', 'challenge'):
            folder = self.group / role
            self.assertEqual(len(list(folder.iterdir())), 9)
            self.assertEqual('首访' in dispatch.load(folder / 'facts.json'), role == 'challenge')
            for p in folder.glob('*.md'):
                text = p.read_text()
                self.assertEqual('首访' in text, role == 'challenge')
                i = int(text.splitlines()[0].strip()[-2:])
                self.assertIn(f'r="{i+1}"', p.with_suffix('.svg').read_text())
        (self.group / 'composition' / 'answer.md').write_text('leak')
        with self.assertRaises(ValueError):
            self.cmd('status')

    def test_old_selection_cannot_bypass(self):
        self.freeze()
        self.base.observe()
        self.base.distill()
        self.base.rework()
        self.base.decide()
        with self.assertRaises(ValueError):
            self.cmd('layout', self.file('plan'), self.file('feasibility'))

    def build(self, name):
        return self.cmd('build', name, self.file(name),
                        self.file(name+'.webm', b'\x1aE\xdf\xa3'+name.encode()),
                        self.file(name+'.png', b'\x89PNG\r\n\x1a\n'+name.encode()))

    def report(self, version, role, verdict='pass', reviewer=None):
        path = self.base.root / (version['version']+role+'.json')
        dispatch.save(path, dict(fingerprint=version['fingerprint'], role=role, notes='检查'+role,
                                 reviewer=reviewer or role, verdict=verdict))
        return self.cmd('review', path)

    def test_review_and_rework(self):
        self.advise()
        self.cmd('rework', self.base.draft)
        self.base.decide()
        self.cmd('layout', self.file('plan'), self.file('feasibility'))
        first = self.build('one')
        self.assertEqual(first['creative'], 'pending')
        self.report(first, 'art_review', 'rework')
        self.assertEqual(self.cmd('status')['creative'], 'rework')
        second = self.build('two')
        with self.assertRaises(ValueError):
            self.report(first, 'director')
        self.report(second, 'director')
        with self.assertRaises(ValueError):
            self.report(second, 'art_review', reviewer='director')
        self.report(second, 'art_review')
        self.assertEqual(self.cmd('status')['creative'], 'pending')
        self.assertEqual(self.report(second, 'gameplay_review')['creative'], 'pass')
        for path in [self.group / 'revision.svg', self.base.root / 'one.webm', self.base.root / 'two.png']:
            prior = path.read_bytes()
            path.write_bytes(b'changed')
            with self.assertRaises(ValueError):
                self.cmd('status')
            path.write_bytes(prior)


if __name__ == '__main__':
    unittest.main()

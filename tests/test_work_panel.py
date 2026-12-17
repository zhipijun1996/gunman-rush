"""Compare six unique pairs without widening the normal four-author workflow."""
import unittest
from pathlib import Path
import test_dispatch_selection as fixture
import dispatch
import work_panel
import work_spatial


class Panel(unittest.TestCase):
    def setUp(self):
        self.lab = fixture.RoomSelection()
        self.addCleanup(self.lab.doCleanups)
        self.lab.setUp()
        self.root = self.lab.root
        self.contract = self.root / 'visit.json'
        dispatch.save(self.contract, dict(entry='d005', goal='d006', abilities=[]))
        self.paths = self.lab.concepts(6)
        for i, path in enumerate(self.paths + [self.lab.draft]):
            Path(path).with_suffix('.svg').write_text(
                f'<svg xmlns="{work_spatial.NS}" viewBox="0 0 10 10"><circle r="{i+1}"/></svg>')
        self.a, self.b = self.root/'a', self.root/'b'
        self.freeze(self.a, self.paths[:4])

    def cmd(self, folder, *args):
        return work_spatial.run(work_spatial.parser().parse_args(list(map(str, (folder, *args)))))

    def freeze(self, folder, paths):
        self.cmd(folder, 'freeze', 'P06', *paths, '--contract', self.contract, '--counter')

    def combine(self):
        return work_panel.combine(str(self.lab.group), str(self.a), str(self.b))

    def test_controls_and_sequence(self):
        self.freeze(self.b, self.paths[2:])
        old = {p: p.read_bytes() for q in (self.a, self.b) for p in q.rglob('*') if p.is_file()}
        self.assertEqual(self.combine()['count'], 6)
        g = self.lab.group
        state = dispatch.load(g/'spatial.json')
        self.assertEqual(sorted(map(len, state['origins'].values())), [1, 1, 1, 1, 2, 2])
        self.assertEqual(len(list((g/'outline').iterdir())), 12)
        self.assertFalse((g/'details').exists())
        names = [self.root/f'{name}.json' for name in ('initial', 'reading', 'space', 'play')]
        first, reading, space, play = names
        def notes(prefix):
            return {n: prefix+n for n in state['origins']}
        for path in (first, space, play):
            dispatch.save(path, notes(path.stem))
        with self.assertRaisesRegex(ValueError, '逐案记录'):
            self.lab.run_cmd('observe', observation='{"01":"only"}')
        self.assertFalse((g/'details').exists())
        self.lab.run_cmd('observe', observation=first.read_text())
        self.cmd(g, 'expose')
        with self.assertRaises(ValueError):
            self.cmd(g, 'advise', space, play)
        with self.assertRaises(ValueError):
            self.lab.run_cmd('reject', reason='premature')
        dispatch.save(reading, dict(base='01', reason='try', readings={'01':'only'}))
        with self.assertRaises(ValueError):
            self.cmd(g, 'independent', first, reading)
        dispatch.save(reading, dict(base='01', reason='try', readings=notes('judgment')))
        self.cmd(g, 'independent', first, reading)
        with self.assertRaises(ValueError):
            self.cmd(g, 'independent', first, reading)
        self.cmd(g, 'advise', space, play)
        self.lab.distill(**self.lab.synthesis(6))
        self.cmd(g, 'rework', self.lab.draft)
        self.lab.decide()
        self.assertEqual(self.cmd(g, 'status')['selection'], 'selected')
        self.assertTrue(all(path.read_bytes() == data for path,data in old.items()))
        reading.write_text('changed')
        with self.assertRaises(ValueError):
            self.cmd(g, 'status')

    def test_never_write_inside_a_source(self):
        self.freeze(self.b, self.paths[2:])
        with self.assertRaisesRegex(ValueError, '来源批次'):
            work_panel.combine(str(self.a / 'extra'), str(self.a), str(self.b))
        self.assertFalse((self.a / 'extra').exists())

    def test_same_text_altered_art(self):
        Path(self.paths[2]).with_suffix('.svg').write_text(Path(self.paths[0]).with_suffix('.svg').read_text())
        self.freeze(self.b, self.paths[2:])
        with self.assertRaisesRegex(ValueError, '不同图稿'):
            self.combine()

    def test_no_six_author_shortcut_or_wrong_overlap(self):
        with self.assertRaises(ValueError):
            self.freeze(self.root/'wrong', self.paths)
        self.freeze(self.b, self.paths[1:5])
        with self.assertRaisesRegex(ValueError, '六份不同'):
            self.combine()

    def test_visits_must_match(self):
        dispatch.save(self.contract, dict(entry='d006', goal='d005', abilities=[]))
        self.freeze(self.b, self.paths[2:])
        with self.assertRaisesRegex(ValueError, '来向'):
            self.combine()

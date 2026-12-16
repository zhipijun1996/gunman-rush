"""Blind review ordering, version integrity and production handoff."""
from pathlib import Path
import sys
import tempfile
from types import SimpleNamespace
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import dispatch
import work_selection as selection


class RoomSelection(unittest.TestCase):
    def setUp(self):
        Path('build').mkdir(exist_ok=True)
        folder = tempfile.TemporaryDirectory(dir='build')
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name).resolve().relative_to(dispatch.ROOT)
        self.group = self.root / 'group'
        self.manifest = self.group / 'group.json'
        self.candidates = []
        for i in range(4):
            p = self.root / f'author{i}.json'
            dispatch.save(p, dict(title=f'DRAFT{i}', idea='IDEA', visit='A', revisit='B', risk='C',
                                  ground=[[0, 300+i*50, 300, 200]], ledges=[], lifts=[],
                                  route=[[10, 10], [20, 20]], shots=[[30, 30], [40, 40], [50, 50]],
                                  **{'return': []}))
            self.candidates.append(str(p))

    def run_cmd(self, action, **params):
        return selection.run(SimpleNamespace(folder=str(self.group), room='P06', action=action, **params))

    def freeze(self):
        self.run_cmd('freeze', candidates=self.candidates)

    def observe(self):
        self.run_cmd('observe', observation='FIRST_VIEW')

    def concepts(self, count=4):
        paths = []
        for i in range(count):
            path = self.root / f'author{i}.md'
            path.write_text(f'    出口{i}\n入口 ↗\n---\n首访要绕行{i}\n回程较快\n')
            paths.append(str(path))
        return paths

    def test_concept_review_and_handoff(self):
        for count in (4, 12):
            with self.subTest(count=count):
                self.group = self.root / f'group{count}'
                manifest = self.group / 'group.json'
                candidates = self.concepts(count)
                self.run_cmd('freeze_concepts', candidates=candidates)
                names = {f'{i:02}.md' for i in range(1, count + 1)}
                outline, details = self.group / 'outline', self.group / 'details'
                self.assertEqual({p.name for p in outline.iterdir()}, names)
                for p in outline.iterdir():
                    self.assertTrue(p.read_text().startswith('    出口'))
                    self.assertNotIn('首访', p.read_text())
                self.assertNotIn('author', manifest.read_text())
                with self.assertRaises(ValueError):
                    self.run_cmd('observe', observation=' ')
                with self.assertRaises(ValueError):
                    self.run_cmd('select', code='01', reason='early')
                self.assertFalse(details.exists())
                self.observe()
                self.assertEqual({p.name for p in details.iterdir()}, names)
                self.assertEqual({((outline / name).read_text(), (details / name).read_text())
                                  for name in names},
                                 {tuple(Path(p).read_text().rstrip().split('\n---\n')) for p in candidates})
                with self.assertRaises(ValueError):
                    self.run_cmd('select', code=f'{count + 1:02}', reason='unknown')
                code = f'{count:02}'
                result = self.run_cmd('select', code=code, reason='best')
                self.assertEqual(len(result['archived']), count - 1)
                path, _ = selection.selected(manifest, 'P06')
                self.assertEqual(dispatch.load(path), dict(outline=(outline / f'{code}.md').read_text(),
                                                           details=(details / f'{code}.md').read_text()))
                dispatch.save(path, {'changed': True})
                with self.assertRaises(ValueError):
                    selection.selected(manifest, 'P06')

    def test_character_map_fences_preserve_indent(self):
        file = self.root / 'sketch.md'
        file.write_text('```text\n    壁\n  ╱  ╲\n```\n---\n回访')
        self.assertEqual(selection.concept(file)['outline'], '    壁\n  ╱  ╲')

    def test_concept_limits_and_anonymity(self):
        paths = self.concepts(12)
        for invalid in (paths[:3], paths[:5], paths + paths[:1], paths[:3] + paths[:1], self.candidates):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                self.run_cmd('freeze_concepts', candidates=invalid)
        for invalid in ('无分隔线', '一 --- 二', '一\n---\n二\n---\n三', '一\n---\n ',
                        '---\n二', '# 标题\n一\n---\n二', '一\n---\n作者：甲',
                        '{"title":"test"}\n---\n二', '一\n---\n[1]', '一\n---\n站在 (-10, 20)',
                        '落点 x=30\n---\n二', '宽 100px\n---\n二'):
            Path(paths[0]).write_text(invalid)
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                self.run_cmd('freeze_concepts', candidates=paths[:4])
        self.assertFalse(any(self.group.iterdir()))

    def test_concept_tampering(self):
        self.run_cmd('freeze_concepts', candidates=self.concepts())
        for filename, changed in [('outline/01.md', '换图'), ('private/01.json', '{}')]:
            p = self.group / filename
            original = p.read_text()
            p.write_text(changed)
            with self.assertRaises(ValueError):
                self.observe()
            p.write_text(original)
        self.assertFalse((self.group / 'details').exists())
        self.observe()
        state = dispatch.load(self.manifest)
        dispatch.save(self.manifest, dict(state, observation='替换初读'))
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='02', reason='stale')
        dispatch.save(self.manifest, state)
        (self.group / 'details/03.md').write_text('新说明')
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='02', reason='stale')

    def test_blind_release_single_winner_and_stale_decision(self):
        self.freeze()
        self.assertFalse((self.group / 'details').exists())
        for path in (self.group / 'outline').glob('*.svg'):
            for hidden in ('author', 'DRAFT', 'IDEA', 'polyline points="10,10'):
                self.assertNotIn(hidden, path.read_text())
        t = dict(role='level', room='P06', selection=str(self.manifest), read=[], write=['example'],
                 review={'mode': 'peer'}, brief='deepen', rules=[], free='path', accept='test')
        with self.assertRaises(ValueError):
            dispatch.inputs(t)
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='01', reason='early')
        self.observe()
        with self.assertRaises(ValueError):
            self.observe()
        self.assertEqual(len(list((self.group / 'details').glob('*.svg'))), 16)
        self.assertEqual(len(self.run_cmd('select', code='01', reason='reason')['archived']), 3)
        info = dispatch.inputs(t)
        body = dispatch.packet(t, info)
        self.assertIn('selected.json', body)
        for secret in ['group.json', 'DRAFT', 'FIRST_VIEW', 'reason', 'archived']:
            self.assertNotIn(secret, body)
        with self.assertRaises(ValueError):
            selection.selected(self.manifest, 'P05')
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='02', reason='again')
        dispatch.save(self.group / 'selected.json', {'changed': True})
        self.assertFalse(dispatch.fresh(t, {'state': 'working', 'input': dispatch.digest(info)}))

    def test_tamper_and_duplicates(self):
        with self.assertRaises(ValueError):
            self.run_cmd('freeze', candidates=self.candidates[:3] + self.candidates[:1])
        self.freeze()
        p = self.group / 'outline/01.svg'
        original = p.read_text()
        p.write_text('changed')
        with self.assertRaises(ValueError):
            self.observe()
        p.write_text(original)
        self.observe()
        (self.group / 'details/01.json').write_text('{}')
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='01', reason='wrong version')

    def test_revise_and_reject_do_not_release_graybox(self):
        for action in ('revise', 'reject'):
            for mode, candidates in [('freeze', self.candidates), ('freeze_concepts', self.concepts())]:
                self.group = self.root / mode / action
                self.run_cmd(mode, candidates=candidates)
                self.observe()
                self.run_cmd(action, code='01', reason='samey')
                self.assertFalse((self.group / 'selected.json').exists())
                with self.assertRaises(ValueError):
                    selection.selected(self.group / 'group.json')


if __name__ == '__main__':
    unittest.main()

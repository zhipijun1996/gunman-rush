"""Blind review ordering, version integrity and production handoff."""
import json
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

    def test_separate_prompts(self):
        brief, prompts = self.root / 'brief.txt', self.root / 'directions.json'
        brief.write_text('独立创作')
        directions = ['完全自由', 'MUSIC', 'LIFE', 'SHAPE']
        dispatch.save(prompts, directions)
        self.run_cmd('prepare', brief=str(brief), directions=str(prompts))
        for i, prompt in enumerate(directions):
            packet = dispatch.load(self.group / f'{i}.json')
            self.assertEqual(packet['fork_turns'], 'none')
            message = packet['message']
            self.assertEqual(json.loads(message)['入场角色中心坐标']['d005'], [934, 1638])
            for word in ('d005', 'ground_speed', 'level-ideation', 'ideation.md', prompt):
                self.assertIn(word, message)
            for word in (set(directions) - {prompt}) | {'game_design.md', 'entities', 'P14', 'source'}:
                self.assertNotIn(word, message)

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
            self.group = self.root / action
            self.freeze()
            self.observe()
            self.run_cmd(action, code='01', reason='samey')
            with self.assertRaises(ValueError):
                selection.selected(self.group / 'group.json')


if __name__ == '__main__':
    unittest.main()

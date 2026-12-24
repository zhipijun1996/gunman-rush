"""Archive receipts are checked even without the original film. A match never approves."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import work_rounds as rounds
from work_synthesis import serialize, sha256, synthesis


class Synthesis(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.enterContext(patch('dispatch.ROOT', self.root))
        self.base = 'build/round'
        desk, player = self.root / self.base, self.root / 'media'
        desk.mkdir(parents=True)
        player.mkdir()
        (desk / 'issue.json').write_text('{"issued":true}')
        for phase in rounds.ROUNDS:
            for name in rounds.STILLS if phase == 'still' else rounds.EXTRA:
                (player / name).write_text('{}' if name == 'rules.json' else name)
            if phase == 'still':
                rounds.run(self.base, 'prepare', room='bird', region='tree', folder=player)
            else:
                rounds.run(self.base, 'motion', folder=player)
            for side, actor in [('room', 'bird'), ('region', 'tree')]:
                note = dict.fromkeys(rounds.IDS, phase + actor)
                note.update(pick='none', why=side)
                (desk / f'{side}-{phase}.json').write_bytes(serialize(note))
                rounds.run(self.base, 'seal', phase=phase, side=side, actor=actor)
        result = rounds.run(self.base, 'verify', folder=player)
        for path in player.iterdir():
            path.unlink()
        self.archive = self.root / 'history.zip'
        self.entries = {self.base + '/' + p.name: p.read_bytes() for p in desk.iterdir()}
        self.entries['lab/final.json'] = serialize(result)
        self.pack(self.entries)
        for name in ('decision/room.md', 'decision/region.md', 'decision/seed.md',
                     'decision/room-final.md', 'decision/region-final.md', 'design/plan.md',
                     'qa/first.md', 'qa/gameplay.md', 'final/extra.mp4',
                     *(f'final/{i}.{ext}' for i in ['02', '03', '04'] for ext in ['mp4', 'png'])):
            path = self.root / name
            path.parent.mkdir(exist_ok=True)
            path.write_text(name)
        self.mandate = dict(authorization='获用户委托', action='rework', sources=['02', '03'],
                            author=None, successor='maker')
        self.proof = dict(revision='04', conditions='同一入口，同样能力', first='new',
                          gameplay='peer', extra=['extra.mp4'])

    def pack(self, entries):
        with ZipFile(self.archive, 'w') as out:
            for name, raw in entries.items():
                out.writestr(name, raw)
        self.checksum = sha256(self.archive.read_bytes())

    def step(self, command, **updates):
        inputs = {'handoff': self.mandate, 'compare': self.proof, 'verify': {}}[command]
        return synthesis(self.root, self.archive, self.checksum, self.base, command, **(inputs | updates))

    def test_archive_binding_and_individual_receipts(self):
        self.checksum = '0' * 64
        with self.assertRaisesRegex(ValueError, '摘要'):
            self.step('handoff')
        for key, raw in self.entries.items():
            with self.subTest(key=key):
                self.pack(self.entries | {key: raw + b' '})
                with self.assertRaises(ValueError):
                    self.step('handoff')
        self.pack({k: v for k, v in self.entries.items() if not k.endswith('room-motion.json')})
        with self.assertRaises(KeyError):
            self.step('handoff')
        self.assertFalse((self.root / 'decision/handoff.json').exists())

    def test_valid_individual_seals_but_wrong_transition(self):
        name = self.base + '/motion.json'
        link = json.loads(self.entries[name])
        link['still']['room'] = link['still']['region']
        self.entries[name] = serialize(link)
        for side in rounds.SIDES:
            seal = self.base + '/' + side + '-motion.json.seal.json'
            self.entries[seal] = serialize(dict(json.loads(self.entries[seal]), stage=rounds.digest(link)))
        self.pack(self.entries)
        with self.assertRaisesRegex(ValueError, '静评与动评'):
            self.step('handoff')

    def test_stop_and_select_without_reworking(self):
        for change in [dict(authorization=' '), dict(action='direct', successor=None),
                       dict(action='reject', successor=None), dict(sources=['04']),
                       dict(sources=[]), dict(successor=None), dict(author='writer'), dict(successor='tree')]:
            with self.assertRaises(ValueError):
                self.step('handoff', **change)
        self.step('handoff', action='direct', sources=['02'], successor=None)
        with self.assertRaises(ValueError):
            self.step('compare')
        self.assertFalse(self.step('verify')['approved'])
        with self.assertRaises(FileExistsError):
            self.step('handoff')

    def test_return_all(self):
        self.step('handoff', action='reject', sources=[], successor=None)
        self.assertNotIn('comparison', self.step('verify'))

    def test_fresh_review_and_new_version_required(self):
        with self.assertRaises(ValueError):
            self.step('compare')
        self.step('handoff', successor=None, author='maker', sources=['02'])
        with self.assertRaises(ValueError):
            self.step('verify')
        for change in [dict(revision='03'), dict(conditions=' '), dict(first='maker'),
                       dict(first='bird'), dict(gameplay='new'), dict(extra=['../seed.md'])]:
            with self.assertRaises(ValueError):
                self.step('compare', **change)
        (self.root / 'final/04.mp4').write_text('final/02.mp4')
        with self.assertRaises(ValueError):
            self.step('compare')
        (self.root / 'qa/gameplay.md').unlink()
        with self.assertRaises(ValueError):
            self.step('compare')

    def test_every_indexed_file_is_bound(self):
        start = self.step('handoff')
        result = self.step('compare')
        self.assertEqual(result, self.step('verify'))
        self.assertEqual(result['handoff'], start['handoff'])
        self.assertFalse(result['approved'] or result['original_media_checked'])
        for folder in ('decision', 'design', 'qa', 'final'):
            for path in (self.root / folder).iterdir():
                with self.subTest(path=path):
                    raw = path.read_bytes()
                    path.write_bytes(raw + b' ')
                    with self.assertRaises(ValueError):
                        self.step('verify')
                    path.write_bytes(raw)


if __name__ == '__main__':
    unittest.main()

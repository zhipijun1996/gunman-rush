"""Two independent rounds, using only synthetic files outside the checkout."""
import io
import json
from pathlib import Path
import runpy
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import work_rounds as rounds


class RoundsTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name).resolve()
        self.enterContext(patch('dispatch.ROOT', root))
        self.base = 'build/example'
        self.root = root / self.base
        self.root.mkdir(parents=True)
        self.issue = self.root / 'issue.json'
        self.issue.write_text('{"issued":1}')
        self.folder = root / 'media'
        self.folder.mkdir()
        for name in rounds.STILLS:
            (self.folder / name).write_text(name)
        self.actors = dict(room='one', region='two')

    def prepare(self):
        return rounds.run(self.base, 'prepare', folder=self.folder, **self.actors)

    def add_motion(self):
        for name in rounds.EXTRA:
            (self.folder / name).write_text('{}' if name == 'rules.json' else name)

    def motion(self):
        return rounds.run(self.base, 'motion', folder=self.folder)

    def verify(self):
        return rounds.run(self.base, 'verify', folder=self.folder)

    def sign(self, phase, side):
        return rounds.run(self.base, 'seal', phase=phase, side=side, actor=self.actors[side])

    def seal(self, phase, side):
        report = dict.fromkeys(rounds.IDS, '白话意见 ' + side)
        report.update(pick='01' if phase == 'still' else 'none', why='改选理由 ' + side)
        (self.root / f'{side}-{phase}.json').write_text(json.dumps(report))
        return self.sign(phase, side)

    def both_still(self):
        self.prepare()
        for side in rounds.SIDES:
            self.seal('still', side)
        self.add_motion()

    def complete(self):
        self.both_still()
        self.motion()
        for side in rounds.SIDES:
            self.seal('motion', side)
        return self.verify()

    def test_single_still_then_motion(self):
        self.issue.write_text(json.dumps(dict(mode='single', draft='3'*64, build='4'*64)))
        with self.assertRaises(ValueError):
            self.prepare()
        for k in ('02','03'):
            (self.folder / (k+'.png')).unlink()
        self.prepare()
        for phase in rounds.ROUNDS:
            if phase=='motion':
                (self.folder/'01.mp4').write_text('real input')
                (self.folder/'rules.json').write_text('{}')
                self.motion()
            for side in rounds.SIDES:
                p = self.root / (side+'-'+phase+'.json')
                p.write_text(json.dumps({'01':'疑问','pick':'03','why':'不存在'}))
                with self.assertRaises(ValueError):
                    self.sign(phase,side)
                p.write_text(json.dumps({'01':'原话','pick':'none','why':'退回'}))
                self.sign(phase,side)
        self.assertFalse(self.verify()['approved'])

    def test_shooting_questions_only(self):
        self.prepare()
        for side in rounds.SIDES:
            with self.assertRaises((OSError, ValueError)):
                rounds.run(self.base, 'probes')
            review = dict.fromkeys(rounds.IDS, '私密意见')
            review.update(pick='03', why='不能透露', probe={'01':'试直走'})
            (self.root / f'{side}-still.json').write_text(json.dumps(review))
            self.sign('still', side)
        self.assertEqual(rounds.run(self.base, 'probes'), {'01':['试直走'],'02':[],'03':[]})
        self.add_motion()
        self.motion()
        with self.assertRaises(ValueError):
            rounds.run(self.base, 'probes')

    def test_independent_seals_then_disclosure(self):
        batch = self.prepare()['batch']
        with self.assertRaises(ValueError):
            self.prepare()
        for phase in rounds.ROUNDS:
            with self.assertRaises(ValueError):
                rounds.run(self.base, 'seal', phase=phase, side='room', actor='two')
            (self.root / f'room-{phase}.json').write_bytes(b'\xff')
            first = self.seal(phase, 'region')
            with self.assertRaises(ValueError):
                self.sign(phase, 'region')
            if phase == 'still':
                self.add_motion()
                with self.assertRaisesRegex(ValueError, '尚未齐全'):
                    self.motion()
                for name in rounds.EXTRA:
                    (self.folder / name).unlink()
            else:
                with self.assertRaisesRegex(ValueError, '尚未齐全'):
                    self.verify()
            second = self.seal(phase, 'room')
            self.assertNotIn('白话意见', str([first, second]))
            if phase == 'still':
                self.add_motion()
                self.assertNotIn('白话意见', str(self.motion()))
                with self.assertRaises(OSError):
                    self.motion()
        result = self.verify()
        self.assertFalse(result['selected'] or result['approved'])
        self.assertEqual(result['batch'], batch)
        for side in rounds.SIDES:
            self.assertEqual(result['still'][side]['pick'], '01')
            self.assertEqual(result['motion'][side]['pick'], 'none')
            self.assertEqual(result['motion'][side]['why'], '改选理由 ' + side)

    def test_cli_only_verify_prints_reports(self):
        def call(*args):
            argv = [str(Path(rounds.__file__)), self.base, *args]
            with patch('sys.argv', argv), patch('sys.stdout', new_callable=io.StringIO) as out:
                runpy.run_path(argv[0], run_name='__main__')
            return json.loads(out.getvalue())

        folder = str(self.folder)
        summary = {'batch', 'approved', 'selected'}
        self.assertEqual(set(call('prepare', 'one', 'two', folder)), summary)
        report = dict.fromkeys(rounds.IDS, '看法')
        for phase in rounds.ROUNDS:
            if phase == 'motion':
                self.add_motion()
                self.assertEqual(set(call('motion', folder)), summary | {'motion'})
            for side, actor in self.actors.items():
                report.update(pick='03', why=phase + side)
                (self.root / f'{side}-{phase}.json').write_text(json.dumps(report))
                sealed = call('seal', phase, side, actor)
                self.assertEqual(set(sealed), summary | {'phase', 'sealed'})
                self.assertEqual(set(sealed['sealed']), {side})
        verified = call('verify', folder)
        self.assertEqual(verified['motion']['region'], report)
        self.assertEqual(verified['still']['room']['why'], 'stillroom')

    def test_every_byte_locked(self):
        self.complete()
        for path in (*self.root.iterdir(), *self.folder.iterdir()):
            with self.subTest(name=path.name):
                original = path.read_bytes()
                path.write_bytes(original + b' ')
                with self.assertRaises(ValueError):
                    self.verify()
                path.write_bytes(original)

    def test_batch_cannot_reuse_receipts_even_with_same_paths(self):
        old = self.complete()
        path = self.root / 'room-still.json.seal.json'
        receipt = path.read_bytes()
        for item in self.root.iterdir():
            if item != self.issue:
                item.unlink()
        for name in rounds.EXTRA:
            (self.folder / name).unlink()
        new = self.complete()
        self.assertNotEqual(old['batch'], new['batch'])
        path.write_bytes(receipt)
        with self.assertRaises(ValueError):
            self.verify()

    def test_registration_and_early_reviews(self):
        with self.assertRaises(ValueError):
            rounds.run(self.base, 'prepare', folder=self.folder, room='a', region='a')
        for raw in ('{}', '[]', '{"x":NaN}', '{"x":0,"x":1}'):
            self.issue.write_text(raw)
            with self.assertRaises(ValueError):
                self.prepare()
        self.issue.write_text('{"issued":2}')
        early = self.root / 'region-motion.json'
        early.write_text('{}')
        with self.assertRaises(ValueError):
            self.prepare()
        early.unlink()
        self.both_still()
        early.write_text('{}')
        for action in (self.motion, self.verify, lambda: self.sign('motion', 'region')):
            with self.assertRaises((ValueError, OSError)):
                action()

    def test_report_validation(self):
        self.prepare()
        sample = '{"01":"a","02":"b","03":"c","pick":"02","why":"d"}'
        for raw in ('{}', '[]', sample.replace('"d"', '" "'), sample.replace('"d"', '0'),
                    sample.replace(':"02"', ':"04"'), sample.replace('"03"', '"02"'),
                    sample.replace('"03"', '"04"'), sample.replace('{', '{"extra":1,')):
            (self.root / 'room-still.json').write_text(raw)
            with self.assertRaises(ValueError):
                self.sign('still', 'room')

    def test_only_anonymous_regular_files(self):
        for folder in ('media', self.folder / '..' / 'media', self.folder / 'alias'):
            with self.assertRaises(ValueError):
                rounds.run(self.base, 'prepare', folder=folder, **self.actors)
        path = self.folder / '01.png'
        path.write_bytes(b'')
        with self.assertRaises(ValueError):
            self.prepare()
        for link in (path.symlink_to, path.hardlink_to):
            path.unlink()
            link(self.issue)
            with self.assertRaises(ValueError):
                self.prepare()
        path.unlink()
        path.write_bytes(b'png')
        self.add_motion()
        with self.assertRaises(ValueError):
            self.prepare()

    def test_motion_checks_images_and_rule(self):
        self.both_still()
        image = self.folder / '02.png'
        image.write_text('01.png')
        with self.assertRaises(ValueError):
            self.motion()
        image.write_text('02.png')
        rules = self.folder / 'rules.json'
        for raw in ('[]', '{"04":"a"}', '{"02":1}', '{"01":" "}', '{"01":"a","03":"b"}',
                    '{"03":"a","03":"b"}'):
            rules.write_text(raw)
            with self.assertRaises(ValueError):
                self.motion()
        rules.write_text('{"01":"接触后会反弹"}')
        self.motion()
        rules.write_text('{}')
        with self.assertRaises(ValueError):
            self.seal('motion', 'region')


if __name__ == '__main__':
    unittest.main()

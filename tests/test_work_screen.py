"""Exercise only synthetic material, outside the repository."""
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import work_screen as screen


class ScreenTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name).resolve()
        self.enterContext(patch('dispatch.ROOT', root))
        self.base = 'build/example'
        self.root = root / self.base
        (self.root / 'author').mkdir(parents=True)
        for name in screen.INPUTS:
            (self.root / name).write_text('{}')
        self.folder = root / 'media'
        self.folder.mkdir()
        self.media = {}
        for name in screen.MEDIA | {'return.mp4', 'detour.mp4'}:
            raw = name.encode()
            (self.folder / name).write_bytes(raw)
            self.media[name] = hashlib.sha256(raw).hexdigest()
        (self.root / 'media.json').write_text(json.dumps(self.media))
        self.actors = screen.assign('alpha', 'beta', 'gamma')

    def prepare(self):
        return screen.run(self.base, 'prepare', actors=self.actors)

    def sign(self, command, side):
        return screen.run(self.base, command, side=side, actor=self.actors[side])

    def first(self, side):
        (self.root / screen.FIRST[side]).write_text('初读 ' + side)
        return self.sign('first', side)

    def seal(self, side, text=None):
        report = dict(player='一句话', evidence=text or side, risk='待实走')
        (self.root / screen.FINAL[side]).write_text(json.dumps(report))
        return self.sign('seal', side)

    def test_stages_and_independence(self):
        batch = self.prepare()['batch']
        with self.assertRaises(ValueError):
            self.prepare()
        (self.root / 'room-first.md').write_bytes(b'\xff')
        self.assertNotIn('初读', str(self.first('region')))
        with self.assertRaises(ValueError):
            self.sign('first', 'region')
        with self.assertRaisesRegex(ValueError, '初读尚未'):
            self.sign('seal', 'region')
        with self.assertRaisesRegex(ValueError, '登记不符'):
            screen.run(self.base, 'first', side='room', actor='beta')
        self.first('room')
        (self.root / 'region.json').write_text('unfinished')
        self.assertNotIn('初读', str(self.seal('room')))
        with self.assertRaises(ValueError):
            self.sign('seal', 'room')
        with self.assertRaisesRegex(ValueError, '意见尚未'):
            screen.run(self.base, 'verify')
        self.seal('region')
        result = screen.run(self.base, 'verify')
        self.assertEqual(result['batch'], batch)
        self.assertEqual(result['first']['room'], '初读 room')
        self.assertEqual(result['reports']['region']['evidence'], 'region')
        self.assertFalse(result['selected'] or result['approved'])

    def test_every_input_locked(self):
        self.prepare()
        self.first('room')
        for name in (*screen.INPUTS, 'screen.json'):
            with self.subTest(name=name):
                path = self.root / name
                raw = path.read_bytes()
                path.write_bytes(raw + b' ')
                with self.assertRaises(ValueError):
                    self.first('region')
                path.write_bytes(raw)

    def test_sealed_bytes_and_receipts_locked(self):
        self.prepare()
        for side in screen.SIDES:
            self.first(side)
        for side in screen.SIDES:
            self.seal(side)
        for name in ('region-first.md', 'room.json', 'room-first.md.seal.json', 'region.json.seal.json'):
            with self.subTest(name=name):
                path = self.root / name
                raw = path.read_bytes()
                path.write_bytes(raw + b' ')
                with self.assertRaises(ValueError):
                    screen.run(self.base, 'verify')
                path.write_bytes(raw)

    def test_reject_reuse_and_aliases(self):
        with self.assertRaises(ValueError):
            screen.assign('one', 'two', 'two')
        path = self.root / 'region-first.md'
        path.write_text('old')
        with self.assertRaises(ValueError):
            self.prepare()
        path.unlink()
        self.prepare()
        path.symlink_to(self.root / 'brief.md')
        with self.assertRaises(ValueError):
            self.sign('first', 'region')

    def test_report_validation(self):
        self.prepare()
        for side in screen.SIDES:
            self.first(side)
        for raw in ('{}', '[]', '{"player":"a","evidence":"b","risk":" "}',
                    '{"player":"a","player":"b","evidence":"c","risk":"d"}'):
            (self.root / 'room.json').write_text(raw)
            with self.assertRaises(ValueError):
                self.sign('seal', 'room')
        self.seal('room', 'same')
        self.seal('region', ' same ')
        with self.assertRaisesRegex(ValueError, '完全相同'):
            screen.run(self.base, 'verify')

    def test_no_early_review(self):
        (self.root / 'response.txt').unlink()
        with self.assertRaises((ValueError, OSError)):
            self.prepare()
        (self.root / 'author/pitch.md').unlink()
        self.prepare()
        self.first('region')
        (self.root / 'response.txt').write_text('Late')
        with self.assertRaises((ValueError, OSError)):
            self.first('room')

    def test_check_media(self):
        for changes in ({'x': 'a' * 64}, {'map.png': 'A' * 64}, {'run.mp4': 'aaa'}):
            (self.root / 'media.json').write_text(json.dumps(self.media | changes))
            with self.assertRaises(ValueError):
                self.prepare()
        self.media.pop('return.mp4')
        self.media.pop('detour.mp4')
        (self.root / 'media.json').write_text(json.dumps(self.media))
        self.prepare()
        result = screen.run(self.base, 'check-media', folder=self.folder)
        self.assertEqual(result['checked'], sorted(self.media))
        (self.folder / 'run.mp4').write_text('changed')
        with self.assertRaisesRegex(ValueError, '摘要不符'):
            screen.run(self.base, 'check-media', folder=self.folder)


if __name__ == '__main__':
    unittest.main()

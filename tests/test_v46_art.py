"""Counterexamples for the P06 art study. Run after the production Godot import."""
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'tools/v46_art'


class StageTests(unittest.TestCase):
    def render(self, change):
        spec = json.loads((ART / 'study.json').read_text())
        change(spec)
        with tempfile.TemporaryDirectory(prefix='v46-art-') as directory:
            d = Path(directory)
            (d / 'sources').symlink_to(ART / 'sources', target_is_directory=True)
            (d / 'study.json').write_text(json.dumps(spec))
            result = subprocess.run(
                ['bash', 'tools/godot.sh', '--headless', '--path', 'production',
                 '--script', str(ART / 'study.gd'), '--', str(d)],
                cwd=ROOT, text=True, capture_output=True, timeout=60)
        log = result.stdout + result.stderr
        self.assertNotIn('ERROR:', log)
        self.assertIn('V46 ART failures=', log)
        return result.returncode, log

    def test_intact_stage(self):
        code, log = self.render(lambda spec: None)
        self.assertEqual(0, code, log)

    def test_detached_parts(self):
        def break_stage(spec):
            by_id = {row['id']: row for row in spec['layers']}
            by_id['courier']['rect'][1] -= 12
            by_id['mill']['rect'][1] -= 20
            spec['ledges'][0][1] = 302
            spec['cable'][0][0] = 310
            by_id['sky']['rect'][0] = 0
        code, log = self.render(break_stage)
        self.assertNotEqual(0, code)
        for error in ('floating object courier', 'foundation gap',
                      'unsupported lip', 'unsupported pole', 'backdrop edge'):
            self.assertIn(error, log, log)


if __name__ == '__main__':
    unittest.main()

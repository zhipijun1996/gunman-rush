"""Exercise the replay CLI with small traces independent of local Godot builds."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


CLI = Path(__file__).resolve().parents[1] / 'tools' / 'work_journey.py'
HEADER = 'tick,x,y,cx,cy\n'


class JourneyTests(unittest.TestCase):
    def run_trace(self, text, *options, invalid=False):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / 'play.csv'
            path.write_text(text, encoding='utf-8')
            proc = subprocess.run([sys.executable, str(CLI), str(path), *options],
                                  capture_output=True, text=True)
        if invalid:
            self.assertEqual(proc.returncode, 2, proc.stderr)
            self.assertNotIn('Traceback', proc.stderr)
            self.assertEqual(proc.stdout, '')
        else:
            self.assertEqual(proc.returncode, 0, proc.stderr)
            return json.loads(proc.stdout)

    def test_reverse_with_moving_camera(self):
        result = self.run_trace(HEADER + '30,100,40,100,40\n31,90,40,90,40\n32,80,40,90,30\n',
                                '--hz', '2', '--view', '100', '50', '--body', '10', '20')
        self.assertEqual(result['recorded_seconds'], 1.5)
        self.assertEqual(result['body_in_view'], [.1, .4])
        self.assertEqual(result['source'], 'unknown')
        self.assertFalse(result['grounded_recorded'])
        run, = result['horizontal']
        self.assertEqual(run['start'], {'s': 0, 'tick': 30})
        self.assertEqual(run['end'], {'s': 1, 'tick': 32})
        self.assertEqual(run['dx_views'], -.2)
        self.assertEqual(run['dx_bodies'], -2)
        self.assertEqual(run['screen_range'], [[.4, .5], [.5, .7]])
        self.assertEqual(result['screen_y_extrema'][1]['tick'], 32)
        self.assertEqual(result['x_reversals'], [])

    def test_script_wait_and_frozen_tail(self):
        result = self.run_trace(
            'tick,x,y,cx,cy,axis,step,exit\n'
            '0,0,0,0,0,0,0,0\n1,2,0,0,0,1,1,0\n2,2,0,1,0,0,2,0\n'
            '3,4,0,2,0,1,3,1\n4,4,0,2,0,0,3,1\n5,4,0,2,0,0,3,1\n',
            '--source', 'script')
        self.assertEqual(result['source'], 'script')
        self.assertEqual(result['post_exit_ticks'], 2)
        self.assertEqual(result['journey']['seconds'], .05)
        self.assertEqual(result['recorded_seconds'], .1)
        wait, = result['stationary']
        self.assertEqual(wait['steps'], [2, 2])
        self.assertEqual(wait['nonzero_input_ticks'], {})
        self.assertEqual(wait['camera_delta'], [1, 0])

    def test_pauses_during_repeated_backtracking(self):
        xs = [0, 1, 1, 4, 4, 1, 2, 1]
        result = self.run_trace(HEADER + ''.join(f'{i},{x},0,0,0\n' for i, x in enumerate(xs)),
                                '--top', '1', '--source', 'manual')
        turn, = result['x_reversals']
        self.assertEqual([turn[key]['tick'] for key in ('start', 'turn', 'leave', 'end')], [2, 3, 4, 5])
        self.assertEqual(turn['overlap_views'], round(3/800, 4))

    def test_airborne_or_vertical_motion_is_not_a_run_or_pause(self):
        result = self.run_trace('tick,x,y,cx,cy,grounded,jump\n'
                                '0,0,0,0,0,1,0\n1,5,1,0,0,0,1\n2,5,3,0,0,1,0\n3,5,6,0,0,1,0\n')
        self.assertEqual(result['horizontal'], [])
        self.assertEqual(result['stationary'], [])
        self.assertEqual(result['journey']['nonzero_input_ticks'], {'jump': 1})

    def test_bad_traces(self):
        for bad in ['', 'tick,x,y,cx\n', 'tick,x,y,cx,cy,x\n', HEADER + '1,0,0,0,0\n',
                    *(HEADER + '1,0,0,0,0\n' + tail for tail in (
                        '1,1,1,1,1', '0,1,1,1,1', '3,1,1,1,1', '2,1,1,1',
                        '2,nan,0,1,1', '2,0,0,1,inf', '2,0,0,1,1,1')),
                    'tick,x,y,cx,cy,exit\n0,0,0,0,0,1\n1,0,0,0,0,0']:
            with self.subTest(bad=bad):
                self.run_trace(bad, invalid=True)

    def test_bad_options(self):
        for flags in (['--hz', '0'], ['--view', 'inf', '1'], ['--body', '-1', '5'], ['--top', '0']):
            with self.subTest(flags=flags):
                self.run_trace(HEADER + '0,0,0,0,0\n1,0,0,0,0\n', *flags, invalid=True)


if __name__ == '__main__':
    unittest.main()

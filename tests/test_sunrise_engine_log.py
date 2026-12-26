"""Godot can exit successfully despite a render or script error."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools.room_play.sunrise.film import check_engine_log


class EngineLogTests(unittest.TestCase):
    header = 'Godot Engine v4.7.2.stable.official\n'

    def test_warning_and_game_status(self):
        check_engine_log('godot.log', self.header +
                         'WARNING: Could not set V-Sync mode.\n'
                         'WARNING: Failed to change V-Sync mode.\n'
                         '{"error":"passage_requirements_unmet"}\n')

    def test_missing_banner(self):
        with self.assertRaisesRegex(ValueError, 'Missing Godot'):
            check_engine_log('godot.log', '')

    def test_first_engine_error(self):
        for message in ('ERROR: Invalid polygon data, triangulation failed.',
                        'SCRIPT ERROR: Invalid call.', 'SHADER ERROR: Unknown identifier.',
                        'FATAL: rendering stopped', 'ERR_INVALID_DATA', 'CRASH',
                        '\x1b[31mERROR:\x1b[0m passage_requirements_unmet'):
            with self.subTest(message=message), self.assertRaisesRegex(ValueError, r'live/godot\.log:2:'):
                check_engine_log('live/godot.log', self.header + message + '\n' + 'OBS 625\n' * 200)


if __name__ == '__main__':
    unittest.main()

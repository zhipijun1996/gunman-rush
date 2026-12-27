"""Godot can exit successfully despite a render or script error."""
from argparse import Namespace
from pathlib import Path
from unittest.mock import patch
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools.room_play.sunrise import film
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



class ScheduleTests(unittest.TestCase):
    def plan(self, *, stills=False, samples='none', custom=False, tick=3, room=None):
        room = room or ('P09' if custom else 'P01')
        args = Namespace(clip=[], stills=stills, samples=samples, maps=f'{room}:{tick}',
                         long_edge=4000, atlas={room} if custom else set())
        rows = [dict(room=room, crossing=False, paused=t >= 2) for t in range(8)]
        with patch.multiple(film, args=args, total=len(rows), rows=rows, route=[room], create=True):
            return film.schedule()

    def test_treasure_maps_keep_the_follow_schedule(self):
        for room in ('P16', 'P17', 'P20'):
            for stills in (False, True):
                with self.subTest(room=room, stills=stills):
                    plan, other, frames = self.plan(room=room, stills=stills, samples='1,6')
                    self.assertFalse(plan['maps'])
                    self.assertEqual(other['3'], dict(name=room.lower()+'.png', room=room,
                                                      atlas=True, custom=False))
                    self.assertEqual(plan['samples'], {'1': room, '6': room})
                    self.assertEqual(plan['clips'], [] if stills else [[0, 8]])
                    self.assertEqual(frames, {1, 6} if stills else {0, 1, 2, 4, 6})

    def test_wide_draw_cannot_leak_into_the_next_frozen_frame(self):
        for options in [{}, dict(stills=True, samples='6')]:
            with self.subTest(**options):
                plan, other, frames = self.plan(**options)
                self.assertNotIn(3, frames)
                self.assertIn(6, frames)
                self.assertFalse(plan['maps'])
                self.assertEqual(other['3']['room'], 'P01')

    def test_atlas_only_and_restorable_draws_stay_local(self):
        for options in [dict(stills=True), dict(custom=True)]:
            with self.subTest(**options):
                plan, other, _ = self.plan(**options)
                self.assertIn('3', plan['maps'])
                self.assertFalse(other)
        plan, other, frames = self.plan(custom=True, tick=4)
        self.assertTrue(other['4']['custom'])
        self.assertIn(4, frames)
        self.assertFalse(plan['maps'])


if __name__ == '__main__':
    unittest.main()

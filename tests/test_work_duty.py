"""Special room obligations survive anonymization, selection and rework."""
import json
import unittest
from unittest.mock import patch

import test_work_spatial as fixture
import dispatch
from work_duty import encounter_duties, room_duties
from work_ideation import prepare
from work_mission import plan
from work_room import World


VISIT = dict(entry='d006', goal='d007', abilities=[], mission=dict(primary='play'))
ARENA = {'封场', '波次', '同波压力', '战时镜头', '解除封锁', '确认胜利', '出口放行', '失败与复访'}


class Duties(unittest.TestCase):
    def test_locked_world(self):
        world = World()
        with patch('work_duty.World', return_value=world):
            for room, source in world.rooms.items():
                with self.subTest(room=room):
                    duties = room_duties(room)
                    self.assertNotIn(room, str(duties))
                    self.assertNotIn(source['name'], str(duties))
                    if not world.document_path(room):
                        self.assertFalse(duties.keys() & {'封场', '波次', '同波压力', '战时镜头'})
            self.assertEqual(room_duties('P06'), {})
            self.assertEqual(set(room_duties('P07')), ARENA)
            self.assertNotIn('波次', room_duties('P21'))
            self.assertIn('选择', room_duties('P22')['首领'])
            self.assertNotIn('出口放行', room_duties('P22'))
            other = dict(room='P07', kind='optional_boss', id='SECRET', completion_flag='PRIVATE')
            world.data['encounters'].append(other)
            mixed = room_duties('P07')
            self.assertIn('第1场·同波压力', mixed)
            self.assertIn('第2场·首领', mixed)
            self.assertNotIn('第2场·封场', mixed)
            self.assertNotIn('第2场·出口放行', mixed)

    def test_independent_signals_and_private_recipe(self):
        encounter = dict(kind='combat_sequence', id='SECRET')
        site = dict(arena=dict(entry_gate='ENTRY', exit_gate='EXIT'), waves=[['A', 'B'], ['C']])
        camera = dict(zones=[dict(encounter='SECRET', profile='fixed_arena')])
        expected = encounter_duties(encounter, site, camera, [2])
        self.assertEqual(set(expected), ARENA)
        self.assertIn('口2', expected['出口放行'])
        self.assertIn('主动确认', expected['确认胜利'])
        new = dict(site, waves=[['X'], ['Y', 'Z', 'W'], ['T']], at=[23456, 77777])
        self.assertEqual(expected, encounter_duties(encounter, new, camera, [2]))
        singletons = dict(site, waves=[['A'], ['B']], arena={})
        changed = encounter_duties(encounter, singletons, dict(zones=[dict(encounter='other',
                                                                           profile='fixed_arena')]), [])
        self.assertIn('波次', changed)
        self.assertFalse(changed.keys() & {'同波压力', '封场', '战时镜头', '解除封锁', '出口放行'})
        single_wave = encounter_duties(encounter, dict(site, waves=[['A', 'B']]), {}, [])
        self.assertNotIn('波次', single_wave)
        self.assertIn('同波压力', single_wave)

    def test_same_obligations_in_all_author_packets(self):
        sp = fixture.SpatialReview()
        self.addCleanup(sp.doCleanups)
        sp.setUp()
        duties = plan(VISIT, room='P07')['duties']
        other = dict(VISIT, mission=dict(primary='connector'))
        self.assertEqual(duties, plan(other, room='P07')['duties'])
        with self.assertRaises(ValueError):
            plan(dict(VISIT, duties={}), room='P07')

        jobs = sp.base.root / 'jobs'
        prepare(jobs, 'P07', VISIT)
        for job in jobs.glob('*.json'):
            message = dispatch.load(job)['message']
            packet = json.loads(message)
            self.assertEqual(packet['硬职责'], duties)
            self.assertNotIn('封场', packet['房间意图'])
            for hidden in ('P07', 'd007', 'west_shutter', 'fixed_arena', 'coach_road_grub',
                           'toll_yard', 'ridge_lookout', '1.34', '粮', '风铃', '1864'):
                self.assertNotIn(hidden, message)

        dispatch.save(sp.contract, VISIT)
        sp.cmd('freeze', 'P07', *sp.paths[:2], '--contract', sp.contract)
        self.assertNotIn('硬职责', sp.cmd('focus', 'director'))
        with patch('work_selection.room_duties', return_value={}):
            with self.assertRaisesRegex(ValueError, '硬职责已变'):
                sp.cmd('status')
        sp.base.observe()
        self.assertEqual(sp.cmd('focus', 'director')['硬职责'], duties)
        sp.cmd('expose')
        for role in ('composition', 'challenge'):
            public = dispatch.load(sp.group / role / 'facts.json')
            self.assertEqual(public['硬职责'], duties)
            self.assertEqual(public['房间意图'], packet['房间意图'])
        sp.cmd('advise', sp.file('first.md'), sp.file('second.md'))
        sp.base.distill(**sp.base.synthesis(2))
        author = (sp.group / 'author.md').read_text()
        self.assertIn(packet['房间意图'], author)
        for value in duties.values():
            self.assertIn(value, author)
        sp.cmd('rework', sp.base.draft)
        sp.base.decide()
        task = dict(sp.base.task(), room='P07')
        info = dispatch.inputs(task)
        self.assertEqual(info['duties'], duties)
        self.assertIn('硬职责', dispatch.packet(task, info))
        blind = dict(task, review=dict(mode='blind', read=[], brief='观察'))
        self.assertNotIn('硬职责', dispatch.packet(blind, info, review=True))


if __name__ == '__main__':
    unittest.main()

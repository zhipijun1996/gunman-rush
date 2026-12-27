"""Typed mission contracts, private staffing decisions and smaller anonymous groups."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

import test_dispatch_selection as fixture
import dispatch
from work_ideation import prepare
from m69 import brief as plains
from work_mission import for_role, plan
from work_roles import route
import work_selection as selection


VISIT = dict(entry='d005', goal='d006', abilities=[])


class MissionTest(unittest.TestCase):
    def setUp(self):
        (dispatch.ROOT / 'build').mkdir(exist_ok=True)
        temp = tempfile.TemporaryDirectory(dir=dispatch.ROOT / 'build')
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def test_defaults_and_free_overrides(self):
        legacy = plan(VISIT)
        self.assertEqual(legacy, plan(dict(VISIT, mission={})))
        self.assertEqual((legacy['count'], legacy['brief']), (4, ''))
        self.assertIn('composition', legacy['deepen'])
        self.assertTrue(for_role(legacy, 'director')['问题'])
        defaults = dict(landmark='duo', connector='solo', play='duo',
                        explore='studio', feature='studio', service='solo')
        reviews = []
        for key, recommended in defaults.items():
            result = plan(dict(VISIT, mission=dict(primary=key)))
            self.assertEqual(result['mode'], recommended)
            self.assertEqual(result['deepen'].count('composition'), 1)
            self.assertIn('重组', for_role(result, 'composition')['问题'])
            self.assertEqual(set(result['review']), {'director', 'art_review', 'gameplay_review'})
            self.assertEqual(len(set(result['review'].values())), 3)
            self.assertNotIn(result['review'], reviews)
            for role in result['deepen']:
                self.assertTrue(for_role(result, role)['问题'])
            reviews.append(result['review'])
            for mode, size in [('solo', 1), ('duo', 2), ('studio', 4)]:
                variant = plan(dict(VISIT, mission=dict(primary=key, mode=mode)))
                self.assertEqual((variant['count'], variant['recommended_mode']), (size, recommended))
                self.assertEqual(variant['brief'], result['brief'])
                self.assertEqual(variant['review'], result['review'])

    def test_anonymous_projection_same_across_modes(self):
        mission = dict(primary='landmark', secondary=['connector', 'play'], before='peak', after='release')
        result = plan(dict(VISIT, mission=mission))
        self.assertIn('进入前节奏高压', result['brief'])
        self.assertIn('离开后节奏回落', result['brief'])
        self.assertIn('challenge', result['deepen'])
        self.assertEqual(len(result['deepen']), len(set(result['deepen'])))
        first = None
        for mode, size in [('solo', 1), ('duo', 2), ('studio', 4)]:
            folder = self.root / mode
            contract = dict(VISIT, mission=dict(mission, mode=mode))
            self.assertEqual(prepare(folder, 'P06', contract)['packets'], size)
            self.assertEqual(len(list(folder.iterdir())), size)
            lenses = set()
            for file in folder.glob('*.json'):
                packet = dispatch.load(file)
                self.assertEqual(packet['fork_turns'], 'none')
                for hidden in ('P06', 'd005', 'solo', 'duo', 'studio', 'landmark', 'connector', 'peak',
                               'release', 'mission', 'count', 'deepen', 'review', 'challenge', 'composition'):
                    self.assertNotIn(hidden, packet['message'])
                data = json.loads(packet['message'])
                local = plan(contract, room='P06')
                self.assertEqual(data['房间意图'], local['brief'])
                self.assertEqual(local['merge_brief'], result['brief'])
                self.assertNotRegex(packet['message'], '进入前节奏|离开后节奏|高压|回落')
                self.assertIn('可质疑', data['说明'])
                lenses.add(data.pop('切入点'))
                if first is None:
                    first = data
                self.assertEqual(data, first)
            self.assertEqual(len(lenses), size)

    def test_plains_preserve_reviewed_intent_and_defer_neighbor_pacing(self):
        from test_work_spatial import SpatialReview
        mission = dict(primary='explore', before='peak', after='release', mode='duo')
        legacy = plan(dict(VISIT, mission=mission))
        self.assertEqual(plan(dict(VISIT, mission=mission), room='F16')['brief'], legacy['brief'])
        for room, entry, goal in [('P11', 'd013', 'd012'), ('P09', 'd011', 'd008')]:
            sp = SpatialReview()
            self.addCleanup(sp.doCleanups)
            sp.setUp()
            contract = dict(entry=entry, goal=goal, abilities=[], mission=mission)
            dispatch.save(sp.contract, contract)
            jobs = sp.base.root / 'jobs'
            self.assertEqual(prepare(jobs, room, contract)['packets'], 2)
            sp.cmd('freeze', room, *sp.paths[:2], '--contract', sp.contract)
            self.assertNotIn('房间意图', sp.cmd('focus', 'director'))
            sp.base.observe()
            projection = sp.cmd('focus', 'director')
            packets = [json.loads(dispatch.load(job)['message']) for job in jobs.glob('*.json')]
            for packet in [*packets, projection]:
                self.assertNotRegex(str(packet), '进入前节奏|离开后节奏|高压|回落|让分支各有发现')
                if room == 'P11':
                    self.assertFalse({'切入点', '可用系统', '房间意图'} & packet.keys())
                else:
                    self.assertEqual(packet['房间意图'], plains.card(room)[1])
            result = plan(contract, room=room)
            self.assertNotIn(legacy['brief'], str(for_role(result, 'director')))
            merged = for_role(result, 'level', region=dict(identity={}, proposal='核对已选稿'))
            self.assertIn(legacy['brief'], merged.values())

    def test_cli_and_role_isolation(self):
        path = self.root / 'contract.json'
        contract = dict(VISIT, mission=dict(primary='play', secondary=['explore']))
        dispatch.save(path, contract)
        cmd = [sys.executable, 'tools/work_mission.py', 'plan', str(path.relative_to(dispatch.ROOT))]
        result = json.loads(subprocess.check_output(cmd, cwd=dispatch.ROOT))
        self.assertEqual(result, plan(contract))
        for role in [*result['review'], *result['deepen'], 'quality']:
            packet = for_role(result, role)
            self.assertEqual(packet['只读入口'], route(role)['read'])
            self.assertEqual(set(packet), {'只读入口', '房间意图', '问题'})
            for other, text in result['review'].items():
                self.assertEqual(packet['问题'] == text, role == other)
        worker = json.loads(subprocess.check_output(cmd + ['--role', 'level'], cwd=dispatch.ROOT))
        self.assertEqual(worker, for_role(result, 'level'))
        for role in ('ideation', 'blind', 'coordinator', 'unknown'):
            with self.assertRaises(ValueError):
                for_role(result, role)

    def test_explicit_experience_keeps_duties_and_reaches_solo_queue(self):
        from test_work_room_queue import RoomQueue
        for room, port, key in [('P20', 'd331', 'seek'), ('P17', 'd010', 'fork')]:
            with self.subTest(room=room):
                queue = RoomQueue()
                self.addCleanup(queue.doCleanups)
                queue.setUp()
                sp = queue.sp
                visit = dict(entry=port, goal=port, abilities=[], mission=dict(primary='explore', mode='solo'))
                default = plan(visit, room=room)
                self.assertEqual(default['brief'], '')
                contract = dict(visit, experience=key)
                dispatch.save(sp.contract, contract)
                jobs = queue.root / 'jobs'
                self.assertEqual(prepare(jobs, room, contract)['packets'], 1)
                author = json.loads(dispatch.load(jobs / '0.json')['message'])
                brief = author['房间意图']
                self.assertIn('观察', brief)
                self.assertIn('简单的挑战', brief)
                self.assertEqual('两条走法不同的路' in brief, key == 'fork')
                self.assertEqual(author['硬职责'], default['duties'])
                self.assertFalse({'切入点', '可用系统'} & author.keys())
                self.assertNotRegex(str(author), 'seek|fork|explore|让分支各有发现|替代意图')
                queue.cmd('init', room, '--kind', 'experience', '--brief', brief, '--count', 1)
                sp.cmd('freeze', room, sp.paths[0], '--contract', sp.contract, '--counter')
                self.assertEqual(queue.cmd('bind', sp.group)['stage'], 'outline')
                self.assertFalse({'硬职责', '房间意图'} & sp.cmd('focus', 'director').keys())
                sp.base.observe()
                revealed = sp.cmd('focus', 'director')
                for field in ('房间意图', '硬职责'):
                    self.assertEqual(revealed[field], author[field])
                sp.cmd('select', '保留玩家观察后的选择，实测折返')
                status = queue.cmd('status')
                self.assertEqual((status['stage'], status['brief']), ('layout', brief))

    def test_return_itinerary_is_opt_in_and_scoped(self):
        for room, key in [('P14', 'from_factory'), ('P13', 'homeward'), ('P15', 'to_caverns')]:
            with self.subTest(room=room):
                self.assertFalse(plan(VISIT, room=room)['brief'])
                contract = dict(VISIT, experience=key)
                projected = plan(contract, room=room)
                self.assertIn('怪物', projected['brief'])
                self.assertNotIn(room, projected['brief'])
                with self.assertRaisesRegex(ValueError, '不匹配'):
                    plan(contract, room='P11')

    def test_reject_unreviewed_experience(self):
        for value in (None, False, 1, {}, ['seek'], '', 'seek\nSECRET', 'SECRET'):
            with self.subTest(value=value), self.assertRaisesRegex(ValueError, 'experience'):
                prepare(self.root, 'P06', dict(VISIT, experience=value))
        self.assertFalse(list(self.root.iterdir()))

    def test_reject_bad_shapes_and_hidden_text_before_writing(self):
        cases = [None, False, [], 'play', dict(mode='studio'), dict(primary='SECRET'), dict(primary={}),
                 dict(primary='play', secondary=['play']), dict(primary='play', secondary=['service'] * 2)]
        for key, value in [('secondary', 'service'), ('secondary', ['SECRET']), ('secondary', [{}]),
                           ('before', 'SECRET'), ('before', ['peak']), ('after', None), ('after', {}),
                           ('mode', 2), ('mode', 'SECRET'), ('count', 4), ('brief', 'SECRET'),
                           ('roles', ['art']), ('template', {}), ('history', 'SECRET')]:
            cases.append({'primary': 'connector', key: value})
        for mission in cases:
            with self.subTest(mission=mission), self.assertRaises(ValueError):
                prepare(self.root, 'P06', dict(VISIT, mission=mission))
        self.assertFalse(list(self.root.iterdir()))


class SmallSelectionTest(unittest.TestCase):
    def setUp(self):
        self.base = fixture.RoomSelection()
        self.addCleanup(self.base.doCleanups)
        self.base.setUp()

    def direct(self, reason):
        group = selection.read_state(self.base.manifest)
        _, rows = selection.verify(self.base.group, group)
        selection.select_single(self.base.group, group, rows, reason)
        dispatch.save(self.base.manifest, dict(group, seal=dispatch.digest(group)))

    def test_single_requires_observation_and_spatial_entry(self):
        base = self.base
        base.run_cmd('freeze_concepts', candidates=base.concepts(1))
        with self.assertRaises(ValueError):
            self.direct('early')
        base.observe()
        with self.assertRaises(ValueError):
            base.run_cmd('select', code='01', reason='skip spatial')
        with self.assertRaises(ValueError):
            self.direct(' ')
        self.direct('确认往返方向，实测入场视野')
        winner, signature = selection.selected(base.manifest)
        self.assertEqual(dispatch.load(winner), base.concept_for('01'))
        self.assertEqual(dispatch.inputs(base.task())['decision'], signature)
        for name in ('details/01.md', 'outline/01.md', 'private/01.json', 'selected.json'):
            base.assert_tamper_blocked(name, '{}', lambda: selection.selected(base.manifest))

    def test_duo_compares_and_single_can_return(self):
        base = self.base
        base.run_cmd('freeze_concepts', candidates=base.concepts(1))
        base.observe()
        base.run_cmd('revise', code='01', reason='入口受遮挡')
        base.assert_unreleased('revise')
        base.group = base.root / 'duo'
        base.run_cmd('freeze_concepts', candidates=base.concepts(2))
        base.observe()
        with self.assertRaises(ValueError):
            self.direct('skip comparison')
        base.distill(**base.synthesis(2))
        base.rework()
        self.assertEqual(base.decide()['archived'], ['01'])
        selection.selected(base.manifest)


if __name__ == '__main__':
    unittest.main()

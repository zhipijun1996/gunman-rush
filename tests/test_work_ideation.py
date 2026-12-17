"""Do not let world names or author prompts bleed into first-pass messages."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import load
from work_ideation import LENSES, anonymous_facts, prepare
from work_lenses import prepare as prepare_lenses
from work_room import room_facts


class BlindConcepts(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.path = Path(temp.name)
        self.contract = dict(entry='d005', goal='d006', abilities=[], stage='早期',
                             history=['recoil', 'patrol', 'optional'])

    def test_only_lens_varies(self):
        prepare(self.path, 'P06', self.contract)
        common = []
        for i, lens in enumerate(LENSES):
            packet = load(self.path / f'{i}.json')
            self.assertEqual(packet['fork_turns'], 'none')
            msg = packet['message']
            for hidden in ['P06', 'P05', 'P07', 'F16', 'P10', 'd005', 'windmill', 'road', '运粮',
                           '风车', '风铃', '粮', '吊', 'lift', 'ledges', 'ground"', '"shots"', 'JSON',
                           '题材描述', 'title', 'runtime', 'source', 'game_design.md', '授权']:
                self.assertNotIn(hidden, msg)
            data = json.loads(msg)
            self.assertEqual(data.pop('切入点'), lens)
            self.assertIn('承重面水平', data['落脚面'])
            self.assertIn('非承重轮廓和运动轨迹可倾斜', data['落脚面'])
            self.assertEqual(data['首访'], {'从口': 1, '到口': 2, '已有额外能力': []})
            self.assertEqual(len(data['此前可能经历']), 3)
            self.assertIn('---', data['交付'])
            self.assertEqual(len(data['只读入口']), 2)
            common.append(data)
        self.assertTrue(all(msg == common[0] for msg in common))

    def test_open_supplements_are_private_and_keep_the_visit(self):
        visit = dict(entry='d012', goal='d013', abilities=[], stage='早期', history=['recoil'])
        original = self.path / 'original'
        prepare(original, 'P11', visit)
        legacy = [load(original / f'{i}.json') for i in range(4)]
        self.assertTrue(all(job == legacy[0] for job in legacy))
        expected = json.loads(legacy[0]['message'])
        self.assertNotIn('可用系统', expected)
        self.assertNotIn('切入点', expected)
        expected.pop('落脚面')
        jobs = self.path / 'jobs'
        self.assertEqual(prepare_lenses(jobs, 'P11', visit), dict(room='P11', packets=4))
        self.assertEqual(sorted(p.name for p in jobs.iterdir()), [f'{i}.json' for i in range(4)])
        common, knowledge, questions = [], set(), set()
        for i in range(4):
            job = load(jobs / f'{i}.json')
            self.assertEqual(set(job), {'fork_turns', 'message'})
            self.assertEqual(job['fork_turns'], 'none')
            for hidden in ('P11', 'd012', 'd013', '桥', '移动平台', '等距楼梯', '其他组', '总监'):
                self.assertNotIn(hidden, job['message'])
            data = json.loads(job['message'])
            if i:
                knowledge.add(data.pop('可选知识'))
                questions.add(data.pop('可选问题'))
            common.append(data)
        self.assertEqual(len(knowledge), 3)
        self.assertEqual(len(questions), 3)
        self.assertTrue(all(q.endswith('？') for q in questions))
        self.assertTrue(all(msg == common[0] for msg in common))
        self.assertIn('新机制', common[0]['目标'])
        self.assertIn('实际游玩体验和挑战优先', common[0]['目标'])
        self.assertIn('承重面水平', common[0]['落脚面'])
        self.assertEqual({k: v for k, v in common[0].items() if k not in ('目标', '落脚面')}, expected)

    def test_supplements_cannot_override_visit_or_staffing(self):
        for change in (dict(lens='SECRET'), dict(goal='d014'), dict(mission=dict(primary='play'))):
            with self.subTest(change=change), self.assertRaises(ValueError):
                prepare_lenses(self.path, 'P06', self.contract | change)
        self.assertFalse(list(self.path.iterdir()))
        prepare_lenses(self.path, 'P06', self.contract)
        for i in range(4):
            data = json.loads(load(self.path / f'{i}.json')['message'])
            self.assertNotIn('可用系统', data)
            self.assertNotIn('切入点', data)

    def test_boundary_and_direction_survive(self):
        result = anonymous_facts(room_facts('P06'))
        south, east, north, west = result['接口']
        self.assertEqual(south['入场中心'], [934, 1638])
        self.assertEqual(east['opening_world'], [[2950, 550], [2950, 950]])
        self.assertEqual(west['条件'], ['H'])
        self.assertEqual(result['区间通行'], [{'从': south['分区'], '到': north['分区'],
                                         '需要': ['W'], '反向需要': []}])
        self.assertEqual(result['基础运动']['max_air_shots'], 1)
        self.assertEqual(result['视野'], [800, 450])
        self.assertEqual(result['边界'], [0, 0, 2950, 1700])

    def test_every_locked_room_has_anonymous_ports(self):
        from work_room import World
        world = World()
        with patch('work_room.World', return_value=world):
            for key, room in world.rooms.items():
                with self.subTest(room=key):
                    source = room_facts(key)
                    result = anonymous_facts(source)
                    self.assertEqual(len(result['接口']), len(source['plan']['doors']))
                    message = json.dumps(result, ensure_ascii=False)
                    self.assertNotIn(key, message)
                    self.assertNotIn(room['name'], message)

    def test_interior_reference_is_not_a_verified_spawn(self):
        room = anonymous_facts(room_facts('F_IN01'))
        port, = room['接口']
        self.assertEqual(port['类型'], '室内')
        self.assertEqual(port['entry_reference_world'], [525, 1550])
        self.assertNotIn('入场中心', port)

    def test_local_unlock_conditions_are_not_lost_or_named(self):
        for room in ('K02', 'K17'):
            facts = anonymous_facts(room_facts(room))
            port = next(p for p in facts['接口'] if 'Q' in p['条件'] and '解锁' in p)
            event = next(e for e in facts['状态变化'] if e['结果'] == port['解锁'])
            self.assertEqual(event['条件'], ['Q'])
            self.assertEqual(event['分区'], port['分区'])
            self.assertNotIn('castle_canopy_open', str(facts))

    def test_first_visit_requires_the_right_ability_and_direction(self):
        for door, power in [('d224', 'H'), ('d014', 'W')]:
            with self.assertRaises(ValueError):
                prepare(self.path, 'P06', self.contract | dict(goal=door))
            prepare(self.path, 'P06', self.contract | dict(goal=door, abilities=[power]))
        prepare(self.path, 'P06', self.contract | dict(entry='d014'))
        with self.assertRaises(ValueError):
            prepare(self.path, 'P06', self.contract | dict(entry='d224'))

    def test_reject_covert_free_text(self):
        cases = [dict(brief='SECRET'), dict(directions=['SECRET']), dict(stage='SECRET'),
                 dict(entry='SECRET'), dict(goal='SECRET'), dict(abilities=['SECRET']),
                 dict(history=['SECRET']), dict(abilities='W'), dict(history=['patrol', 'patrol'])]
        for edit in cases:
            with self.subTest(edit=edit), self.assertRaises(ValueError):
                prepare(self.path, 'P06', self.contract | edit)
        self.assertFalse(list(self.path.iterdir()))

    def test_no_source_strings_even_inside_keys_or_flags(self):
        facts = room_facts('P06')
        plan = facts['plan']
        plan.update(name='SECRET', region='SECRET', description='SECRET', default_zone='SECRET')
        plan['abilities']['W'] = 'SECRET'
        facts['scale']['private'] = 'SECRET'
        facts['scale']['movement']['notes'] = 'SECRET'
        door = plan['doors'][0]
        door.update(zone='SECRET', other_room='SECRET', requires=['SECRET_FLAG'],
                    unlock_flag='SECRET_FLAG', first_open_room='P06', first_open_zone='SECRET',
                    one_way_from='P06')
        plan['ability_events'] = [dict(zone='SECRET', event='H', requires=['SECRET_FLAG'])]
        with patch('work_ideation.entry_centers', return_value={}):
            result = anonymous_facts(facts)
            self.assertNotIn('SECRET', str(result))
            item = result['接口'][0]
            self.assertEqual(item['单向'], '出')
            self.assertEqual(item['解锁'], result['能力事件'][0]['条件'][0])
            self.assertEqual(item['初开区'], result['主区'])
            door['opening_world'][0][0] = 'SECRET'
            with self.assertRaises(ValueError):
                anonymous_facts(facts)

"""Do not let world names or author prompts bleed into first-pass messages."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import hashes, load, save
from work_ideation import LENSES, anonymous_facts, prepare
from work_lenses import prepare as prepare_lenses, run as run_lenses
from work_room import room_facts


class BlindConcepts(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.path = Path(temp.name)
        self.contract = dict(entry='d005', goal='d006', abilities=[], stage='早期',
                             history=['recoil', 'patrol', 'optional'])

    def test_reframe_keeps_separate_private_questions_and_preserves_context(self):
        labels = dict(zip("0123", ["", "它为什么在这里？", "哪里会改变？", "玩家想回去做什么？"]))
        prepare_lenses(self.path, 'P06', self.contract, questions=labels)
        for tag, text in labels.items():
            row = json.loads(load(self.path / f'{tag}.json')['message'])
            self.assertEqual(row.get('可选问题', ''), text)
            self.assertNotIn('可选知识', row)
            self.assertEqual(set(row['游戏能力']), {'玩家', '生物', '环境', '探索'})
            self.assertIn('压力与反制', row['目标'])
            for other in set(labels.values()) - {text, ''}:
                self.assertNotIn(other, str(row))
        for invalid in ('看旧稿？', 'P11？', '风铃平原？', '坡腰回升？', '从驿路交战段来？', 'build/x？', '先做谜题', '署名：作者？', '为什么？还能怎样？'):
            dest = self.path / 'invalid'
            with self.assertRaises(ValueError):
                prepare_lenses(dest, 'P06', self.contract, questions=labels | {'3': invalid})
            self.assertFalse(dest.exists() and any(dest.iterdir()))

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

    def test_habitat_is_reviewed_soft_context_only(self):
        facts = room_facts('P06')
        prepare(self.path, 'P06', self.contract)
        data = json.loads(load(self.path / '0.json')['message'])
        habitat = data['区域自然']
        for word in ('温和', '草原', '长风', '草木', '起伏', '人们', '生物', '仅供', '不规定'):
            self.assertIn(word, habitat)
        self.assertEqual(data['空间与动作'], anonymous_facts(facts))
        self.assertNotIn(habitat, str(data.get('硬职责')))
        facts['plan'].update(region='SECRET', description='SECRET')
        with patch('work_ideation.room_facts', return_value=facts):
            for method in (prepare, prepare_lenses):
                dest = self.path / method.__module__
                method(dest, 'P06', self.contract)
                row = load(dest / '0.json')['message']
                self.assertNotIn('区域自然', row)
                self.assertNotIn('SECRET', row)

    def test_two_plus_two_only_changes_two_optional_questions(self):
        visit = dict(entry='d012', goal='d013', abilities=[], stage='早期', history=['recoil'])
        prepare_lenses(self.path / 'default', 'P11', visit)
        prepare_lenses(self.path / 'new', 'P11', visit, two_plus_two=True)
        for i in range(4):
            normal = load(self.path / 'default' / f'{i}.json')
            current = load(self.path / 'new' / f'{i}.json')
            if i < 2:
                self.assertEqual(current, normal)
            self.assertEqual(current['fork_turns'], 'none')
            message = json.loads(current['message'])
            expected = json.loads(normal['message'])
            question = message.pop('可选问题', '')
            expected.pop('可选问题', None)
            self.assertEqual(message, expected)
            self.assertIn('区域自然', message)
            if i >= 2:
                self.assertIn('可放弃', question)
                self.assertIn('空间' if i == 2 else '介入', question)
                self.assertTrue(question.endswith('？'))
        with self.assertRaises(ValueError):
            prepare_lenses(self.path, 'P06', self.contract, two_plus_two=True)
        with self.assertRaises(ValueError):
            prepare_lenses(self.path, 'P11', visit, questions=dict.fromkeys('0123', ''), two_plus_two=True)
        self.assertFalse((self.path / '0.json').exists())

    def test_cli_seals_four_paths_outside_jobs_and_rejects_reuse(self):
        args = SimpleNamespace(folder='build/round/jobs', room='P11', contract='visit.json', two_plus_two=True)
        save(self.path / args.contract, dict(entry='d012', goal='d013', abilities=[]))
        with patch('dispatch.ROOT', self.path):
            run_lenses(args)
            paths = [f'{args.folder}/{i}.json' for i in range(4)]
            manifest = self.path / (args.folder + '.manifest.json')
            sealed = hashes(paths)
            self.assertEqual(load(manifest), sealed)
            self.assertIn('可放弃', load(self.path / paths[3])['message'])
            for name in paths:
                (self.path / name).unlink()
            with self.assertRaises(ValueError):
                run_lenses(args)
            self.assertFalse(any((self.path / args.folder).iterdir()))
            self.assertEqual(load(manifest), sealed)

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
        common, questions = [], set()
        for i in range(4):
            job = load(jobs / f'{i}.json')
            self.assertEqual(set(job), {'fork_turns', 'message'})
            self.assertEqual(job['fork_turns'], 'none')
            for hidden in ('P11', 'd012', 'd013', '桥', '移动平台', '等距楼梯', '其他组', '总监'):
                self.assertNotIn(hidden, job['message'])
            data = json.loads(job['message'])
            self.assertNotIn('可选知识', data)
            if i:
                questions.add(data.pop('可选问题'))
            common.append(data)
        self.assertNotIn('可选问题', common[0])
        self.assertEqual(set(common[0]['游戏能力']), {'玩家', '生物', '环境', '探索'})
        for word in ('局面', '空间', '系统'):
            self.assertTrue(any(word in q for q in questions))
        self.assertEqual(len(questions), 3)
        self.assertTrue(all(q.endswith('？') for q in questions))
        self.assertTrue(all(msg == common[0] for msg in common))
        self.assertIn('新机制', common[0]['目标'])
        self.assertIn('实际游玩体验和挑战优先', common[0]['目标'])
        self.assertIn('承重面水平', common[0]['落脚面'])
        sidecar = subprocess.check_output(
            [sys.executable, str(Path(__file__).resolve().parents[1] / 'tools/work_lenses.py'), '--motion-only'],
            cwd=self.path, text=True)
        self.assertEqual(json.loads(sidecar), {'可变跳': common[0].pop('可变跳')})
        self.assertEqual({k: v for k, v in common[0].items() if k not in ('目标', '落脚面', '游戏能力')}, expected)
        self.assertNotIn('可变跳', expected['空间与动作'])

    def test_open_draft_sources_focus_on_play_and_exclude_prior_work(self):
        visit = dict(entry='d013', goal='d012', abilities=[], stage='早期')
        prepare_lenses(self.path, 'P11', visit)
        base = Path(__file__).resolve().parents[1]
        for i in range(4):
            job = load(self.path / f'{i}.json')
            brief = json.loads(job['message'])
            self.assertEqual(brief['首访'], dict(从口=2, 到口=1, 已有额外能力=[]))
            self.assertEqual(len(brief['只读入口']), 2)
            self.assertEqual(brief['此前可能经历'], [])
            material = job['message'] + ''.join((base / file).read_text() for file in brief['只读入口'])
            for phrase in ('失误后', '失手', '重试', '重来', 'P11', '风铃平原', '反复受罚'):
                self.assertNotIn(phrase, material)
            for phrase in ('普通玩家', '最省力的合法走法', '反制又怎样改变', '亮点以外', '视野', '受伤', '射击', '危险', '可拾取'):
                self.assertIn(phrase, material)

    def test_jump_note_matches_production_hold_and_gravity(self):
        from work_lenses import motion_facts
        config = load(Path(__file__).resolve().parents[1] / 'production/config/player_tuning.json')
        note = motion_facts()['可变跳']
        self.assertTrue(config['variable_jump_enabled'])
        self.assertEqual(config['jump_release_speed'], 0)
        for field in ('jump_hold_duration', 'jump_min_hold_duration'):
            self.assertIn(f"{config[field]:.2f} 秒", note)
        # No collisions or shots. JumpAbility.update_hold blends the last partial
        # tick before PlayerMotor.step adds gravity and integrates the position.
        hz = config['physics_hz']
        speed = initial = config['jump_speeds'][0]
        rise = 0
        for tick in range(hz):
            fraction = max(0, min(1, config['jump_hold_duration'] * hz - tick))
            speed += (initial - speed) * fraction + config['gravity'] / hz
            if speed >= 0:
                break
            rise -= speed / hz
        self.assertAlmostEqual(rise, 150.375, delta=0.1)
        for fact in (f'{hz} Hz', f'{tick} 个物理步', f'约 {rise:.0f} 个世界单位', '实测示例', '可达极限需另验'):
            self.assertIn(fact, note)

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

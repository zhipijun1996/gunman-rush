"""End-to-end standard prepare, including a visit to each locked room."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

import test_work_spatial as fixture
import dispatch
from m69 import brief
from work_ideation import ideation
from work_mission import for_role
from work_room import World


# These exercise contracts, not a claim about route order or story state.
VISITS = [
    ('start', 'd001'), ('d001', 'd002'), ('d002', 'd003'), ('d003', 'd004'),
    ('d004', 'd005'), ('d005', 'd006'), ('d006', 'd007'), ('d007', 'd016'),
    ('d011', 'd008'), ('d012', 'd014'), ('d013', 'd012'), ('d016', 'd246'),
    ('d017', 'd018'), ('d018', 'd221'), ('d019', 'd225'), ('d009', 'd009'),
    ('d010', 'd010'), ('d401', 'd011'), ('d330', 'd331'), ('d331', 'd331'),
    ('d400', 'd401'), ('d595', 'd595'),
]


class Plains(unittest.TestCase):
    def test_p04_solo_keeps_spikes_and_discovery_out_of_first_reading(self):
        sp = fixture.SpatialReview()
        self.addCleanup(sp.doCleanups)
        sp.setUp()
        visit = dict(entry='d003', goal='d004', abilities=[], stage='早期',
                     history=['recoil'], mission=dict(primary='play', mode='solo'))
        dispatch.save(sp.contract, visit)
        _, packet, lenses = ideation('P04', visit)
        self.assertEqual(len(lenses), 1)
        self.assertEqual(packet['首访'], {'从口': 1, '到口': 2, '已有额外能力': []})
        self.assertIn('地刺', packet['房间意图'])
        self.assertIn('基础教学', packet['房间意图'])
        self.assertEqual(set(packet['硬职责'].values()), {
            '基础动作能取收藏，取物与发现隐口互不依赖。',
            '横向穿越以地刺限制落脚点，下方有隐藏入口。',
        })
        sp.cmd('freeze', 'P04', sp.paths[0], '--contract', sp.contract, '--counter')
        first = sp.cmd('focus', 'director')
        self.assertFalse({'条件说明', '硬职责', '房间意图'} & first.keys())
        sp.base.observe()
        revealed = sp.cmd('focus', 'director')
        for key in ('房间意图', '硬职责', '条件说明', '首访'):
            self.assertEqual(revealed[key], packet[key])

    def test_cli_and_room_isolation(self):
        world = World()
        root = dispatch.ROOT
        (root / 'build').mkdir(exist_ok=True)
        directory = tempfile.TemporaryDirectory(dir=root / 'build')
        self.addCleanup(directory.cleanup)
        base = Path(directory.name).relative_to(root)
        rows = {r['id']: r for r in dispatch.load(brief.CARDS)}
        for i, (entry, goal) in enumerate(VISITS, 1):
            room = f'P{i:02d}'
            with self.subTest(room=room):
                abilities = ['W', 'H'] if i == 22 else ['W'] if i in (13, 14, 15) else []
                visit = dict(entry=entry, goal=goal, abilities=abilities)
                dispatch.save(root / base / 'visit.json', visit)
                cmd = [sys.executable, 'tools/work_selection.py', str(base / room), 'prepare',
                       room, str(base / 'visit.json')]
                self.assertEqual(json.loads(subprocess.check_output(cmd, cwd=root))['packets'], 4)
                cards = rows[room]
                messages = []
                for n in range(4):
                    job = dispatch.load(root / base / room / f'{n}.json')
                    self.assertEqual(job['fork_turns'], 'none')
                    text = job['message']
                    # Only this reviewed landmark fact may use 钟心, never the named room.
                    redacted = text.replace('世界的钟心就在这座塔中。', '', 1) if room == 'P12' else text
                    self.assertNotRegex(redacted, r'\b[A-Z]\d\d\b|d\d{3}|风铃|风车|粮|平原|晨潮|鸣铃|风暴|牧风|调律|旧路|钟心')
                    self.assertNotIn('世界钟心', text)
                    for key, row in rows.items():
                        for hidden in (world.rooms[key]['name'], row['audit'], row['freedom']):
                            self.assertNotIn(hidden, text)
                    msg = json.loads(text)
                    messages.append(msg)
                    for clause in cards['hard']:
                        self.assertIn(clause, msg['硬职责'].values())
                    if room == 'P09':
                        self.assertEqual(set(msg['硬职责']), {'东行', '回镇'})
                        self.assertIn('齿轮工城', msg['硬职责']['东行'])
                        self.assertIn('主动开闩', msg['硬职责']['回镇'])
                        self.assertEqual(msg['房间意图'], brief.card(room)[1])
                        self.assertNotIn('升板', text)
                        self.assertNotIn('草捆', text)
                    elif cards['soft']:
                        self.assertEqual(msg['房间意图'], cards['soft'])
                    else:
                        self.assertNotIn('房间意图', msg)
                if cards['kind'] == '开放':
                    self.assertFalse({'切入点', '可用系统'} & msg.keys())
                    self.assertTrue(all(m == msg for m in messages))
                actual = msg['空间与动作']
                source = world.rooms[room]['authoring']['construction']
                self.assertEqual(actual['轮廓'], source['outline_world'])
                self.assertEqual(actual['边界'], source['bounds_world'])
                self.assertEqual([p['opening_world'] for p in actual['接口']],
                                 [p['opening_world'] for p in source['doors']])
                if i == 1:
                    self.assertEqual(msg['首访']['从口'], '房内出生')
                if i in (8, 9):
                    port, = [p for p in actual['接口'] if '初开侧' in p]
                    self.assertEqual(port['初开侧'], '本侧' if i == 9 else '对侧')
                    self.assertEqual(port['解锁后'], '双向')
                if i in (21, 22):
                    self.assertTrue(all('入场中心' not in p for p in actual['接口']))
                    self.assertIn('战时镜头', msg['硬职责'])
                    self.assertEqual(actual['战场预留尺寸'], [1000, 500] if i == 21 else [2250, 1275])
                if i == 21:
                    self.assertEqual(actual['战场左上'], [500, 75])
                    self.assertEqual(actual['战时视野'], [1066.666667, 600])
                    self.assertIn('主动确认', str(msg['硬职责']))
                if i == 22:
                    self.assertIn('唯一', msg['硬职责']['解除封锁'])
                    self.assertNotIn('去路', str(msg['硬职责']))

    def test_anonymous_conditions_follow_the_ports_and_local_events(self):
        sp = fixture.SpatialReview()
        self.addCleanup(sp.doCleanups)
        sp.setUp()
        visit = dict(entry='d007', goal='d016', abilities=[])
        dispatch.save(sp.contract, visit)
        _, packet, _ = ideation('P08', visit)
        hard = packet['空间与动作']
        west, east, north, south = hard['接口']
        meanings = packet['条件说明']
        self.assertIn('对侧进度', meanings[west['条件'][0]])
        self.assertIn('主动开通', meanings[east['解锁']])
        talk, = north['条件']
        proof, = set(south['条件']) - {talk}
        self.assertIn('主动交谈', meanings[talk])
        self.assertIn('调查凭据', meanings[proof])
        reading, = [e['结果'] for e in hard['状态变化'] if e['结果'] != talk]
        self.assertIn('主动阅读', meanings[reading])
        self.assertIn('不解锁', meanings[reading])
        self.assertEqual(set(meanings), {talk, proof, reading, west['条件'][0], east['解锁']})
        self.assertNotRegex(str(meanings), 'town_arrival|heart_inspected|read_sign|P0|米拉|铃铺|路牌')
        sp.cmd('freeze', 'P08', *sp.paths, '--contract', sp.contract)
        first = sp.cmd('focus', 'director')
        self.assertFalse({'条件说明', '硬职责', '房间意图'} & first.keys())
        self.assertNotIn('到口', first['首访'])
        self.assertEqual(first['空间与动作'], hard)
        sp.base.observe()
        self.assertEqual(sp.cmd('focus', 'director')['条件说明'], meanings)
        sp.cmd('expose')
        self.assertEqual(dispatch.load(sp.group / 'challenge/facts.json')['条件说明'], meanings)

    def test_anonymous_duties_survive_optional_direction(self):
        for i, required in {
            8: ('常回', '生活小镇', '温馨', '人情味', '归属感', '下层', '下院', '交谈并带回调查凭据',
                '东口', '对侧主动开启', '双向通行', '从场景中'),
            10: ('早期没有钩索', '低层', '完整可玩', '拿到钩索后', '上层', '新玩法'),
            12: ('世界的钟心', '右端的塔脚', '入塔前', '宏伟', '回访', '攀登挑战', '壁攀', '二段跳'),
        }.items():
            entry, goal = VISITS[i - 1]
            for mission in ({}, {'primary': 'connector'}):
                with self.subTest(room=i, mission=mission):
                    plan, packet, _ = ideation(f'P{i:02d}', dict(entry=entry, goal=goal, abilities=[], mission=mission))
                    duties = packet['硬职责']
                    for token in required:
                        self.assertIn(token, ''.join(duties.values()))
                    for role in ('level', 'gameplay_review', 'director'):
                        self.assertEqual(for_role(plan, role)['硬职责'], duties)

    def test_open_visit_remains_undirected(self):
        entry, goal = VISITS[10]
        plan, packet, lenses = ideation('P11', dict(entry=entry, goal=goal, abilities=[]))
        self.assertTrue(plan['open'])
        self.assertFalse({'硬职责', '房间意图', '可用系统', '切入点'} & packet.keys())
        self.assertEqual(lenses, (None,) * 4)

    def test_unreviewed_text_and_private_fields(self):
        rows = dispatch.load(brief.CARDS)
        row = next(r for r in rows if r['id'] == 'P05')
        row.update(audit='SECRET', freedom='SECRET', description='SECRET', name='SECRET')
        with patch.object(Path, 'read_text', side_effect=lambda **kwargs: json.dumps(rows)):
            self.assertEqual(brief.card('P05'), ({}, '', True))
            for key, value in [('soft', 'SECRET'), ('hard', ['SECRET'])]:
                prior, row[key] = row[key], value
                with self.assertRaisesRegex(ValueError, '首轮文字'):
                    brief.card('P05')
                brief.card('P01')
                row[key] = prior

    def test_scoped_start_and_other_region(self):
        for key, goal, abilities in [('P01', 'd001', ['H']), ('P01', 'd223', []), ('P02', 'd002', [])]:
            with self.assertRaises(ValueError):
                ideation(key, dict(entry='start', goal=goal, abilities=abilities))
        with patch.object(brief, 'card', side_effect=AssertionError):
            _, msg, _ = ideation(
                'F16', dict(entry='d224', goal='d224', abilities=['H']))
            self.assertNotIn('轮廓', msg['空间与动作'])
            self.assertIn('可用系统', msg)

    def test_crossroads_duties_reach_rework_and_shape_is_bound(self):
        self._round_trip(brief.card('P09')[0])

    def test_soft_only_reaches_rework_and_shape_is_bound(self):
        # Retain the soft-only fixture from before the border commission.
        old = next(row for row in dispatch.load(brief.CARDS) if row['id'] == 'P09')
        self.assertEqual(old['hard'], [])
        with patch.object(brief, 'card', return_value=({}, old['soft'], False)):
            self._round_trip({})

    def _round_trip(self, duties):
        sp = fixture.SpatialReview()
        self.addCleanup(sp.doCleanups)
        sp.setUp()
        dispatch.save(sp.contract, dict(entry='d011', goal='d008', abilities=[]))
        sp.cmd('freeze', 'P09', *sp.paths, '--contract', sp.contract)
        with patch.object(brief, 'space', return_value={'轮廓': []}):
            with self.assertRaisesRegex(ValueError, '匿名空间'):
                sp.cmd('status')
        with patch.dict(brief.REVIEWED, P09='updated'):
            with self.assertRaisesRegex(ValueError, '意图'):
                sp.cmd('status')
        sp.base.observe()
        sp.cmd('expose')
        for role in ('composition', 'challenge'):
            facts = dispatch.load(sp.group / role / 'facts.json')
            self.assertTrue(facts['轮廓'])
            self.assertEqual(facts['房间意图'], brief.card('P09')[1])
            if duties:
                self.assertEqual(facts['硬职责'], duties)
            else:
                self.assertNotIn('硬职责', facts)
        sp.cmd('advise', sp.file('a'), sp.file('b'))
        sp.base.distill()
        self.assertIn(brief.card('P09')[1], (sp.group / 'author.md').read_text())

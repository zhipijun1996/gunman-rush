"""M9.1 review regressions, independent of Godot and the old planning ledger."""
import copy
import hashlib
import json
import zipfile
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools.m9.journey import HERE, ROOT, TRIAL, atlas, read, room_packet, status, validate
from tools.m9.reach import early, reachable
from tools.m69.source import locked_data
from tools.room_play.catalog import documents


class JourneyReview(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = atlas()
        cls.w = cls.data['world']
        cls.p = cls.data['plan']

    def test_opening_approval_matches_reviewed_revision(self):
        evidence = read(HERE / 'opening.json')
        self.assertEqual(status(self.data)['opening'], '04')
        for field, invalid in [('case', '02'), ('quote', '继续'), ('sha256', '0' * 64)]:
            with self.subTest(field=field), patch('tools.m9.journey.read',
                                                return_value={**evidence, field: invalid}):
                self.assertRaises(ValueError, status, self.data)

    def test_m12_greybox_approval_includes_p02_west_patch(self):
        current = status(self.data)
        self.assertIn('M12.8 已通过', current['state'])
        self.assertIn('《晨潮》美术待用户审核', current['state'])
        self.assertIn('西下 d009 仅减弱画面提示', room_packet(self.data, 'P02')['detail'])
        self.assertEqual(room_packet(self.data, 'P03')['status'], '灰盒通过')
        for key in ('M12_REVIEWED', 'M12_WEST'):
            with patch('tools.m9.journey.' + key, '0' * 64):
                self.assertRaises(ValueError, room_packet, self.data, 'P02')

    def test_p10_preserved_during_return_trial(self):
        current = status(self.data)
        self.assertEqual(current['current'], '风铃平原全区美术')
        self.assertFalse(current['construction'])
        self.assertEqual(current['stage'], 'art_review')
        self.assertEqual(current['scope'], 'P01–P22 统一试玩')
        self.assertIn('无钩索', room_packet(self.data, 'P10')['detail'])
        self.assertTrue(current['handoff'].endswith('/plains_dawn/scope.md'))
        with zipfile.ZipFile(ROOT / 'docs/project/worklines/plains_p10/design-kit.zip') as kit:
            manifest = json.loads(kit.read('build/field10/page/final4b/manifest.json'))
            self.assertEqual(manifest['layout.svg']['windows'], manifest['return.svg']['windows'])
            for name, digest in manifest.pop('files').items():
                raw = kit.read('build/field10/page/final4b/site/' + name)
                self.assertEqual(hashlib.sha256(raw).hexdigest(), digest)
            for source, view in manifest.items():
                raw = kit.read('build/field10/v4/' + source)
                self.assertEqual(hashlib.sha256(raw).hexdigest(), view['svg_sha256'])
            self.assertEqual(kit.read('build/field10/v2/probe.json'), kit.read('build/field10/v4/probe.json'))

    def test_p10_preserves_trial_runs_and_unfinished_top(self):
        folder = ROOT / 'docs/project/worklines/plains_p10'
        self.assertEqual(read(folder / 'r1-approved.json')['decision'], 'approve_grey')
        proof = read(folder / 'grey-r1.json')
        self.assertEqual(proof['pending_interfaces'], {'d595': 'P22'})
        self.assertEqual(proof['stage'], 'await_user')
        self.assertEqual(proof['art'], 'blocked')
        self.assertEqual(proof['production'], 'pass')
        self.assertEqual(set(proof['checks'].values()), {'pass'})
        with zipfile.ZipFile(folder / 'grey-r1.zip') as kit:
            self.assertEqual(kit.read('build/ten/r1/id').decode(), proof['fingerprint'])
            for name, (start, end, take) in {
                'first': ('P11', 'P06', True), 'quick': ('P10', 'P06', False),
                'back': ('P06', 'P11', False), 'ascent': ('P10', 'P10', False),
            }.items():
                raw = kit.read(f'build/ten/r1/{name}.capture.json')
                self.assertEqual(hashlib.sha256(raw).hexdigest(), proof['movies'][name]['log'])
                rows = json.loads(raw)
                self.assertEqual((rows[0]['room'], rows[-1]['room']), (start, end))
                self.assertEqual(any(row.get('claimed') for row in rows), take)
                self.assertTrue(all(row['hp'] == 5 and row['t'] == i for i, row in enumerate(rows)))
                self.assertEqual(any(row.get('H') for row in rows), name == 'ascent')
                if name == 'ascent':
                    self.assertEqual(rows[-1]['exit'], 'd595')
                    hooks = dict.fromkeys(row['hook'] for row in rows if row.get('hook'))
                    self.assertEqual(list(hooks), [f'ring_{i}' for i in range(1, 6)])
                else:
                    self.assertFalse(any(row.get('hook') for row in rows))
                path = f'tools/room_play/p10/{name}.keys'
                self.assertEqual(hashlib.sha256((ROOT / path).read_bytes()).hexdigest(), proof['replay'][path])

    def test_dawn_presentation_does_not_sign_off_the_art(self):
        current = status(self.data)
        self.assertIn('新做 10 间、精修 5 间、保留 7 间，待用户审核', current['state'])
        self.assertEqual({key for key, row in TRIAL.items() if '待审' in row},
                         {f'P{i:02}' for i in (1, 2, 3, 4, 5, 9, 10, 11, 13, 14, 15, 18, 19, 21, 22)})
        for key, trial in TRIAL.items():
            if '待审' in trial:
                self.assertNotIn('美术已通过', room_packet(self.data, key)['status'])

    def test_p11_v2_approved_grey_defers_art(self):
        current = status(self.data)
        self.assertEqual(room_packet(self.data, 'P11')['status'], '灰盒通过')
        self.assertEqual(room_packet(self.data, 'P08')['status'], '灰盒与美术已通过')
        folder = ROOT / 'docs/project/worklines/plains_p11'
        approval = read(folder / 'v2-approved.json')
        build = read(folder / 'grey-v2.json')
        self.assertEqual(approval['fingerprint'], build['fingerprint'])
        self.assertEqual(approval['decision'], 'approve_grey')
        self.assertEqual(build['user'], approval['decision'])
        self.assertEqual(build['stage'], 'complete')
        self.assertEqual(build['art'], 'blocked')
        self.assertEqual(build['pending_interfaces'], {'d012': 'P10'})
        self.assertIn('先完成剩余灰盒再统一做美术', current['state'])
        packet = room_packet(self.data, 'P04')
        self.assertEqual(packet['status'], '灰盒通过')
        self.assertEqual(room_packet(self.data, 'P12')['status'], '灰盒与美术已通过')
        self.assertIn('P12 灰盒与《晨潮》美术已通过用户审核，P08 小镇美术已通过，P16、P20、P17 灰盒与正式美术已通过', current['state'])
        self.assertIn('d246 通 Z01 前厅接收点', TRIAL['P12'])
        for fact in ('教学后', '横向', '地刺限制落脚点', '下方有隐藏入口', '互不依赖'):
            self.assertIn(fact, packet['detail'])

    def test_previous_review_and_approved_atlas_are_preserved(self):
        self.assertEqual(status(self.data)['region_approved'], 'M9.1')
        self.assertEqual(room_packet(self.data, 'P02')['status'], '灰盒通过')
        self.assertEqual(status(self.data)['version'], 'M17')
        self.assertEqual(status(self.data)['next_review'], '《晨潮》全区画面与实机镜头')
        self.assertIn('右下 d330', room_packet(self.data, 'P02')['detail'])
        self.assertIn('右跳避让', room_packet(self.data, 'P03')['detail'])
        self.assertIn('防高处绕入', room_packet(self.data, 'P03')['detail'])
        self.assertIn('横向落点', room_packet(self.data, 'P02')['detail'])
        self.assertIn('门下', room_packet(self.data, 'P03')['detail'])
        self.assertIn('重新遮蔽', room_packet(self.data, 'P02')['detail'])
        self.assertIn('d223', room_packet(self.data, 'P01')['detail'])
        revised = copy.deepcopy(self.data)
        revised['plan']['lead'] += '实验改动'
        self.assertRaises(ValueError, status, revised)
        self.assertEqual(len(validate(self.w, self.p)), 22)
        for rid, case in [('P01','04'), ('P05','01'), ('P19','02')]:
            receipt = room_packet(self.data, rid)
            self.assertEqual(receipt['status'], '灰盒通过')
            self.assertIn('方案 ' + case, receipt['detail'])
            self.assertNotIn('routes', receipt)
            self.assertNotIn('outline', receipt)
        self.assertEqual(room_packet(self.data, 'P11')['status'], '灰盒通过')
        self.assertRaises(ValueError, room_packet, self.data, 'F01')

    def test_trial_handoff_keeps_planned_and_connected_rooms_distinct(self):
        self.assertTrue((ROOT / status(self.data)['handoff']).is_file())
        rooms = documents()
        self.assertEqual(set(TRIAL), set(rooms))
        for key, document in rooms.items():
            packet = room_packet(self.data, key)
            self.assertEqual(packet['trial'], TRIAL[key])
            for door, (target, _) in document.get('links', {}).items():
                self.assertIn(f'{door} 通 {target}', packet['trial'])
            if key in ('P06', 'P07'):
                self.assertIn('F6', packet['trial'])
                self.assertIn('d006', packet['trial'])
                self.assertEqual(packet['status'], '保留复核')
        self.assertIn('d016 通 P08', TRIAL['P12'])
        self.assertIn('d007 通 P08', TRIAL['P07'])
        self.assertIn('d016 通 P12', TRIAL['P08'])
        self.assertIn('d007 通 P07', TRIAL['P08'])
        self.assertIn('d400 通 P21', TRIAL['P08'])
        self.assertIn('d008 从 P09 开栓后双向', TRIAL['P08'])
        self.assertIn('d005 通 P06', TRIAL['P05'])
        self.assertIn('d005 通 P05', TRIAL['P06'])
        self.assertIn('d013 通 P12', room_packet(self.data, 'P11')['trial'])
        self.assertIn('d013 通 P11', TRIAL['P12'])
        self.assertIn('d012 通 P10', TRIAL['P11'])
        self.assertIn('d014 通 P10', TRIAL['P06'])
        self.assertIn('d595 通 P22', TRIAL['P10'])
        self.assertEqual(room_packet(self.data, 'P10')['status'], '灰盒通过')
        for room in ('P21', 'P18', 'P09'):
            self.assertEqual(room_packet(self.data, room)['status'], '灰盒通过')
        self.assertIn('d011 领招后通 P09', TRIAL['P18'])
        for room in ('P14', 'P13', 'P15'):
            self.assertEqual(room_packet(self.data, room)['status'], '灰盒通过')
        for left, edge, right in [('P03', 'd017', 'P13'), ('P13', 'd018', 'P14'), ('P13', 'd019', 'P15')]:
            self.assertIn(f'{edge} 通 {right}', TRIAL[left])
            self.assertIn(f'{edge} 通 {left}', TRIAL[right])
        self.assertIn('d595 通 P10', TRIAL['P22'])
        self.assertEqual(room_packet(self.data, 'P22')['status'], '原生挑战接入')
        self.assertEqual(set(TRIAL), {f'P{i:02}' for i in range(1, 23)})
        self.assertIn('蚱蜢巢穴', room_packet(self.data, 'P11')['detail'])
        self.assertIn('d003 通 P04', TRIAL['P03'])
        self.assertIn('d004 通 P04', TRIAL['P05'])
        self.assertIn('d003 通 P03', TRIAL['P04'])
        self.assertIn('d004 通 P05', TRIAL['P04'])

        self.assertIn('d009 通 P16', TRIAL['P02'])
        self.assertIn('d009 通 P02', TRIAL['P16'])
        self.assertEqual(room_packet(self.data, 'P16')['status'], '灰盒与美术已通过')

        self.assertIn('d331 通 P20', TRIAL['P19'])
        self.assertIn('d331 通 P19', TRIAL['P20'])
        self.assertEqual(room_packet(self.data, 'P20')['status'], '灰盒与美术已通过')

        self.assertIn('d010 通 P17', TRIAL['P04'])
        self.assertIn('d010 通 P04', TRIAL['P17'])
        self.assertEqual(room_packet(self.data, 'P17')['status'], '灰盒与美术已通过')

    def test_no_skips_or_double_booking(self):
        p = copy.deepcopy(self.p)
        p['stages'][-1]['rooms'].append(p['stages'][0]['rooms'][0])
        self.assertRaises(ValueError, validate, self.w, p)
        p = copy.deepcopy(self.p)
        p['routes'][0]['path'][:2] = ['P01', 'P22']
        self.assertRaises(ValueError, validate, self.w, p)

    def test_every_seam_walked_both_ways_in_plan(self):
        p = copy.deepcopy(self.p)
        p['routes'] = [r for r in p['routes'] if 'P20' not in r['path']]
        self.assertRaises(ValueError, validate, self.w, p)
        # Return along a different route would still count. Delete just one direction.
        p = copy.deepcopy(self.p)
        for r in p['routes']:
            if 'P20' in r['path']:
                r['path'] = r['path'][:r['path'].index('P20')+1]
        self.assertRaises(ValueError, validate, self.w, p)

    def test_early_branch_and_late_shortcut(self):
        first = {r for r,z in early(0)}
        self.assertEqual(first, {'P01','P02','P03','P04','P05','P06','P07',
                                 'P16','P17','P19','P20','F01'})
        self.assertNotIn(('P06','P06_windmill'), early(1))
        self.assertIn(('P06','P06_windmill'), early(2))
        self.assertNotIn(('P03','P03_east'), early(2))
        self.assertNotIn(('P10','P10_crown'), early(2))
        for n, target in enumerate(['P08', 'P12', 'P21', 'P18', 'P09']):
            self.assertNotIn(target, {r for r,z in early(n)})
            self.assertIn(target, {r for r,z in early(n+1)})
        self.assertNotIn('G08', {r for r,z in early(4)})
        self.assertIn('G08', {r for r,z in early(5)})

    def test_one_way_and_nonstandard_arrival(self):
        absent = set('WHDQ') | {'intro_active_skill', 'town_arrival'}
        self.assertNotIn('P09', {r for r,z in reachable(absent, 'P08')})
        self.assertIn('P09', {r for r,z in reachable(absent, 'P08', {'town_east_wicket_open'})})
        self.assertIn('P03', {r for r,z in reachable(absent, 'M01')})
        self.assertNotIn('P13', {r for r,z in reachable(absent, 'P03')})

    def test_skill_order_and_local_ability_requirement(self):
        source = locked_data()[1]
        events = {e['id']:set(e['requires']) for e in source['events']}
        self.assertIn('W', events['H'])
        self.assertTrue({'W','H'} <= events['D'])
        self.assertNotIn('P22', {r for r,z in reachable({'H'})})
        self.assertIn('P22', {r for r,z in reachable(set())})
        self.assertEqual(next(x['requires'] for x in source['rewards']
                              if x['id']=='wr_P12_revisit_D'), ['W','D'])

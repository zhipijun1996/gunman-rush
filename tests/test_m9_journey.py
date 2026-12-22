"""M9.1 review regressions, independent of Godot and the old planning ledger."""
import copy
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
        self.assertEqual(current['current'], 'P03')
        self.assertIn('M12.8 已通过', current['state'])
        self.assertIn('《晨潮》美术待用户审核', current['state'])
        self.assertIn('未授权 P04、P11', current['state'])
        self.assertIn('西下 d009 仅减弱画面提示', room_packet(self.data, 'P02')['detail'])
        self.assertEqual(room_packet(self.data, 'P03')['status'], '灰盒通过')
        for key in ('M12_REVIEWED', 'M12_WEST'):
            with patch('tools.m9.journey.' + key, '0' * 64):
                self.assertRaises(ValueError, room_packet, self.data, 'P02')

    def test_review_is_not_a_build_permission(self):
        self.assertFalse(status(self.data)['construction'])
        self.assertEqual(status(self.data)['region_approved'], 'M9.1')
        self.assertEqual(room_packet(self.data, 'P02')['status'], '灰盒通过')
        self.assertEqual(status(self.data)['version'], 'M12.13')
        self.assertEqual(status(self.data)['next_review'], 'M12.13')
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
        self.assertEqual(room_packet(self.data, 'P11')['status'], '灰盒复核')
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
        self.assertIn('d005 通 P06', TRIAL['P05'])
        self.assertIn('d005 通 P05', TRIAL['P06'])
        self.assertIn('单独', room_packet(self.data, 'P11')['trial'])
        self.assertIn('未列入', room_packet(self.data, 'P04')['trial'])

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

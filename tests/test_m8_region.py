"""M8 regional planning, using only the pinned map and temporary consent fixtures."""
from copy import deepcopy
from pathlib import Path
import json
import sys
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / 'tools')]
from tools.m8 import region as reg
from tools.m8.facts import facts
from work_lenses import revised_questions


class Region(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.geo = reg.world()
        cls.original = reg.dataset()

    def setUp(self):
        self.data = deepcopy(self.original)
        self.data['record']['decision'] = None

    def packet(self, role, room=None, phase='resume'):
        return reg.packet(self.data, self.geo, role, room, phase)

    def test_scope(self):
        sig = reg.validate(self.data, self.geo)
        self.assertEqual(64, len(sig))
        self.assertEqual(22, len(self.geo['rooms']))
        self.assertEqual(30, len(self.geo['doors']))
        self.assertEqual(7, len(self.geo['external']))
        self.assertEqual(self.packet('coordinator'), self.packet('director','P11'))
        self.assertFalse(self.packet('coordinator')['construction'])
        self.assertIn('questions', self.data['direction'])
        self.assertEqual(22, len(self.packet('region_director')['rooms']))
        self.assertNotIn('rooms', self.packet('global_director'))
        self.assertEqual({'P10','P12'}, set(self.packet('region_director','P11')['neighbors']))
        self.assertEqual('P11', self.packet('region_review','P11')['room'])

    def test_fieldbook_routes_really_cover_the_region(self):
        stops = [r['path'] for r in self.data['direction']['routes']]
        walked = {frozenset(p) for path in stops for p in zip(path, path[1:])}
        self.assertEqual(walked, {frozenset([e['a'],e['b']]) for e in self.geo['doors']})
        self.assertTrue(set(reg.index(self.geo['rooms'])) <= {i for path in stops for i in path})
        self.assertIn('P09', {e['one_way_from'] for e in self.geo['doors']})

    def test_no_early_reveal(self):
        for r in reg.roles():
            self.assertEqual({}, self.packet(r, 'P06', 'ideation'))
            self.assertEqual({}, self.packet(r, 'P11', 'blind'))
        for r in reg.ISOLATED:
            self.assertEqual({}, self.packet(r,'P11'))
        qs = list(revised_questions(reg.read(reg.HERE/'questions.json')))
        self.assertIn({},qs)
        source = '\n'.join(facts())
        self.assertIn('P09 侧首开',source)
        self.assertNotIn('运粮场',source)

    def test_unknown_scope(self):
        with self.assertRaises(ValueError):
            self.packet('region_director','Z01')
        with self.assertRaises(ValueError):
            self.packet('actor')

    def test_bad_inputs_fail_closed(self):
        for what in ('duplicate','geometry','ref','version','mismatch','unknown_seed'):
            with self.subTest(what=what):
                data = deepcopy(self.data)
                if what == 'duplicate':
                    data['rooms'].append(data['rooms'][0])
                if what == 'geometry':
                    data['direction']['routes'][0]['path']=['P01','P22']
                if what == 'ref':
                    data['inventory'][0]['source']='../irrelevant'
                if what == 'version':
                    data['record']['bundle']='old'
                if what == 'mismatch':
                    data['record']['decision']={'by':'用户'}
                if what == 'unknown_seed':
                    data['rooms'][0]['seeds']=['undefined']
                with self.assertRaises((KeyError,ValueError)):
                    reg.validate(data,self.geo)

    def test_recheck_neighbors_and_old_consumers(self):
        before = deepcopy(self.data)
        room = reg.index(self.data['rooms'])['P11']
        room['look'] += ' changed'
        delta = reg.changes(before,self.data,self.geo)
        self.assertEqual(['P11'], delta['direct'])
        self.assertEqual(['P10','P12'], delta['neighbors'])
        self.assertTrue(delta['revisit'])
        before = deepcopy(self.data)
        k = self.data['inventory'][0]['id']
        reg.index(before['rooms'])['P08']['seeds']=[k]
        self.data['inventory'][0]['advice'] += ' changed'
        self.assertIn('P08',reg.changes(before,self.data,self.geo)['direct'])

    def test_synthetic_release_is_direction_only(self):
        # No approval file is created. Scoped packets are tested only in memory.
        record = self.data['record']
        sig = reg.validate(self.data,self.geo)
        record['decision'] = dict(by='用户',scope='区域方向',source='docs/project/worklines/plains_m8/decisions/fixture.md',
                                  quote='TEST ONLY',sha256=sig)
        orig = Path.read_text
        def test_text(path,*args,**kwargs):
            return (sig + ' 用户原话「TEST ONLY」') if path.name=='fixture.md' else orig(path,*args,**kwargs)
        with patch.object(reg,'trace'), patch.object(Path,'read_text',test_text):
            self.assertFalse(self.packet('director','P06')['construction'])
            self.assertEqual({}, self.packet('art_review','P06'))
            with self.assertRaises(ValueError):
                self.packet('director')
            self.assertNotIn('look', self.packet('engineer','P06')['proposal'])
            self.assertNotIn('rooms', self.packet('director','P06'))
            for role in reg.roles():
                self.packet(role,'P11')
            self.data['rooms'][0]['look'] += ' changed'
            with self.assertRaises(ValueError):
                reg.validate(self.data,self.geo)


if __name__ == '__main__':
    unittest.main()

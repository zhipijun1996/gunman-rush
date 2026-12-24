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
        cls.original = reg.dataset(inventory=True)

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
        self.assertEqual('P11', self.packet('region_review','P11','merge')['room'])

    def test_fieldbook_routes_really_cover_the_region(self):
        stops = [r['path'] for r in self.data['direction']['routes']]
        walked = {frozenset(p) for path in stops for p in zip(path, path[1:])}
        self.assertEqual(walked, {frozenset([e['a'],e['b']]) for e in self.geo['doors']})
        self.assertTrue(set(reg.index(self.geo['rooms'])) <= {i for path in stops for i in path})
        self.assertIn('P09', {e['one_way_from'] for e in self.geo['doors']})

    def test_no_early_reveal(self):
        for r in reg.roles():
            self.assertEqual({}, self.packet(r, 'P06', 'ideation'))
            for phase in ('first', 'selection', 'blind'):
                self.assertEqual({}, self.packet(r, 'P11', phase))
        self.assertEqual({}, self.packet('region_review','P11'))
        self.assertNotIn('inventory',reg.dataset())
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

    def test_short_open_card(self):
        for mutation in (dict(play='idea'), dict(look='example'), dict(seeds=[]),
                         dict(purpose='先这样。再这样'), dict(purpose='一\n二')):
            with self.subTest(mutation=mutation), self.assertRaises(ValueError):
                data=deepcopy(self.data)
                data['rooms'][0].update(mutation)
                reg.validate(data,self.geo)
        self.assertEqual(3,len(reg.dataset()))
        self.assertEqual(reg.validate(self.data,self.geo),reg.validate(reg.dataset(),self.geo))

    def test_recheck_neighbors_and_old_consumers(self):
        before = deepcopy(self.data)
        room = reg.index(self.data['rooms'])['P11']
        room['purpose'] += ' changed'
        delta = reg.changes(before,self.data,self.geo)
        self.assertEqual(['P11'], delta['direct'])
        self.assertEqual(['P10','P12'], delta['neighbors'])
        self.assertTrue(delta['revisit'])
        before = deepcopy(self.data)
        k = self.data['inventory'][0]['id']
        reg.index(before['rooms'])['P08']['seeds']=[k]
        self.data['inventory'][0]['advice'] += ' changed'
        self.assertIn('P08',reg.changes(before,self.data,self.geo)['direct'])

    def test_journey_preserves_returns_and_missing_evidence(self):
        from tools.m8.pulse import journey
        notes = reg.read(reg.DATA/'ledger.json')
        def view():
            return journey(self.data, self.geo, notes, 'P05')
        data = view()
        self.assertTrue(any(r['before'][-3:] == ['P04','P17','P04'] for r in data['passages']))
        self.assertIn('F01', data['external'])
        self.assertIn('P05', data['unverified'])
        self.assertNotIn('P06', data['unverified'])
        reg.index(notes)['P06']['sha256'] = 'stale'
        self.assertIn('P06', view()['unverified'])
        self.assertNotIn('observed', view()['evidence']['P06'])

    def test_private_ledger(self):
        from tools.m8.pulse import report
        notes = reg.read(reg.DATA/'ledger.json')
        whole = report(self.data,self.geo,notes)
        self.assertEqual(22,len(whole["rooms"]))
        self.assertEqual(len(self.data["direction"]["routes"]),len(whole["routes"]))
        current = report(self.data,self.geo,notes,'P11')
        self.assertEqual({'P10','P11','P12'},set(current['rooms']))
        self.assertIn('observed',current['rooms']['P11'])
        self.assertNotIn('observed',current['rooms']['P10'])
        self.assertNotIn('observed',self.packet('region_director','P11'))
        reg.index(notes)['P11']['sha256']='stale'
        old = report(self.data,self.geo,notes,'P11')
        self.assertEqual({'proposed','recheck'},set(old['rooms']['P11']))
        self.assertNotIn('ledger',reg.dataset())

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
                self.packet('director',phase='merge')
            self.assertNotIn('look', self.packet('engineer','P06','merge')['proposal'])
            self.assertNotIn('proposal', self.packet('director','P06'))
            director = self.packet('director','P06','merge')
            self.assertNotIn('rooms', director)
            self.assertIn('play',director)
            self.assertIn('art',director)
            self.assertNotIn('play', self.packet('art','P06','production'))
            self.assertNotIn('art', self.packet('engineer','P06','maintenance'))
            self.assertEqual({'type'},set(self.packet('level',next(
                r['id'] for r in self.data['rooms'] if not r['purpose']),'merge')['proposal']))
            self.assertNotIn('docs/',json.dumps(director))
            for role in reg.roles():
                self.packet(role,'P11')
            self.data['rooms'][0]['purpose'] += ' changed'
            with self.assertRaises(ValueError):
                reg.validate(self.data,self.geo)


if __name__ == '__main__':
    unittest.main()

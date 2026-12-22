import copy
from pathlib import Path
import tempfile
import unittest

from tools.m10.region import prepare, freeze, handoff, current, validate, load
from tools.m9.journey import atlas


class RegionalCreation(unittest.TestCase):
    def test_projection_and_seal(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)/'batch'
            prepare(folder, '一片海'.encode(), 3)
            receipts = load(folder/'issued.json')
            self.assertEqual(len(receipts), 3)
            for seat, manifest in receipts.items():
                self.assertEqual(set(manifest), {'region_ideation.md','SKILL.md','brief.md'})
                self.assertEqual(manifest, receipts['s01'])
                (folder/(seat+'.md')).write_text('idea' + seat)
            extra = folder/'s02'/'leak'
            extra.write_text('old')
            self.assertRaises(ValueError, freeze, folder)
            extra.unlink()
            freeze(folder)
            self.assertEqual({p.name for p in (folder/'desk').iterdir()}, {'01.md','02.md','03.md'})
            for alias, row in load(folder/'private.json').items():
                self.assertEqual((folder/'desk'/alias).read_text(), 'idea'+row['seat'])
            self.assertRaises(FileExistsError, freeze, folder)

    def test_room_visibility(self):
        score, key, actual = current()
        entry = score['rules'][0]
        keys = [entry['id']]
        self.assertRaises(ValueError, handoff, score, key, {'approved': False}, 'P04', keys)
        simulated = dict(approved=True, source='fixture', quote='fixture', verified=keys, sha256=key)
        self.assertEqual(handoff(score, key, simulated, 'P04', keys), [entry['law']])
        self.assertRaises(ValueError, handoff, score, key, simulated, 'P04', ['unknown'])
        self.assertRaises(ValueError, handoff, score, 'other', simulated, 'P04', keys)
        self.assertRaises(ValueError, handoff, score, key, simulated, 'X99', keys)

    def test_world_and_journey(self):
        score, key, _ = current()
        world = atlas()
        for break_one in (lambda x: x['rooms'].pop('P08'), lambda x: x['journeys'].pop(),
                          lambda x: x['beats'][0]['path'].extend(['P01','P22']),
                          lambda x: x['rooms']['P12']['rules'].append('unknown')):
            draft = copy.deepcopy(score)
            break_one(draft)
            self.assertRaises(ValueError, validate, draft, world)

    def test_recorded_decisions(self):
        from tools.m10.region import HERE
        data = load(HERE/'traces.json')

        def encounters(key, event):
            return [item for item in data[key]['contacts'] if item[1] == event]

        self.assertEqual([e[2] for e in encounters('first-main','step')], [0,1,2,3])
        self.assertEqual([e[2] for e in encounters('first-alt','step')], [2,1])
        for label in ('first-miss','first-main-bare','first-alt-bare'):
            self.assertFalse(encounters(label,'step'))
        self.assertEqual([data['second-'+k]['first_coin'] for k in ('main','alt','bypass')],
                         [347,237,180])
        self.assertEqual(data['second-miss']['hp'], 4)
        self.assertEqual(len(encounters('second-spam','takeoff')), 1)
        self.assertFalse(encounters('second-bypass','takeoff'))
        self.assertEqual(encounters('joint-brake','board')[0][0], 215)
        self.assertFalse(encounters('joint-overtake','board'))
        self.assertEqual(encounters('joint-overtake','ring')[-1][-1], 'fly')

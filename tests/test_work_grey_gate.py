"""Real spatial seals, encounter-specific independence and revocable art permission."""
import unittest
from unittest.mock import patch

import test_work_spatial as fixture
import dispatch
from m69 import brief
from work_duty import room_duties
import work_grey_gate as gate


class GreyGate(unittest.TestCase):
    def setUp(self):
        self.sp = fixture.SpatialReview()
        self.addCleanup(self.sp.doCleanups)
        self.sp.setUp()
        self.number = 0

    def cmd(self, action, **row):
        args = [str(self.sp.group), action]
        if row:
            self.number += 1
            path = self.sp.base.root / f'report{self.number}.json'
            dispatch.save(path, dict(fingerprint=self.version['fingerprint']) | row)
            args.append(str(path))
        return gate.run(gate.parser().parse_args(args))

    def prepare(self):
        sp = self.sp
        dispatch.save(sp.contract, dict(entry='d006', goal='d007', abilities=[], mission=dict(primary='play', mode='solo')))
        sp.cmd('freeze', 'P07', sp.paths[0], '--contract', sp.contract)
        sp.base.observe()
        sp.cmd('select', '核对连续战斗时的视野')
        sp.cmd('layout', sp.file('plan'), sp.file('test'))
        self.version = sp.build('one')
        self.trace = sp.file('trace.csv')
        self.data = dict(creators=['author'], cast=[dict(name='新行为', behavior='轮流干扰',
                         source=str(sp.file('behavior.gd')))], traces=[str(self.trace)])
        duties = self.cmd('status')['duties']
        encounter = room_duties('P07')
        self.assertEqual(len(encounter), 8)
        self.assertEqual(duties, encounter | brief.card('P07')[0])
        self.checks = {k: dict(segment=f'实走第{i}秒', notes=f'独立观察 {k}',
                               evidence=str(sp.base.root/'one.webm') if k == '战时镜头' else str(self.trace))
                       for i, k in enumerate(duties)}
        self.report = dict(reviewer='other', basis='realtime', verdict='pass', checks=self.checks)

    def approve(self, reference='message1'):
        return self.cmd('user', decision='approve_art', reference=reference, quote='批准本版进入正式美术')

    def test_permission_revoked(self):
        self.prepare()
        self.cmd('submit', **self.data)
        self.sp.report(self.version, 'first')
        self.cmd('review', **self.report)
        with self.assertRaises(ValueError):
            self.approve()
        for role in ('art_review', 'gameplay_review', 'director'):
            if role == 'director':
                self.sp.pass_production(self.version)
            self.sp.report(self.version, role)
        self.assertEqual(self.cmd('status')['art'], 'blocked')
        self.assertEqual(self.approve()['art'], 'allowed')
        self.cmd('art')
        self.cmd('user', reference='message2', decision='hold', quote='暂停美术')
        with self.assertRaises(ValueError):
            self.cmd('art')
        with self.assertRaises(ValueError):
            self.approve()
        self.approve('message3')
        self.trace.write_text('changed')
        with self.assertRaises(ValueError):
            self.cmd('art')

    def test_scope_and_identity(self):
        self.prepare()
        with self.assertRaises(ValueError):
            self.cmd('submit', **dict(self.data, cast=[True]))
        self.cmd('submit', **self.data)
        with self.assertRaises(ValueError):
            self.cmd('review', **self.report)
        self.sp.report(self.version, 'first')
        self.sp.report(self.version, 'art_review', basis='frames')
        self.sp.report(self.version, 'art_review', reviewer='replacement')
        for name in (' AUTHOR ', 'FIRST', 'art_review', 'replacement'):
            with self.assertRaises(ValueError):
                self.cmd('review', **dict(self.report, reviewer=name))
        encounter_only = {k: self.checks[k] for k in room_duties('P07')}
        for bad in (True, {'封场': self.checks['封场']}, encounter_only, dict(self.checks, 波次=self.checks['同波压力']),
                    dict(self.checks, 战时镜头=dict(self.checks['战时镜头'], evidence=str(self.trace)))):
            with self.assertRaises(ValueError):
                self.cmd('review', **dict(self.report, checks=bad))
        self.cmd('review', **dict(self.report, reviewer='DIRECTOR'))
        self.sp.report(self.version, 'gameplay_review')
        with self.assertRaisesRegex(ValueError, '独立'):
            self.sp.report(self.version, 'director')
        with self.assertRaises(ValueError):
            self.approve()
        self.cmd('production', **dict(self.sp.production_row(self.version), reviewer='replacement'))
        self.sp.report(self.version, 'director', reviewer='fresh')

    def test_rework_and_new_build(self):
        self.prepare()
        self.cmd('submit', **self.data)
        self.sp.report(self.version, 'first')
        self.cmd('review', **dict(self.report, verdict='rework'))
        with self.assertRaises(ValueError):
            self.cmd('review', **self.report)
        self.trace.write_text('changed')
        with self.assertRaisesRegex(ValueError, '材料已变'):
            self.sp.build('two')
        self.trace.write_text('trace.csv')
        old = self.version['fingerprint']
        self.version = self.sp.build('two')
        self.assertEqual(self.cmd('status')['delivery'], 'pending')
        with self.assertRaisesRegex(ValueError, '尚未退回'):
            self.sp.build('three')
        with self.assertRaises(ValueError):
            self.cmd('submit', **dict(self.data, fingerprint=old))
        with self.assertRaises(ValueError):
            self.cmd('art')

    def test_legacy_director_pass_can_be_supplemented(self):
        self.prepare()
        sp = self.sp
        for role in ('first', 'gameplay_review', 'art_review'):
            if role == 'director':
                sp.pass_production(self.version)
            sp.report(self.version, role)
        # Simulate the previous CLI, which signed before the duty report.
        with patch.object(fixture.spatial, 'duty_verdict', return_value='pass'):
            sp.report(self.version, 'director')
        before = (sp.group / 'spatial.json').read_bytes()
        self.cmd('submit', **self.data)
        with self.assertRaises(ValueError):
            self.approve()
        with self.assertRaisesRegex(ValueError, '独立'):
            self.cmd('review', **dict(self.report, reviewer='DIRECTOR'))
        self.cmd('review', **self.report)
        with self.assertRaises(ValueError):
            self.approve()
        sp.pass_production(self.version)
        self.assertEqual((sp.group / 'spatial.json').read_bytes(), before)
        self.assertEqual(self.cmd('status')['art'], 'blocked')
        self.assertEqual(self.approve()['art'], 'allowed')

    def test_duty_rework_allows_new_layout_and_blocks_director(self):
        self.prepare()
        self.cmd('submit', **self.data)
        for role in ('first', 'gameplay_review', 'art_review'):
            if role == 'director':
                self.sp.pass_production(self.version)
            self.sp.report(self.version, role)
        with self.assertRaisesRegex(ValueError, '硬职责'):
            self.sp.report(self.version, 'director')
        self.cmd('review', **dict(self.report, verdict='rework'))
        with self.assertRaisesRegex(ValueError, '硬职责'):
            self.sp.report(self.version, 'director')
        self.sp.cmd('layout', self.sp.file('new-plan'), self.sp.file('new-test'))
        self.version = self.sp.build('two')
        self.assertEqual(self.cmd('status')['review'], 'pending')

    def test_whole_veto_survives_rebuild_and_prior_permission(self):
        sp = self.sp
        self.version = sp.solo(counter=True)
        sp.report(self.version, 'first')
        veto = sp.base.root / 'veto.json'
        dispatch.save(veto, dict(fingerprint=self.version['fingerprint'], role='quality', reviewer='original',
                                 basis='play', segment='折返', verdict='rework', notes=' 整案退回，路线无影响'))
        sp.cmd('review', veto)
        self.version = sp.build('two')
        sp.report(self.version, 'first', reviewer='new')
        sp.pass_duties(self.version)
        for role in ('gameplay_review', 'art_review', 'quality', 'director'):
            if role == 'director':
                sp.pass_production(self.version)
            sp.report(self.version, role)
        self.assertEqual(self.cmd('status')['veto'], str(veto))
        for decision in ('approve_grey', 'approve_art'):
            with self.assertRaisesRegex(ValueError, '整案退回'):
                self.cmd('user', decision=decision, reference='message', quote='批准')
        # Historical approvals cannot make art available either.
        with patch.object(fixture.spatial, 'vetoed', return_value=None):
            self.approve()
        self.assertEqual(self.cmd('status')['art'], 'blocked')
        with self.assertRaisesRegex(ValueError, '整案退回'):
            self.cmd('art')

    def test_legacy_ordinary_room(self):
        # Recreate the previous projection without the new room-card seal.
        with patch.object(brief, 'ROOMS', set()):
            self.version = self.sp.solo()
        for role in ('first', 'art_review', 'gameplay_review', 'director'):
            if role == 'director':
                self.sp.pass_production(self.version)
            self.sp.report(self.version, role)
        self.assertEqual(self.cmd('status')['review'], 'n/a')
        self.approve()
        self.assertEqual(self.cmd('art')['art'], 'allowed')

    def test_card_duties_without_encounter(self):
        self.version = self.sp.solo()
        status = self.cmd('status')
        self.assertEqual(status['duties'], brief.card('P06')[0])
        self.assertEqual(status['review'], 'pending')
        self.cmd('submit', creators=['author'], traces=[str(self.sp.file('trace.csv'))],
                 cast=[dict(name='上行落脚面', behavior='验证首次通行和回程跳落',
                            source=str(self.sp.file('movement.gd')))])
        self.assertEqual(self.cmd('status')['delivery'], 'submitted')
        for role in ('first', 'art_review', 'gameplay_review'):
            if role == 'director':
                self.sp.pass_production(self.version)
            self.sp.report(self.version, role)
        with self.assertRaisesRegex(ValueError, '硬职责'):
            self.sp.report(self.version, 'director')
        with self.assertRaises(ValueError):
            self.approve()
        for altered in ({}, dict(status['duties'], extra='changed')):
            with patch.object(brief, 'card', return_value=(altered, '', False)):
                with self.assertRaisesRegex(ValueError, '硬职责已变'):
                    self.cmd('status')

    def test_open_room_without_duties(self):
        sp = self.sp
        dispatch.save(sp.contract, dict(entry='d004', goal='d005', abilities=[], mission=dict(primary='connector')))
        sp.cmd('freeze', 'P05', sp.paths[0], '--contract', sp.contract)
        sp.base.observe()
        sp.cmd('select', '确认来向')
        sp.cmd('layout', sp.file('plan'), sp.file('test'))
        self.version = sp.build('one')
        self.assertEqual(self.cmd('status')['review'], 'n/a')
        for role in ('first', 'art_review', 'gameplay_review', 'director'):
            if role == 'director':
                sp.pass_production(self.version)
            sp.report(self.version, role)
        self.approve()
        self.assertEqual(self.cmd('art')['art'], 'allowed')


    def test_town_review_binds_actual_trial_layout_and_current_neighbours(self):
        town = gate.production.interfaces("P08")
        self.assertEqual(town["connected"], {"d007": "P07", "d016": "P12", "d008": "P09", "d400": "P21"})
        self.assertEqual(town["pending"], {})
        crossroads = gate.production.interfaces("P09")
        self.assertEqual(crossroads["connected"], {"d008": "P08", "d011": "P18"})
        self.assertEqual(crossroads["pending"], {"d220": "G01"})
        self.assertEqual(gate.production.interfaces("P18")["connected"]["d011"], "P09")
        for key in ["P08", "P09", "P18"]:
            self.assertIn("production/game/room_play/stage/p09.gd", gate.production.interfaces(key)["sources"])
        for key in ["P07", "P08", "P09", "P12", "P21"]:
            self.assertIn("production/game/room_play/stage/p08.gd",
                          gate.production.interfaces(key)["sources"])
        self.assertIn("production/rooms/world/P08.json", town["sources"])

    def test_physical_doors_use_live_host_instead_of_legacy_links(self):
        from room_play import catalog
        p04 = gate.production.interfaces('P04')
        p05 = gate.production.interfaces('P05')
        self.assertEqual(p04['connected'], {'d003': 'P03', 'd004': 'P05', 'd010': 'P17'})
        self.assertEqual(p04['pending'], {})
        self.assertEqual(p05['connected'], {'d004': 'P04', 'd005': 'P06'})
        self.assertEqual(p05['pending'], {'d222': 'F01'})
        for scope in (p04, p05):
            self.assertEqual(scope['entries']['P04']['d004'], 'left')
            self.assertEqual(scope['entries']['P05']['d004'], 'right')
        self.assertEqual(p05['entries']['P05']['d005'], 'top')
        docs = catalog.documents()
        docs['P05']['wells'].clear()
        with patch.object(catalog, 'documents', return_value=docs), self.assertRaisesRegex(ValueError, '实门'):
            gate.production.interfaces('P05')

    def test_reward_wells_bind_the_live_assembly_on_both_sides(self):
        for approach, edge, room in [('P02', 'd009', 'P16'), ('P04', 'd010', 'P17'),
                                     ('P19', 'd331', 'P20')]:
            with self.subTest(room=room):
                outer = gate.production.interfaces(approach)
                inner = gate.production.interfaces(room)
                self.assertEqual(outer['connected'][edge], room)
                self.assertEqual(inner['connected'], {edge: approach})
                self.assertEqual(inner['pending'], {})
                source = f'production/game/room_play/stage/{room.lower()}.gd'
                self.assertEqual(outer['sources'][source], inner['sources'][source])

    def test_connected_and_pending_edges_require_different_evidence(self):
        from copy import deepcopy
        self.version = self.sp.solo()
        scope = self.cmd('status')['interfaces']
        self.assertEqual(scope['connected'], {'d005': 'P05', 'd006': 'P07', 'd014': 'P10'})
        self.assertEqual(scope['pending'], {'d224': 'F16'})
        row = self.sp.production_row(self.version)
        with self.assertRaises(ValueError):
            self.cmd('production', **row)
        for role in ('first', 'art_review', 'gameplay_review'):
            self.sp.report(self.version, role)
        self.sp.pass_duties(self.version)
        with self.assertRaisesRegex(ValueError, '接缝'):
            self.sp.report(self.version, 'director')
        for path in [('art', 'depth'), ('pending', 'd224'), ('seams', 'd014'), ('seams', 'd005'), ('seams', 'd006', 'out'),
                     *(('seams', 'd005', 'back', key) for key in
                       ('offset', 'passage', 'landing', 'readability', 'trace', 'video', 'segment'))]:
            bad = deepcopy(row)
            target = bad
            for key in path[:-1]:
                target = target[key]
            del target[path[-1]]
            with self.subTest(path=path), self.assertRaises(ValueError):
                self.cmd('production', **bad)
        copied = deepcopy(row['seams'])
        copied['d005']['back'] = copied['d005']['out']
        for bad in (dict(fingerprint='old'), dict(basis='frames'), dict(reviewer='author'), dict(seams=copied),
                    dict(seams=dict(row['seams'], d224=row['seams']['d005']))):
            with self.assertRaises(ValueError):
                self.cmd('production', **(row | bad))
        self.cmd('production', **row)
        self.sp.report(self.version, 'director')
        self.approve()
        with patch.object(gate.production, 'interfaces', return_value=dict(scope, sources={})):
            self.assertEqual(self.cmd('status')['production'], 'stale')
            with self.assertRaises(ValueError):
                self.cmd('art')
        self.sp.file('one-seams.csv', b'changed')
        with self.assertRaisesRegex(ValueError, '材料已变'):
            self.cmd('art')

    def test_ordinary_room_conflict_stops_production_and_allows_rebuild(self):
        sp = self.sp
        dispatch.save(sp.contract, dict(entry='d004', goal='d005', abilities=[], mission=dict(primary='connector')))
        sp.cmd('freeze', 'P05', sp.paths[0], '--contract', sp.contract)
        sp.base.observe()
        sp.cmd('select', '确认来向')
        sp.cmd('layout', sp.file('plan'), sp.file('test'))
        self.version = sp.build('one')
        for role in ('first', 'art_review', 'gameplay_review'):
            sp.report(self.version, role)
        with self.assertRaisesRegex(ValueError, '接缝'):
            sp.report(self.version, 'director')
        self.cmd('production', reviewer='art_review', basis='play', verdict='rework', conflict='偏轴复入落空')
        with self.assertRaises(ValueError):
            sp.pass_production(self.version)
        with self.assertRaises(ValueError):
            sp.report(self.version, 'director')
        self.version = sp.build('two')
        self.assertEqual(self.cmd('status')['production'], 'pending')

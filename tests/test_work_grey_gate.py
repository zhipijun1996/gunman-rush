"""Real spatial seals, encounter-specific independence and revocable art permission."""
import unittest

import test_work_spatial as fixture
import dispatch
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
        self.assertEqual(len(duties), 8)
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
        for bad in (True, {'封场': self.checks['封场']}, dict(self.checks, 波次=self.checks['同波压力']),
                    dict(self.checks, 战时镜头=dict(self.checks['战时镜头'], evidence=str(self.trace)))):
            with self.assertRaises(ValueError):
                self.cmd('review', **dict(self.report, checks=bad))
        self.cmd('review', **dict(self.report, reviewer='DIRECTOR'))
        self.sp.report(self.version, 'gameplay_review')
        self.sp.report(self.version, 'director')
        with self.assertRaises(ValueError):
            self.approve()

    def test_rework_and_new_build(self):
        self.prepare()
        self.cmd('submit', **self.data)
        self.sp.report(self.version, 'first')
        self.cmd('review', **dict(self.report, verdict='rework'))
        with self.assertRaises(ValueError):
            self.cmd('review', **self.report)
        self.sp.report(self.version, 'art_review', 'rework')
        old = self.version['fingerprint']
        self.version = self.sp.build('two')
        self.assertEqual(self.cmd('status')['delivery'], 'pending')
        with self.assertRaises(ValueError):
            self.cmd('submit', **dict(self.data, fingerprint=old))
        with self.assertRaises(ValueError):
            self.cmd('art')

    def test_ordinary_room(self):
        self.version = self.sp.solo()
        for role in ('first', 'art_review', 'gameplay_review', 'director'):
            self.sp.report(self.version, role)
        self.assertEqual(self.cmd('status')['review'], 'n/a')
        self.approve()
        self.assertEqual(self.cmd('art')['art'], 'allowed')

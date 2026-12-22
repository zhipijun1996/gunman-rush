"""Run the optional challenge experiment through native queue and spatial records."""
import unittest
from unittest.mock import patch

import test_work_room_queue as fixture
import dispatch
import work_contrast as contrast
from work_room import World


class Contrast(unittest.TestCase):
    def setUp(self):
        # Every command reads the same world. Only the temporary queue and evidence change.
        world = World()
        for target in ('work_room.World', 'work_duty.World'):
            frozen = patch(target, return_value=world)
            frozen.start()
            self.addCleanup(frozen.stop)
        self.q = fixture.RoomQueue()
        self.addCleanup(self.q.doCleanups)
        self.q.setUp()
        self.sp = self.q.sp
        self.director = self.q.root / 'intention.json'
        self.quality = self.q.root / 'finding.json'

    def cmd(self, *args):
        return contrast.run(contrast.parser().parse_args([str(self.q.folder), *map(str, args)]))

    def select(self, version='revision'):
        sp = self.sp
        dispatch.save(sp.contract, dict(entry='d013', goal='d012', abilities=[]))
        sp.cmd('freeze', 'P11', *sp.paths, '--counter', '--contract', sp.contract)
        self.q.cmd('init', 'P11', '--kind', 'open', '--count', 4, '--contrast')
        self.q.cmd('bind', sp.group)
        sp.base.observe()
        sp.cmd('expose')
        sp.cmd('advise', sp.file('a.md'), sp.file('b.md'))
        if version:
            sp.base.distill()
            sp.cmd('rework', sp.base.draft)
            sp.base.decide(version)
        status = self.cmd('status')
        self.row = dict(reviewer='Director', batch=status['batch'], decision=status['decision'],
                        alternatives={'01': '等开口，躲过', '02': '等车，躲过', '03': '跑，赶上', '04': '推，开路'},
                        comparison='前两案都在等，后两案一个抢时间，一个改路。', action='pivot')

    def lock(self, **changes):
        dispatch.save(self.director, dict(self.row, promise='改道', loss='捷径', refute='等也一样') | changes)
        return self.cmd('lock', self.director)

    def build(self, name='one'):
        if name == 'one':
            self.sp.cmd('layout', self.sp.file('plan'), self.sp.file('test'))
        self.q.version = self.sp.build(name, self.q.route)
        self.q.core = self.q.cmd('status')['core']
        self.q.deliver()
        self.sp.report(self.q.version, 'first', reviewer=name + '-first')

    def quality_review(self, verdict='pass', basis='play', full=True, name='quality'):
        self.sp.report(self.q.version, 'quality', verdict, name, basis=basis,
                       coverage=self.q.coverage if full else None)

    def check(self, **changes):
        status = self.cmd('status')
        dispatch.save(self.quality, dict(reviewer=' QUALITY ', promise_id=status['promise_id'],
                                        fingerprint=status['fingerprint'], easy='等到路开',
                                        attempt='推开了', stakes='少等一趟', holds=True, reason='回程能再用') | changes)
        return self.cmd('check', self.quality)

    def finish(self, director='director'):
        for role in ('art_review', 'gameplay_review'):
            self.sp.report(self.q.version, role)
        self.sp.pass_production(self.q.version)
        self.sp.report(self.q.version, 'director', reviewer=director)

    def test_opt_in_and_prior_lock(self):
        with self.assertRaisesRegex(ValueError, '开放四案'):
            self.q.cmd('init', 'P11', '--kind', 'experience', '--brief', '好玩', '--count', 4, '--contrast')
        self.select()
        for change in [dict(batch='other'), dict(decision='other'), dict(alternatives={}),
                       dict(refute=''), dict(promise='  '), dict(loss=False), dict(comparison='')]:
            with self.assertRaises(ValueError):
                self.lock(**change)
        self.build()
        with self.assertRaisesRegex(ValueError, '首次布局前'):
            self.lock()
        self.quality_review()
        self.finish()
        with self.assertRaisesRegex(ValueError, '前置承诺'):
            self.q.cmd('next')

    def test_withdraw_all_before_decision(self):
        self.select(None)
        with self.assertRaisesRegex(ValueError, '选稿'):
            self.lock()
        dispatch.save(self.director, dict(self.row, action='restart'))
        self.assertEqual(self.cmd('lock', self.director)['action'], 'restart')
        with self.assertRaises(ValueError):
            self.cmd('check', self.quality)
        with self.assertRaises(ValueError):
            self.cmd('verify')
        self.assertEqual(self.q.cmd('restart', '另起四案')['stage'], 'draft')
        with self.assertRaises(ValueError):
            self.cmd('status')

    def test_pivot_requires_selected_revision(self):
        self.select('original')
        with self.assertRaisesRegex(ValueError, '二创稿'):
            self.lock()
        self.assertEqual(self.lock(action='keep')['action'], 'keep')

    def test_region_and_receipt(self):
        self.select()
        receipt = self.lock()
        self.assertNotIn('alternatives', receipt)
        self.assertNotIn('reviewer', receipt)
        source = self.sp.group
        self.sp.group = self.q.root / 'region'
        self.sp.cmd('region', source, self.sp.file('local.md'))
        self.q.cmd('bind', self.sp.group)
        self.assertEqual(receipt, self.cmd('status'))
        with self.assertRaisesRegex(ValueError, '一次'):
            self.cmd('lock', self.director)
        self.build()
        self.quality_review()
        for change in [dict(reviewer='director'), dict(fingerprint='other'), dict(promise_id='other'),
                       dict(holds=False), dict(holds='true'), dict(stakes='')]:
            with self.assertRaises(ValueError):
                self.check(**change)
        self.assertTrue(self.check()['holds'])
        with self.assertRaises(ValueError):
            self.cmd('verify')
        self.finish()
        self.assertTrue(self.cmd('verify')['holds'])
        original = self.director.read_bytes()
        self.director.write_text('changed')
        with self.assertRaisesRegex(ValueError, '对照记录已变'):
            self.q.cmd('next')
        self.director.write_bytes(original)
        self.assertEqual(self.q.cmd('next')['stage'], 'complete')
        self.assertEqual(self.q.cmd('receipt', 'P11')['stage'], 'await_user')
        self.quality.write_text('changed')
        with self.assertRaisesRegex(ValueError, '对照记录已变'):
            self.q.cmd('receipt', 'P11')

    def test_rework_needs_new_evidence(self):
        self.select()
        self.lock()
        self.build()
        self.quality_review('rework')
        self.assertFalse(self.check(holds=False)['holds'])
        with self.assertRaises(ValueError):
            self.cmd('verify')
        self.build('two')
        self.quality_review(name='independent')
        self.finish()
        self.assertNotIn('holds', self.cmd('status'))
        with self.assertRaisesRegex(ValueError, '构建'):
            self.cmd('check', self.quality)
        with self.assertRaisesRegex(ValueError, '实操对照'):
            self.q.cmd('next')
        self.quality = self.q.root / 'again.json'
        self.check(reviewer='independent')
        self.assertTrue(self.cmd('verify')['holds'])

    def test_native_observation_must_be_full_play(self):
        self.select()
        self.lock()
        self.build()
        self.quality_review(basis='realtime', full=False)
        with self.assertRaisesRegex(ValueError, '整程实操'):
            self.check()
        self.quality_review(name='watcher', basis='realtime')
        with self.assertRaisesRegex(ValueError, '整程实操'):
            self.check(reviewer='watcher')

    def test_director_must_match(self):
        self.select()
        self.lock()
        self.build()
        self.quality_review()
        self.check()
        self.finish('different')
        with self.assertRaisesRegex(ValueError, '总监不一致'):
            self.q.cmd('next')


if __name__ == '__main__':
    unittest.main()

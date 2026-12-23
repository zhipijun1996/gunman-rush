"""Exercise the room queue through the original selection, spatial and greybox commands."""
from pathlib import Path
import unittest

import test_work_spatial as fixture
import dispatch
import work_grey_gate as gate
import work_room_queue as queue


class RoomQueue(unittest.TestCase):
    def setUp(self):
        self.sp = fixture.SpatialReview()
        self.addCleanup(self.sp.doCleanups)
        self.sp.setUp()
        self.root = self.sp.base.root
        self.folder = self.root / 'queue'
        self.route = ['出发', '折返', '抵达']
        self.coverage = dict(route=self.route, start_frame=0, end_frame=150, continuous_frames=151)

    def cmd(self, *args):
        return queue.run(queue.parser().parse_args([str(self.folder), *map(str, args)]))

    def file(self, name, **row):
        path = self.root / (name + '.json')
        dispatch.save(path, dict(fingerprint=self.version['fingerprint'], **row))
        return path

    def grey(self, *args):
        return gate.run(gate.parser().parse_args([str(self.sp.group), *map(str, args)]))

    def prepare(self, *later, wait=False):
        sp = self.sp
        sp.cmd('freeze', 'P06', *sp.paths, '--counter', '--contract', sp.contract)
        duties = dispatch.load(sp.group / 'spatial.json')['context']['硬职责']
        self.cmd('init', 'P06', *later, '--kind', 'place', '--brief', next(iter(duties.values())), '--count', 4,
                 *(['--wait-user'] if wait else []))
        self.assertEqual(self.cmd('bind', sp.group)['stage'], 'outline')
        sp.base.observe()
        sp.cmd('expose')
        sp.cmd('advise', sp.file('a.md'), sp.file('b.md'))
        sp.base.distill()
        sp.cmd('rework', sp.base.draft)
        sp.base.decide()
        self.assertEqual(self.cmd('status')['stage'], 'layout')
        if later:
            source = sp.group
            sp.group = self.root / 'regional'
            sp.cmd('region', source, sp.file('direction.md'))
            self.cmd('bind', sp.group)
        sp.cmd('layout', sp.file('plan'), sp.file('test'))
        self.version = sp.build('one', self.route)
        self.core = self.cmd('status')['core']
        self.assertEqual(self.core, sp.base.synthesis()['core'])

    def deliver(self, preserved=True):
        self.delivery = self.file(self.version['version'] + '-delivery', creators=['author'],
                                  core=self.core, notes='实走依据', preserved=preserved,
                                  cast=[dict(name='地形', behavior='地形', source=str(self.sp.file('source')))],
                                  traces=[str(self.sp.file('trace'))])
        return self.cmd('delivery', self.delivery)

    def finish(self):
        sp = self.sp
        duties = self.grey('status')['duties']
        if duties:
            self.grey('submit', self.delivery)
        sp.report(self.version, 'first')
        if duties:
            checks = {key: dict(notes='检查'+key, segment='中段', evidence=str(self.root/'one.webm'))
                      for key in duties}
            self.grey('review', self.file('duty', reviewer='other', basis='play', verdict='pass', checks=checks))
        for role in ('art_review', 'gameplay_review'):
            sp.report(self.version, role)
        sp.report(self.version, 'quality', coverage=self.coverage)
        self.assertEqual(self.cmd('status')['stage'], 'production_review')
        sp.pass_production(self.version)
        sp.report(self.version, 'director')
        result = self.cmd('status')
        self.assertEqual(result['stage'], 'await_user')
        self.assertEqual(result['art'], 'blocked')
        self.assertEqual(result['user'], 'pending')

    def test_serial_and_recovery(self):
        self.prepare('P07', 'P08')
        self.assertNotIn('P07', str(self.cmd('status')))
        self.assertEqual(self.deliver()['stage'], 'first')
        with self.assertRaises(ValueError):
            self.cmd('next')
        self.finish()
        result = self.cmd('next')
        self.assertEqual(result['room'], 'P07')
        self.assertEqual(result['count'], 4)
        self.assertEqual(result['submitted']['art'], 'blocked')
        with self.assertRaisesRegex(ValueError, '当前一房'):
            self.cmd('bind', self.sp.group)
        with self.assertRaises(ValueError):
            self.cmd('next')
        self.assertEqual(self.cmd('status')['completed'], 1)
        board = dispatch.load(self.folder/'queue.json')
        self.assertNotIn('versions', board['done'][0])
        receipt = dispatch.local(board['done'][0]['receipt'])
        dispatch.save(receipt, {})
        with self.assertRaisesRegex(ValueError, '回执已变'):
            self.cmd('receipt', 'P06')
        self.assertEqual(self.cmd('status')['room'], 'P07')

    def test_wait_user_is_bound_to_current_room(self):
        self.prepare('P07', wait=True)
        self.deliver()
        self.finish()
        self.assertTrue(self.cmd('status')['wait_user'])
        with self.assertRaisesRegex(ValueError, '逐房等待'):
            self.cmd('next')
        self.grey('user', self.file('pause', decision='hold', reference='test-1', quote='暂停'))
        with self.assertRaisesRegex(ValueError, '逐房等待'):
            self.cmd('next')
        self.grey('user', self.file('approved', decision='approve_grey', reference='test-2', quote='灰盒通过'))
        with self.assertRaisesRegex(ValueError, 'hold'):
            self.sp.cmd('layout', self.sp.file('new'), self.sp.file('new-check'), '--queue', self.folder)
        result = self.cmd('next')
        self.assertEqual(result['room'], 'P07')
        self.assertTrue(result['wait_user'])
        self.assertEqual(result['submitted']['art'], 'blocked')

    def test_ruling_rebuild(self):
        self.prepare()
        self.deliver(False)
        cut = self.file('cut', reviewer='director', decision='rework', notes='替代无法保留原意')
        self.assertEqual(self.cmd('ruling', cut)['stage'], 'rework')
        original = cut.read_bytes()
        cut.write_text('changed')
        with self.assertRaisesRegex(ValueError, '裁决文件已变'):
            self.sp.build('invalid', self.route, queue=self.folder)
        cut.write_bytes(original)
        previous = self.version['fingerprint']
        self.version = self.sp.build('two', self.route, queue=self.folder)
        self.assertNotEqual(previous, self.version['fingerprint'])
        self.assertEqual(self.cmd('status')['stage'], 'delivery')
        with self.assertRaisesRegex(ValueError, '当前版本'):
            self.sp.build('three', self.route, queue=self.folder)

    def test_held_passed_version_requires_new_layout_before_live_source_changes(self):
        self.prepare()
        self.deliver()
        self.finish()
        sp = self.sp
        layout = ('layout', sp.file('plan2'), sp.file('test2'), '--queue', self.folder)
        with self.assertRaisesRegex(ValueError, 'hold'):
            sp.cmd(*layout)
        self.grey('user', self.file('pause', decision='hold', reference='test-1', quote='请局部修改'))
        with self.assertRaisesRegex(ValueError, '逐房等待'):
            self.cmd('next')
        with self.assertRaisesRegex(ValueError, '当前版本'):
            sp.build('invalid', self.route, queue=self.folder)
        source = self.root / 'source'
        source.write_text('changed')
        with self.assertRaisesRegex(ValueError, '材料已变'):
            sp.cmd(*layout)
        source.write_text('source')
        gate_path = sp.group / 'grey_gate.json'
        original = gate_path.read_bytes()
        old_build = dispatch.load(sp.group / 'spatial.json')['builds'][0]
        sp.cmd(*layout)
        source.write_text('v2')
        self.assertEqual(self.cmd('status')['stage'], 'build')
        self.version = sp.build('two', self.route)
        self.assertEqual(self.cmd('status')['stage'], 'delivery')
        self.assertEqual(self.grey('status')['user'], 'pending')
        self.assertEqual(gate_path.read_bytes(), original)
        state = dispatch.load(sp.group / 'spatial.json')
        self.assertEqual(state['builds'][0], old_build)
        self.assertEqual(state['user_returns'][old_build['fingerprint']]['reference'], 'test-1')
        with self.assertRaises(ValueError):
            self.cmd('next')
        with self.assertRaises(ValueError):
            self.grey('art')

    def test_single_room_cuts(self):
        self.prepare()
        self.assertEqual(self.deliver(False)['stage'], 'ruling')
        with self.assertRaisesRegex(ValueError, '分别留存'):
            self.cmd('ruling', self.delivery)
        for reviewer in ('AUTHOR', 'director'):
            path = self.file('decision', reviewer=reviewer, decision='accept', notes='替代成立')
            if reviewer == 'AUTHOR':
                with self.assertRaises(ValueError):
                    self.cmd('ruling', path)
            else:
                self.assertEqual(self.cmd('ruling', path)['stage'], 'first')
        self.finish()
        self.assertEqual(self.cmd('next')['stage'], 'complete')
        self.assertEqual(self.cmd('status')['stage'], 'complete')
        self.assertEqual(self.cmd('receipt', 'P06')['fingerprint'], self.version['fingerprint'])
        self.delivery.write_text('changed')
        with self.assertRaisesRegex(ValueError, '文件已变'):
            self.cmd('receipt', 'P06')

    def test_whole_rejection_survives_rebuild(self):
        self.prepare()
        self.deliver()
        sp = self.sp
        sp.report(self.version, 'first')
        veto = self.file('veto', role='quality', reviewer='outsider', basis='play',
                         segment='折返', verdict='rework', notes='整案退回，走法无影响')
        sp.cmd('review', veto)
        self.assertEqual(self.cmd('status')['stage'], 'rejected')
        for role in ('art_review', 'gameplay_review'):
            sp.report(self.version, role)
        with self.assertRaises(ValueError):
            sp.report(self.version, 'director')
        sp.build('two', self.route)
        with self.assertRaisesRegex(ValueError, '整案退回'):
            self.cmd('next')
        group = dispatch.load(sp.group/'group.json')
        base = group['codes'][group['choice']]
        author = next(Path(p) for p in sp.paths if dispatch.digest(
            queue.spatial.selection.concept(Path(p))) == base)
        self.assertEqual(self.cmd('restart', '新构思')['room'], 'P06')
        sp.group = self.root / 'new'
        sp.cmd('freeze', 'P06', *sp.paths, '--counter', '--contract', sp.contract)
        with self.assertRaisesRegex(ValueError, '重新起稿'):
            self.cmd('bind', sp.group)

        other = next(Path(p) for p in sp.paths if Path(p) != author)
        other.write_text('换掉落选稿\n---\n全新方案')
        sp.group = self.root / 'changed'
        sp.cmd('freeze', 'P06', *sp.paths, '--counter', '--contract', sp.contract)
        with self.assertRaisesRegex(ValueError, '被否原稿'):
            self.cmd('bind', sp.group)
        author.write_text(sp.base.draft.read_text())
        sp.group = self.root / 'recycled'
        sp.cmd('freeze', 'P06', *sp.paths, '--counter', '--contract', sp.contract)
        with self.assertRaisesRegex(ValueError, '被否原稿'):
            self.cmd('bind', sp.group)
        author.write_text('新构思\n---\n新体验')
        sp.group = self.root / 'fresh'
        sp.cmd('freeze', 'P06', *sp.paths, '--counter', '--contract', sp.contract)
        self.assertEqual(self.cmd('bind', sp.group)['stage'], 'outline')
        current = dispatch.load(self.folder/'queue.json')['current']
        build = dict(first=[], reviews=dict(quality=dict(role='quality', reviewer='OUTSIDER')), fingerprint='new')
        current['versions'] = {'new': {}}
        with self.assertRaisesRegex(ValueError, '另派质量主审'):
            queue.independent(current, dict(builds=[build]), build)
        build['reviews']['quality']['reviewer'] = 'author'
        with self.assertRaisesRegex(ValueError, '创作者'):
            queue.independent(current, dict(builds=[build]), build)

    def test_rework_resets_evidence(self):
        self.prepare()
        self.deliver()
        self.sp.report(self.version, 'first')
        self.sp.report(self.version, 'quality', verdict='rework')
        self.assertEqual(self.cmd('status')['stage'], 'rework')
        self.version = self.sp.build('two', self.route)
        self.assertEqual(self.cmd('status')['stage'], 'delivery')
        with self.assertRaisesRegex(ValueError, '指纹'):
            self.cmd('delivery', self.delivery)
        self.assertEqual(self.deliver()['stage'], 'first')
        self.sp.report(self.version, 'first', reviewer='fresh')
        self.sp.report(self.version, 'quality', reviewer=' QUALITY ', coverage=self.coverage)
        with self.assertRaisesRegex(ValueError, '另派质量主审'):
            self.cmd('status')
        self.delivery.write_text('changed')
        with self.assertRaisesRegex(ValueError, '文件已变'):
            self.cmd('status')

    def test_author_cannot_review(self):
        self.prepare()
        self.deliver()
        self.sp.report(self.version, 'first')
        self.sp.report(self.version, 'quality', reviewer=' AUTHOR ', coverage=self.coverage)
        with self.assertRaisesRegex(ValueError, '创作者'):
            self.cmd('status')

    def test_no_batch_reduction_or_disabled_quality(self):
        self.cmd('init', 'P06', 'P07', '--kind', 'place', '--brief', '保留视野', '--count', 4)
        self.assertEqual(self.cmd('status')['brief'], '保留视野')
        self.sp.freeze()
        with self.assertRaisesRegex(ValueError, '主审'):
            self.cmd('bind', self.sp.group)
        self.sp.group = self.root / 'duo'
        dispatch.save(self.sp.contract, dict(entry='d005', goal='d006', abilities=[],
                                            mission=dict(primary='connector', mode='duo')))
        self.sp.cmd('freeze', 'P06', *self.sp.paths[:2], '--counter', '--contract', self.sp.contract)
        with self.assertRaisesRegex(ValueError, '案数'):
            self.cmd('bind', self.sp.group)

    def test_per_room_plan_and_actual_brief(self):
        path = self.root / 'queue-plan.json'
        dispatch.save(path, [dict(room='P06', kind='place', count=4, brief='不存在的方向'),
                             dict(room='P07', kind='experience', count=2, brief='另一房方向')])
        result = self.cmd('init', '--plan', path)
        self.assertNotIn('另一房方向', str(result))
        self.sp.cmd('freeze', 'P06', *self.sp.paths, '--counter', '--contract', self.sp.contract)
        with self.assertRaisesRegex(ValueError, '对应意图'):
            self.cmd('bind', self.sp.group)

    def test_open_does_not_inherit_direction(self):
        self.cmd('init', 'P06', '--kind', 'open', '--count', 4)
        self.sp.cmd('freeze', 'P06', *self.sp.paths, '--counter', '--contract', self.sp.contract)
        with self.assertRaisesRegex(ValueError, '完全开放'):
            self.cmd('bind', self.sp.group)

    def test_open_cannot_use_unsupported_fewer_candidates(self):
        for count in (1, 2):
            with self.assertRaisesRegex(ValueError, '原生四案'):
                self.cmd('init', 'P11', '--kind', 'open', '--count', count)
        plan = self.root/'plan.json'
        dispatch.save(plan, [dict(room='P11', kind='open', count=4), dict(room='P12', kind='open', count=2)])
        with self.assertRaisesRegex(ValueError, '原生四案'):
            self.cmd('init', '--plan', plan)

    def test_open_and_experience(self):
        with self.assertRaises(ValueError):
            self.cmd('init', 'P06', '--kind', 'open', '--brief', '偷加方向', '--count', 4)
        with self.assertRaises(ValueError):
            self.cmd('init', 'P06', '--kind', 'experience', '--count', 4)
        self.cmd('init', 'P06', '--kind', 'experience', '--brief', '先松后紧', '--count', 4)
        with self.assertRaises(ValueError):
            self.cmd('init', 'P06', '--kind', 'open', '--count', 1)
        path = self.folder / 'queue.json'
        dispatch.save(path, dict(dispatch.load(path), count=1))
        with self.assertRaisesRegex(ValueError, '已变'):
            self.cmd('status')


if __name__ == '__main__':
    unittest.main()

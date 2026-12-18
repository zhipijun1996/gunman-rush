"""Feedback is coordinator-only. Reuse stays inside the existing dispatch transaction."""
import contextlib
import io
import json
from pathlib import Path
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import dispatch
import work_feedback


def task(name, role='level', **extra):
    return dict(role=role, brief='private case', accept='internal check', free='choose',
                review=dict(mode='peer', brief='check'), write=[f'{name}.txt']) | extra


class FeedbackTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.enterContext(patch.object(dispatch, 'ROOT', self.root))
        self.enterContext(patch('work_room.room_facts', side_effect=lambda r: {'plan': {'region': r[0]}}))
        self.enterContext(patch.object(dispatch, 'select', return_value=[]))
        self.board = self.root / 'dispatch.json'

    def act(self, command, id='a', **args):
        return dispatch.run(SimpleNamespace(command=command, id=id, board=self.board.name, **args))

    def init(self, **tasks):
        self.board.unlink(missing_ok=True)
        path = self.root / 'plan.json'
        dispatch.save(path, dict(goal='secret', tasks=tasks))
        self.act('init', plan=path)

    def submit(self, actor='author', name='a', text='initial'):
        job = self.act('start', name, actor=actor)
        (self.root / f'{name}.txt').write_text(text)
        self.act('submit', name, token=job['token'], evidence='hidden report')
        return job

    def test_routes_require_explicit_scope_and_preference(self):
        for issue in work_feedback.ROUTES:
            result = work_feedback.plan(issue)
            self.assertNotIn(result['owner']['role'], ['coordinator', *result['fresh']])
            self.assertIn('限本次', result['memory'])
        self.assertEqual(work_feedback.plan('play')['owner'], dict(role='level', scope='room'))
        self.assertEqual(work_feedback.plan('region_art')['owner'], dict(role='art', scope='region'))
        self.assertEqual(work_feedback.plan('game')['owner'], dict(role='global_director', scope='global'))
        self.assertEqual(work_feedback.plan('region')['owner'], dict(role='region_director', scope='region'))
        self.assertEqual(work_feedback.plan('region')['fresh'], ['blind', 'gameplay_review', 'region_review'])
        self.assertEqual(work_feedback.plan('mixed')['owner'], dict(role='director', scope='room'))
        style = work_feedback.plan('style', lasting=True)
        self.assertEqual(style['owner'], dict(role='art', scope='global'))
        self.assertIn('候选', style['memory'])
        self.assertIn('须用户确认', style['confirm'])
        self.assertIn('已确认', work_feedback.plan('style', authorized=True)['confirm'])

    def test_enemy_feedback_keeps_blind_observation_separate_from_retest(self):
        plan = work_feedback.plan('enemy')
        self.assertEqual(plan['owner'], dict(role='enemy'))
        self.assertEqual(plan['consult'], 'encounter')
        self.assertEqual(plan['fresh'], ['blind', 'gameplay_review'])
        self.assertEqual(work_feedback.plan('encounter')['owner']['role'], 'encounter')

        media = 'build/run.webm'
        capture = task('capture', 'integration', skill='review-capture')
        capture.update(write=[media], review=dict(mode='blind', brief='你会怎么做？', read=[media]))
        trial = task('trial', 'enemy', needs=['capture'], read=[media])
        trial['review'] = dict(mode='peer', role='gameplay_review', brief=plan['retest'], read=[media])
        self.init(capture=capture, trial=trial)
        job = self.act('start', 'capture', actor='camera')
        (self.root / 'build').mkdir()
        (self.root / media).write_bytes(b'sample')
        self.act('submit', 'capture', token=job['token'], evidence='private')
        with self.assertRaises(ValueError):
            self.act('start', 'trial', actor='author')
        first = self.act('review', 'capture', actor='first')
        self.assertIn('godot-room-playtest-review', first['message'])
        for secret in ('private', '主动利用', 'enemy-creator', 'gameplay-reviewer'):
            self.assertNotIn(secret, first['message'])
        self.act('approve', 'capture', token=first['token'], evidence='sealed')
        self.assertIn('enemy-creator', self.submit(name='trial')['message'])
        for actor in ('first', 'author', 'camera'):
            with self.assertRaises(ValueError):
                self.act('review', 'trial', actor=actor)
        peer = self.act('review', 'trial', actor='independent')
        self.assertIn('gameplay-reviewer', peer['message'])
        self.assertIn(plan['retest'], peer['message'])
        self.assertNotIn('sealed', peer['message'])
        self.act('reject', 'trial', token=peer['token'], finding='先听后看', impact='误判', retest='对照背向接近')
        self.assertEqual(self.act('status')['states']['trial'], 'rework')
        self.act('reset', 'capture', reason='改版重采')
        self.assertEqual(self.act('status')['states']['trial'], 'waiting')

    def test_impact_matches_reset_and_never_exposes_the_board(self):
        self.init(a=task('a'), b=task('b', needs=['a']), c=task('c', needs=['b']), z=task('z'))
        self.act('start', actor='writer')
        self.act('start', 'z', actor='parallel')
        original = self.board.read_bytes()
        preview = work_feedback.impact(self.board.name, 'a')
        self.assertEqual(original, self.board.read_bytes())
        self.assertEqual(preview['stop'], ['a'])
        for secret in ('writer', 'private case', 'secret', 'token'):
            self.assertNotIn(secret, dispatch.encode(preview))
        self.act('reset', reason='reported')
        self.assertEqual(list(preview['states']), dispatch.load(self.board)['events'][-1]['affected'])

    def test_reward_packet_is_versioned_and_not_given_to_blind_observers(self):
        rules = self.root / dispatch.REWARD_RULES
        rules.parent.mkdir(parents=True)
        rules.write_text('v1')
        self.init(a=task('a', rewards=True), b=task(
            'b', rewards=True, write=['build/b.txt'],
            review=dict(mode='blind', read=['build/b.txt'], brief='what happened?')))
        self.assertIn(dispatch.REWARD_RULES, self.submit()['message'])
        self.assertIn(dispatch.REWARD_RULES, self.act('review', actor='peer')['message'])
        job = self.act('start', 'b', actor='capture')
        (self.root / 'build').mkdir()
        (self.root / 'build/b.txt').write_text('player material')
        self.act('submit', 'b', token=job['token'], evidence='private evidence')
        observer = self.act('review', 'b', actor='player')
        self.assertNotIn(dispatch.REWARD_RULES, observer['message'])
        self.assertNotIn('private evidence', observer['message'])
        rules.write_text('v2')
        self.assertEqual(self.act('status')['states'], {'a': 'stale', 'b': 'stale'})

    def test_lean_blind_packet_preserves_isolation_and_cannot_be_distributed(self):
        (self.root / 'build').mkdir()
        path = 'build/one.txt'
        self.init(a=task('a', write=[path], review=dict(
            mode='blind', read=[path], brief='player prompt ' * 100)))
        job = self.act('start', actor='author')
        (self.root / path).write_text('frame')
        self.act('submit', token=job['token'], evidence='secret report')
        review = self.act('review', actor='observer', lean=True)
        body = (self.root / review['packet']).read_text()
        self.assertIn(path, body)
        for secret in ('private case', 'internal check', 'secret report', job['token']):
            self.assertNotIn(secret, body)
        with self.assertRaisesRegex(ValueError, '派工缓存'):
            self.init(b=task('b', read=[review['packet']]))

    def test_lean_packets_keep_original_instructions_and_short_status_keeps_actions(self):
        self.init(a=task('a', brief='design ' * 400), b=task('b', needs=['a']))
        job = self.act('start', actor='writer', lean=True)
        self.assertEqual(job['fork_turns'], 'none')
        self.assertNotIn('design', job['message'])
        body = (self.root / job['packet']).read_text()
        self.assertIn('design ' * 400, body)
        self.assertIn(job['token'], body)
        self.assertEqual(job['chars'], len(body))
        self.assertLess(len(job['message']), len(body) // 4)
        full, summary = self.act('status'), self.act('status', lean=True)
        self.assertNotIn('states', summary)
        self.assertEqual(summary['counts'], dict(working=1, waiting=1))
        for key in ('active', 'next', 'blocked', 'integrated'):
            self.assertEqual(summary[key], full[key])

    def test_changed_files_cover_readers_and_descendants_without_touching_siblings(self):
        self.init(a=task('a'), b=task('b', needs=['a'], read=['a.txt']),
                  c=task('c', review=dict(mode='peer', brief='check', read=['rules.md'])),
                  d=task('d', needs=['c']), z=task('z'))
        before = self.board.read_bytes()
        preview = work_feedback.impact(self.board.name, changed=['a.txt', 'rules.md', 'unknown.gd'])
        self.assertEqual(set(preview['roots']), {'a', 'c'})
        self.assertEqual(set(preview['states']), {'a', 'b', 'c', 'd'})
        self.assertEqual(preview['unmatched'], ['unknown.gd'])
        flow = work_feedback.impact(self.board.name, changed=['docs/project/flows/quality.md'])
        self.assertFalse(flow['unmatched'])
        self.assertEqual(set(flow['states']), {'a', 'b', 'c', 'd', 'z'})
        self.assertEqual(self.board.read_bytes(), before)

    def test_m8_impact_only_selects_bound_tasks_and_their_descendants(self):
        self.init(a=task('a', 'region_director', region='P', m8=True),
                  b=task('b', needs=['a']), c=task('c', 'region_director', region='P'))
        impact = work_feedback.impact(self.board.name, changed=['tools/m8/data/record.json'])
        self.assertEqual(impact['roots'], ['a'])
        self.assertEqual(set(impact['states']), {'a', 'b'})
        self.assertFalse(impact['unmatched'])

    def test_continuity_scopes_and_conflicts(self):
        for role, scope, room_b, allowed in (
                ('level', 'room', 'P01', True), ('level', 'room', 'P02', False),
                ('environment', 'room', 'R01', False), ('director', 'region', 'P02', True),
                ('director', 'region', 'R01', False), ('director', 'global', 'R01', True),
                ('region_director', 'region', 'P02', True), ('region_director', 'region', 'R01', False),
                ('director', 'room', 'P01', True), ('director', 'room', 'P02', False),
                ('global_director', 'global', 'R01', True),
                ('art', 'global', 'R01', True), ('art', 'region', 'R01', False)):
            with self.subTest(role=role, scope=scope, room=room_b):
                self.init(**{n: task(n, role, room=room, scope=scope)
                             for n, room in [('a', 'P01'), ('b', room_b), ('c', 'P01')]})
                self.submit(text=f'{role}{scope}{room_b}')
                if not allowed:
                    with self.assertRaises(ValueError):
                        self.act('start', 'b', actor='author', resume=True)
                    continue
                self.assertEqual(self.act('start', 'b', actor='author', resume=True)['target'], 'author')
                with self.assertRaises(ValueError):
                    self.act('start', 'c', actor='author', resume=True)

    def test_legacy_interviews_still_load_and_reset_without_resuming(self):
        for scope in ('global', 'region'):
            self.init(**{n: task(n, 'director', scope=scope, region='P', skill='design-grill')
                         for n in ('a', 'b')})
            self.assertIn('design-grill/SKILL.md', self.submit(text=scope)['message'])
            self.assertEqual(self.act('status')['states']['a'], 'submitted')
            with self.assertRaises(ValueError):
                self.act('start', 'b', actor='author', resume=True)
            self.act('reset', reason='new brief')
            self.assertEqual(self.act('status')['states']['a'], 'ready')

    def test_directors_default_to_distinct_scopes(self):
        self.init(a=task('a', 'director', room='P01'), b=task('b', 'director', room='P02'),
                  c=task('c', 'region_director', room='P01'), d=task('d', 'global_director'),
                  legacy=task('legacy', 'director', region='P', skill='region-creative-director'))
        first = self.submit()
        self.assertIn('房间 P01', first['message'])
        self.assertIn('region-creative-director/SKILL.md', first['message'])
        for name in ('b', 'c', 'd'):
            with self.assertRaises(ValueError):
                self.act('start', name, actor='author', resume=True)
        self.assertIn('regional-director/SKILL.md', self.submit('planner', 'c')['message'])
        self.assertEqual(self.act('start', 'legacy', actor='planner', resume=True)['target'], 'planner')
        self.assertIn('global-creative-director/SKILL.md', self.submit('lead', 'd')['message'])

    def test_fresh_observers_and_new_token_for_original_author(self):
        a = task('build/a', room='P01')
        a['review'] = dict(mode='blind', brief='observe', read=['build/a.txt'])
        self.init(a=a)
        (self.root / 'build').mkdir()
        job = self.act('start', actor='author')
        path = self.root / 'build/a.txt'
        path.write_text('v1')
        self.act('submit', token=job['token'], evidence='private')
        with self.assertRaises(ValueError):
            self.act('review', actor='author', resume=True)
        peer = self.act('review', actor='first')
        self.act('reject', token=peer['token'], finding='spoiler', impact='cost', retest='repeat')
        with self.assertRaises(ValueError):
            self.act('start', actor='first', resume=True)
        output = io.StringIO()
        argv = ['dispatch.py', '-b', self.board.name, 'start', 'a', 'author', '--resume']
        with patch.object(sys, 'argv', argv), contextlib.redirect_stdout(output):
            dispatch.main()
        retry = json.loads(output.getvalue())
        self.assertEqual(set(retry), {'message', 'target', 'token'})
        self.assertIn('spoiler', retry['message'])
        with self.assertRaises(ValueError):
            self.act('submit', token=retry['token'], evidence='unchanged')
        path.write_text('v2')
        with self.assertRaises(ValueError):
            self.act('submit', token=job['token'], evidence='late')
        self.act('submit', token=retry['token'], evidence='reworked')
        with self.assertRaises(ValueError):
            self.act('review', actor='first')
        message = self.act('review', actor='second')['message']
        for secret in ('spoiler', 'private', 'repeat', 'author', 'P01'):
            self.assertNotIn(secret, message)

    def test_expired_or_replaced_author_and_scope_changes(self):
        self.init(a=task('a', 'director', region='P'), b=task('b', 'director', region='P'),
                  c=task('c', 'director', scope='global'), d=task('d', 'art', region='P', scope='region'))
        self.submit()
        for name in ('c', 'd'):
            with self.assertRaises(ValueError):
                self.act('start', name, actor='author', resume=True)
        (self.root / 'a.txt').write_text('external change')
        with self.assertRaises(ValueError):
            self.act('start', 'b', actor='author', resume=True)
        self.act('reset', reason='stale')
        self.submit('new', text='new release')
        with self.assertRaises(ValueError):
            self.act('start', 'b', actor='author', resume=True)
        with patch.object(dispatch, 'select', return_value=[{'summary': 'changed'}]):
            with self.assertRaises(ValueError):
                self.act('start', 'b', actor='new', resume=True)

    def test_no_continuity_for_drafts_or_reviewers(self):
        self.init(a=task('a', 'art'), b=task('build/b', 'art', phase='ideation'),
                  c=task('c', 'art', phase='review'))
        self.submit()
        for name in ('b', 'c'):
            with self.assertRaises(ValueError):
                self.act('start', name, actor='author', resume=True)
        for role in ('level', 'quality', 'gameplay_review', 'art_review', 'challenge', 'composition'):
            with self.assertRaises(ValueError):
                self.init(a=task('a', role, scope='global'))

    def test_stale_prerequisite_expires_the_old_session(self):
        self.init(a=task('a', 'world'), b=task('b', 'region_director', room='P01', needs=['a']),
                  c=task('c', 'region_director', room='P02'))
        self.submit()
        review = self.act('review', actor='peer')
        self.act('approve', token=review['token'], evidence='verified')
        prior = self.submit('original', 'b')
        self.assertIn('区域 P', prior['message'])
        (self.root / 'a.txt').write_text('changed')
        self.assertEqual(self.act('status')['states']['b'], 'waiting')
        with self.assertRaises(ValueError):
            self.act('start', 'c', actor='original', resume=True)


if __name__ == '__main__':
    unittest.main()

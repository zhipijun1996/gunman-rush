"""Invariants at the scheduler boundary. CLI handoffs are covered separately."""
import json
from pathlib import Path
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import dispatch


def task(output, **overrides):
    return {'role': 'level', 'brief': 'own brief', 'free': 'choose layout',
            'accept': 'one observation', 'write': [output],
            'review': {'mode': 'peer', 'brief': 'reproduce'}, **overrides}


class DispatchTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name).resolve()
        self.enterContext(patch.object(dispatch, 'ROOT', self.root))
        self.board = self.root / 'board.json'
        self.plan = {'goal': 'private goal', 'tasks': {
            'source': task('source.txt'),
            'final': task('final.txt', needs=['source'], read=['source.txt']),
            'parallel': task('extra.txt', brief='secret sibling'),
        }}

    def act(self, command, id='source', **kwargs):
        return dispatch.run(SimpleNamespace(board='board.json', command=command, id=id, **kwargs))

    def init(self):
        path = self.root / 'plan.json'
        path.write_text(json.dumps(self.plan))
        return self.act('init', plan=path)

    def submit(self):
        creator = self.act('start', actor='maker')
        (self.root / 'source.txt').write_text('v1')
        self.act('submit', token=creator['token'], evidence='private author verdict')
        return self.act('review', actor='check')

    def test_roles_are_bounded(self):
        for change in (dict(role='unknown'), dict(role='ideation'), dict(role='blind'),
                       dict(skill='art-director'), dict(phase='ideation', role='art', read=['old.png']),
                       dict(phase='ideation', role='level', write=['build/level.json']),
                       dict(review=dict(mode='peer', role='director', brief='select'))):
            self.plan['tasks']['source'] = task('source.txt', **change)
            with self.subTest(change=change), self.assertRaises(ValueError):
                self.init()

    def test_reset_cannot_resubmit_existing_work(self):
        self.init()
        peer = self.submit()
        self.act('approve', token=peer['token'], evidence='checked')
        self.act('reset', reason='retry')
        packet = self.act('start', actor='replacement')
        with self.assertRaises(ValueError):
            self.act('submit', token=packet['token'], evidence='unchanged')

    def test_art_ideation_keeps_private_contract_for_peer_only(self):
        self.enterContext(patch.object(dispatch, 'select', return_value=[{'summary': 'secret knowledge'}]))
        art = 'build/secret_place/secret_draft.png'
        for room in (None, 'P06'):
            with self.subTest(room=room):
                self.board.unlink(missing_ok=True)
                (self.root / art).unlink(missing_ok=True)
                draft = task(art, role='art', phase='ideation', brief='secret brief',
                             accept='secret acceptance', rules=['secret rule'], free='secret choice',
                             review={'mode': 'peer', 'brief': 'secret review'})
                if room:
                    draft['room'] = room
                else:
                    draft['region'] = 'secret region'
                self.plan['tasks'] = {'secret_task': draft}
                self.init()
                job = self.act('start', 'secret_task', actor='secret_artist')
                self.assertEqual(job['fork_turns'], 'none')
                self.assertEqual(self.act('status')['active'], {'secret_task': job['task_name']})
                for private in ('secret', 'P06', '已确认摘要', 'private goal', 'build/'):
                    self.assertNotIn(private, dispatch.encode(job))
                for visible in ('art.md', 'art-director', '游戏身份', '调度者落盘', job['token']):
                    self.assertIn(visible, job['message'])
                body = json.loads(job['message'][job['message'].index('{'):])
                self.assertEqual('房间事实' in body, bool(room))
                if room:
                    self.assertNotIn('d005', dispatch.encode(body))
                    self.assertTrue(body['房间事实']['接口'])
                    self.assertTrue(body['房间事实']['视野'])
                (self.root / art).parent.mkdir(parents=True, exist_ok=True)
                (self.root / art).write_bytes(b'draft')
                self.act('submit', 'secret_task', token=job['token'], evidence='saved')
                peer = self.act('review', 'secret_task', actor='reader')
                for visible in (art, 'secret acceptance', 'secret rule', 'secret review'):
                    self.assertIn(visible, peer['message'])

    def test_new_art_round_uses_empty_paths_and_updates_consumers(self):
        art = 'build/page.png'
        self.plan['tasks']['source'] = task(art, role='art', phase='ideation')
        self.plan['tasks']['final']['read'] = [art]
        self.init()
        first = self.act('start', actor='maker')
        (self.root / 'build').mkdir()
        (self.root / art).write_bytes(b'old')
        self.act('submit', token=first['token'], evidence='look')
        peer = self.act('review', actor='reader')
        self.act('reject', token=peer['token'], finding='PRIOR', impact='bad', retest='read')
        packet = self.act('start', actor='artist2')
        self.assertNotIn('PRIOR', packet['message'])
        self.assertNotIn(art, packet['message'])
        new = 'build/artist2/page.png'
        self.assertNotIn(new, packet['message'])
        self.assertNotEqual(first['task_name'], packet['task_name'])
        self.assertEqual(dispatch.load(self.board)['plan']['tasks']['source']['write'], [new])
        self.assertEqual(dispatch.load(self.board)['plan']['tasks']['final']['read'], [new])
        self.assertTrue((self.root / art).exists())

    def test_room_scope_and_peer_isolation(self):
        self.plan['tasks']['source']['room'] = 'P06'
        self.init()
        p = self.act('start', actor='independent')
        self.assertEqual(p['fork_turns'], 'none')
        self.assertIn(p['token'], p['message'])
        self.assertIn('d005', p['message'])
        for private in ['secret sibling', 'private goal', 'entities', 'extra.txt', 'final.txt']:
            self.assertNotIn(private, p['message'])
        self.act('reset', reason='new worker')
        peer = self.submit()
        self.assertNotIn('private author verdict', peer['message'])
        self.assertNotIn('private goal', peer['message'])

    def test_dag_rejects_alias_unknown_collision_and_unordered_consumption(self):
        for changes in (dict(needs=['final']), dict(needs=['unknown']), dict(write=['final.txt']),
                        dict(read=['final.txt']), dict(read=['board.json']), dict(write=['./final.txt']),
                        dict(write=['../escape']), dict(write=['.git/config']), dict(write=['/tmp/foo']),
                        dict(review={'mode': 'blind', 'read': ['tools/code.py'], 'brief': 'observe'})):
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                self.plan['tasks']['source'] = task('source.txt', **changes)
                self.init()
            self.assertFalse(self.board.exists())

    def test_no_symlink_escape(self):
        (self.root / 'link').symlink_to(self.root.parent, target_is_directory=True)
        self.plan['tasks']['source'] = task('link/other')
        with self.assertRaises(ValueError):
            self.init()

    def test_split_keeps_contract_and_inherits_dependencies(self):
        self.init()
        path = self.root / 'parts.json'
        path.write_text(json.dumps({'design': task('idea.md'), 'study': task('scale.md')}))
        view = self.act('split', 'final', fragment=path)
        self.assertEqual(view['states']['design'], 'waiting')
        self.assertEqual(view['states']['study'], 'waiting')
        review = self.submit()
        result = self.act('approve', token=review['token'], evidence='read v1')
        self.assertCountEqual(result['next'], ['start parallel', 'start study', 'start design'])
        self.assertEqual(result['states']['final'], 'waiting')
        plan = dispatch.load(self.board)['plan']['tasks']
        self.assertEqual(plan['final']['accept'], 'one observation')
        self.assertCountEqual(plan['final']['read'], ['source.txt', 'idea.md', 'scale.md'])
        with self.assertRaises(ValueError):
            self.act('split', fragment=path)

    def test_reset_invalidates_descendants_only_and_prevents_stale_submit(self):
        self.init()
        review = self.submit()
        self.act('approve', token=review['token'], evidence='checked')
        self.act('start', 'parallel', actor='separate')
        token = self.act('start', 'final', actor='writer')['token']
        (self.root / 'source.txt').write_text('v2')
        view = self.act('status')
        self.assertEqual(view['states']['source'], 'stale')
        self.assertEqual(view['states']['final'], 'waiting')
        self.assertFalse(view['integrated'])
        with self.assertRaises(ValueError):
            self.act('submit', 'final', token=token, evidence='stale')
        blocked = self.act('block', reason='missing asset')
        self.assertEqual(blocked['blocked'], {'source': 'missing asset'})
        view = self.act('reset', reason='recovered')
        self.assertEqual(view['active'], {'parallel': 'separate'})
        self.assertIn('start source', view['next'])

    def test_review_covers_output_and_visible_material(self):
        for path in ['source.txt', 'reference.png']:
            with self.subTest(path=path):
                self.board.unlink(missing_ok=True)
                (self.root / 'source.txt').unlink(missing_ok=True)
                (self.root / 'reference.png').write_bytes(b'old')
                self.plan['tasks']['source']['review']['read'] = ['reference.png']
                self.init()
                review = self.submit()
                (self.root / path).write_bytes(b'changed')
                with self.assertRaises(ValueError):
                    self.act('approve', token=review['token'], evidence='old')
                self.assertEqual(self.act('status')['states']['source'], 'stale')

    def test_rework_needs_fresh_output_and_recovery_keeps_finding(self):
        self.init()
        review = self.submit()
        self.act('reject', token=review['token'], finding='line one', impact='spoiler', retest='reread')
        self.act('start', actor='repair')
        self.act('reset', reason='interrupted')
        new = self.act('start', actor='repair2')
        self.assertIn('line one', new['message'])
        with self.assertRaises(ValueError):
            self.act('submit', token=new['token'], evidence='no change')

    def test_cannot_submit_existing_work_or_review_separate_stale_recording(self):
        self.plan['tasks']['source']['review'] = dict(mode='blind', brief='watch', read=['build/old.mp4'])
        with self.assertRaises(ValueError):
            self.init()
        self.plan['tasks']['source'] = task('source.txt')
        (self.root / 'source.txt').write_text('pre-existing')
        self.init()
        token = self.act('start', actor='first')['token']
        with self.assertRaises(ValueError):
            self.act('submit', token=token, evidence='reused old version')

    def test_downstream_rejection_survives_upstream_rework(self):
        self.init()
        review = self.submit()
        self.act('approve', token=review['token'], evidence='read')
        token = self.act('start', 'final', actor='editor')['token']
        (self.root / 'final.txt').write_text('bad')
        self.act('submit', 'final', token=token, evidence='checked')
        token = self.act('review', 'final', actor='qa')['token']
        self.act('reject', 'final', token=token, finding='spoiler', impact='bias', retest='inspect line 2')
        self.act('reset', reason='upstream change')
        token = self.act('start', actor='editor2')['token']
        (self.root / 'source.txt').write_text('updated')
        self.act('submit', token=token, evidence='verified')
        token = self.act('review', actor='qa2')['token']
        self.act('approve', token=token, evidence='verified')
        work = self.act('start', 'final', actor='editor3')
        self.assertIn('spoiler', work['message'])
        with self.assertRaises(ValueError):
            self.act('submit', 'final', token=work['token'], evidence='unmodified')
        (self.root / 'final.txt').write_text('fixed')
        self.act('submit', 'final', token=work['token'], evidence='fixed')
        packet = self.act('review', 'final', actor='qa3')
        self.assertIn('inspect line 2', packet['message'])

    def test_earlier_rejected_output_cannot_be_recycled(self):
        self.init()
        review = self.submit()
        for index in (1, 2):
            self.assertIn(review['token'], review['message'])
            self.act('reject', token=review['token'], finding=f'issue {index}', impact='bias', retest='read')
            job = self.act('start', actor=f'repair_{index}')
            self.assertIn('issue 1', job['message'])
            if index == 1:
                (self.root / 'source.txt').write_text('v2')
                self.act('submit', token=job['token'], evidence='current')
                review = self.act('review', actor='review_2')
        (self.root / 'source.txt').write_text('v1')
        with self.assertRaises(ValueError):
            self.act('submit', token=job['token'], evidence='recycled')

    def test_missing_evidence_and_duplicate_delivery_cannot_overwrite(self):
        self.init()
        token = self.act('start', actor='first')['token']
        with self.assertRaises(ValueError):
            self.act('submit', token=token, evidence='file absent')
        (self.root / 'source.txt').write_text('ready')
        with self.assertRaises(ValueError):
            self.act('submit', token=token, evidence=' ')
        self.act('submit', token=token, evidence='checked contents')
        before = self.board.read_bytes()
        with self.assertRaises(ValueError):
            self.act('submit', token=token, evidence='already completed')
        self.assertEqual(self.board.read_bytes(), before)

    def test_discovery_uses_workline_only_and_selects_no_ambiguous_board(self):
        args = SimpleNamespace(command='status', board=None)
        self.assertEqual(dispatch.run(args)['boards'], [])
        self.init()
        for n in ('left', 'right'):
            path = self.root / dispatch.WORK / n / 'dispatch.json'
            path.parent.mkdir(parents=True)
            path.write_bytes(self.board.read_bytes())
            if n == 'left':
                self.assertEqual(dispatch.run(args)['goal'], self.plan['goal'])
        args.board = None
        self.assertEqual(len(dispatch.run(args)['boards']), 2)


if __name__ == '__main__':
    unittest.main()

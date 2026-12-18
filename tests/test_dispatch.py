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
import work_spatial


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
        self.enterContext(patch.object(work_spatial, 'ROOT', self.root))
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

    def test_unbound_plains_jobs_do_not_receive_archived_solutions(self):
        from m8 import region as plains
        with patch.object(plains, 'dataset', side_effect=AssertionError('unbound')):
            for role in ('region_director', 'director', 'level', 'story', 'world', 'encounter', 'art'):
                t = task('source.txt', role=role, region='P', read=[], rules=[])
                info = dispatch.inputs(t)
                text = dispatch.packet(t, info)
                self.assertNotIn('区域交接', text)
                self.assertIn('失序之钟', text)
                for old in ('晾草架', '三座斜行', '画风未定', '跨区货闸'):
                    self.assertNotIn(old, text)

    def test_opt_in_region_summary_is_versioned_and_never_sent_to_peer(self):
        from m8 import region as plains
        self.plan['tasks']['source'] = task('source.txt', role='region_director', region='P', m8=True,
                                             review=dict(role='region_review', mode='peer', brief='核路线'))
        self.init()
        data = dict(rooms=[dict(id='P11', type='旧版房型', purpose='目的')],
                    record=dict(version='v1', decision=None, style='base', continuity=[]),
                    direction=dict(identity='区域提议', questions=['待定取舍'], routes=[]))
        with patch.object(plains, 'dataset', return_value=data), patch.object(plains, 'world', return_value={}), \
                patch.object(plains, 'validate', return_value='version_1') as validate:
            job = self.act('start', actor='planner')
            self.assertIn('旧版房型', job['message'])
            self.assertIn('待用户审阅', job['message'])
            (self.root / 'source.txt').write_text('v1')
            self.act('submit', token=job['token'], evidence='evidence')
            review = self.act('review', actor='reviewer')
            for secret in ('区域交接', '待定取舍', '旧版房型', '区域提议'):
                self.assertNotIn(secret, review['message'])
            validate.return_value = 'version_2'
            self.assertEqual(self.act('status')['states']['source'], 'stale')
            with self.assertRaises(ValueError):
                self.act('approve', token=review['token'], evidence='outdated')
            self.act('reset', reason='new version')
            data['rooms'][0]['type'] = '新版房型'
            updated = self.act('start', actor='new')['message']
            self.assertNotIn('旧版房型', updated)
            self.assertIn('新版房型', updated)

    def test_real_regional_reviewer_gets_only_baseline_until_reveal(self):
        self.plan['tasks']['source'] = task('source.txt', role='region_director',region='P',m8=True,
                                             review=dict(role='region_review',mode='peer',brief='核路线'))
        self.init()
        initial = self.submit()
        self.assertIn('锁包事实',initial['message'])
        self.assertIn('P09 侧首开',initial['message'])
        for private in ('当初够不到','直行或折回相伴','核路线','source.txt','区域对照','private author verdict'):
            self.assertNotIn(private,initial['message'])
        revealed = self.act('reveal',token=initial['token'],evidence='核对逆向开通条件')
        self.assertIn('区域对照',revealed['message'])
        self.assertIn('condition',revealed['message'])
        self.assertIn('核路线',revealed['message'])
        self.assertNotIn('plains_herd/art.md',revealed['message'])

    def test_m8_room_waits_for_current_approval_and_rejects_spoilers(self):
        from m8 import region as plains
        data = dict(rooms=[dict(id='P11')], record=dict(version='v1', decision=None),
                    direction=dict(lead='提议正文'))
        with patch.object(plains, 'dataset', return_value=data), patch.object(plains, 'world', return_value={}), \
                patch.object(plains, 'validate', return_value='version_1') as validate, \
                patch('work_room.room_facts', return_value={'plan': {'region': 'P'}}):
            for role in ('director', 'enemy', 'engineer'):
                t = task('source.txt', role=role, room='P11', m8=True, read=[], rules=[])
                info = dispatch.inputs(t)
                body = dispatch.packet(t, info)
                self.assertIn('待用户审阅', body)
                self.assertNotIn('提议正文', body)
                self.assertFalse(info['m8']['construction'])
            validate.side_effect = ValueError('版本失效')
            with self.assertRaisesRegex(ValueError, '版本失效'):
                dispatch.inputs(t)
        for extra in (dict(role='art', phase='ideation', room='P11'), dict(role='region_director', region='R'),
                      dict(role='region_director', region='P', phase='review'), dict(role='director', region='F')):
            self.plan['tasks']['source'] = task('build/a.txt', m8=True, **extra)
            with self.subTest(extra=extra), self.assertRaises(ValueError):
                self.init()

    def test_documented_capture_delivery_handoff(self):
        # Run the actual example with temporary byte fixtures, no game or network.
        doc = Path(__file__).resolve().parents[1] / 'docs/project/dispatch.md'
        section = doc.read_text().split('## 派工与恢复', 1)[1]
        self.plan = json.loads(section.split('```json', 1)[1].split('```', 1)[0])
        folder = self.root / 'build/r1'
        folder.mkdir(parents=True)
        source, film = folder / 'room.zip', folder / 'media.zip'
        source.write_bytes(b'build-1')
        self.init()

        def start(job, actor, skill):
            packet = self.act('start', job, actor=actor)
            self.assertEqual(packet['fork_turns'], 'none')
            body = json.loads(packet['message'][packet['message'].index('{'):])
            self.assertEqual(body['只读入口'], dispatch.route('integration', skill)['read'])
            self.assertEqual(body['仅可写入'], self.plan['tasks'][job]['write'])
            return packet['token']

        token = start('capture', 'filmer', 'review-capture')
        film.write_bytes(b'bad timecode')
        self.act('submit', 'capture', token=token, evidence='private notes')
        with self.assertRaises(ValueError):
            self.act('review', 'capture', actor='filmer')
        check = self.act('review', 'capture', actor='peer')
        self.assertEqual(check['fork_turns'], 'none')
        self.assertIn('game-quality-gate', check['message'])
        self.assertNotIn('private notes', check['message'])
        self.act('reject', 'capture', token=check['token'], finding='cut', impact='gap', retest='replay')
        with self.assertRaises(ValueError):
            self.act('start', 'delivery', actor='editor')
        new = start('capture', 'retake', 'review-capture')
        with self.assertRaises(ValueError):
            self.act('submit', 'capture', token=new, evidence='same rejected recording')
        film.write_bytes(b'complete')
        self.act('submit', 'capture', token=new, evidence='take 2')
        peer = self.act('review', 'capture', actor='second_peer')
        with self.assertRaises(ValueError):
            self.act('approve', 'capture', token=check['token'], evidence='old')
        self.act('approve', 'capture', token=peer['token'], evidence='verified')
        for actor in ('retake', 'second_peer'):
            with self.assertRaises(ValueError):
                self.act('start', 'delivery', actor=actor)
        editor = start('delivery', 'editor', 'review-delivery')
        (folder / 'review.zip').write_bytes(b'page')
        for path in (source, film):
            with self.subTest(path=path):
                before = path.read_bytes()
                path.write_bytes(b'changed')
                states = self.act('status')['states']
                self.assertEqual(states, {'capture': 'stale', 'delivery': 'waiting'})
                with self.assertRaises(ValueError):
                    self.act('submit', 'delivery', token=editor, evidence='stale')
                path.write_bytes(before)
        self.act('reset', 'capture', reason='new build')
        with self.assertRaises(ValueError):
            self.act('submit', 'delivery', token=editor, evidence='obsolete')

    def test_reset_cannot_resubmit_existing_work(self):
        self.init()
        peer = self.submit()
        self.act('approve', token=peer['token'], evidence='checked')
        self.act('reset', reason='retry')
        packet = self.act('start', actor='replacement')
        with self.assertRaises(ValueError):
            self.act('submit', token=packet['token'], evidence='unchanged')

    def test_art_ideation_keeps_private_contract_for_peer_only(self):
        from work_room import scale_facts
        scale = scale_facts()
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
                    self.assertEqual(body['画面尺寸'], scale['viewport'])
                    self.assertNotIn('d005', dispatch.encode(body))
                    self.assertTrue(body['房间事实']['接口'])
                    self.assertTrue(body['房间事实']['视野'])
                else:
                    dimensions = {'画面尺寸（像素）': 'viewport', '视野尺寸（世界单位）': 'view_world',
                                  '角色碰撞占位（世界单位，非成图尺寸）': 'collision'}
                    self.assertEqual(set(body), {'只读入口', '建议上下文预算', '游戏身份', '任务', '交付', *dimensions})
                    for label, key in dimensions.items():
                        self.assertEqual(body[label], scale[key])
                        self.assertEqual(len(body[label]), 2)
                        self.assertTrue(all(n > 0 for n in body[label]))
                (self.root / art).parent.mkdir(parents=True, exist_ok=True)
                (self.root / art).write_bytes(b'draft')
                self.act('submit', 'secret_task', token=job['token'], evidence='saved')
                peer = self.act('review', 'secret_task', actor='reader')
                self.assertNotIn('secret', peer['message'])
                reveal = self.act('reveal', 'secret_task', token=peer['token'], evidence='first impression')
                self.assertEqual(reveal['target'], peer['task_name'])
                for visible in (art, 'secret acceptance', 'secret rule', 'secret review'):
                    self.assertIn(visible, reveal['message'])
                with self.assertRaises(ValueError):
                    self.act('reveal', 'secret_task', token=peer['token'], evidence='replacement')

    def test_art_ideation_fingerprints_only_visible_scale_without_room(self):
        scale = dict(viewport=[900, 600], view_world=[600, 400], collision=[20, 30],
                     movement={'secret': 1})
        self.enterContext(patch('work_room.scale_facts', return_value=scale))
        self.plan['tasks'] = {'source': task('build/page.png', role='art', phase='ideation')}
        self.init()
        job = self.act('start', actor='artist')
        self.assertNotIn('secret', job['message'])
        scale['movement']['secret'] += 1
        self.assertEqual(self.act('status')['states']['source'], 'working')
        for key in ('viewport', 'view_world', 'collision'):
            with self.subTest(key=key), patch.dict(scale, {key: [1, 2]}):
                self.assertEqual(self.act('status')['states']['source'], 'stale')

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

    def test_group_files_cannot_bypass_selection(self):
        root = self.root / 'build/group'
        (root / 'private').mkdir(parents=True)
        for filename in ('revision.md', 'private/02.json', 'selected.json'):
            (root / filename).write_text('draft')
        for state in ({'format': 'concept', 'room': 'P06', 'codes': {}},
                      {'room': 'P06', 'facts': 'digest', 'codes': {}}):
            dispatch.save(root / 'group.json', state)
            for filename in ('revision.md', 'private/02.json', 'group.json', 'selected.json'):
                for field in ('read', 'review.read', 'write'):
                    with self.subTest(filename=filename, field=field, state=state):
                        self.board.unlink(missing_ok=True)
                        source = task('source.txt')
                        owner = source['review'] if field == 'review.read' else source
                        owner['write' if field == 'write' else 'read'] = [f'build/group/{filename}']
                        self.plan['tasks'] = {'source': source}
                        self.init()
                        with self.assertRaisesRegex(ValueError, 'selection'):
                            self.act('start', actor='maker')

    def test_unrelated_group_files_remain_readable(self):
        dispatch.save(self.root / 'ordinary/group.json', {'codes': ['a', 'b']})
        (self.root / 'ordinary/revision.md').write_text('notes')
        self.plan['tasks']['source']['read'] = ['ordinary/group.json']
        self.plan['tasks']['source']['review']['read'] = ['ordinary/revision.md']
        self.init()
        self.assertIn('ordinary/revision.md', self.submit()['message'])

    def test_signed_selection_delivery_and_damaged_group_recovery(self):
        from work_selection import digest
        facts = {'plan': {'region': 'test'}}
        self.enterContext(patch('work_room.room_facts', return_value=facts))
        self.enterContext(patch('work_selection.room_facts', return_value=facts))
        winner = {'draft': 1}
        manifest = 'build/group/group.json'
        state = dict(room='P06', facts=digest(facts), choice='01', round='selected',
                     reason='fit', observation='seen',
                     codes={f'0{i}': digest({'draft': i}) for i in range(1, 5)})
        dispatch.save(self.root / 'build/group/selected.json', winner)
        self.plan['tasks']['source'].update(room='P06', selection=manifest)
        self.init()
        for i, broken in enumerate(({}, {'codes': None})):
            with self.subTest(broken=broken):
                dispatch.save(self.root / manifest, state)
                message = self.act('start', actor=f'worker{i}')['message']
                self.assertIn('build/group/selected.json', message)
                self.assertNotIn('group.json', message)
                dispatch.save(self.root / manifest, broken)
                self.assertEqual(self.act('status')['states']['source'], 'stale')
                self.assertEqual(self.act('reset', reason='broken')['states']['source'], 'ready')

    def test_room_cannot_claim_release_by_phase_or_dependency(self):
        archive = 'build/renamed.txt'
        (self.root / 'build').mkdir()
        (self.root / archive).write_text('private draft')
        for phase in ('production', 'resume', 'merge', 'review'):
            with self.subTest(phase=phase):
                self.board.unlink(missing_ok=True)
                self.plan['tasks'] = {
                    'source': task('source.txt'),
                    'copy': task('new.txt', room='P11', role='director', phase=phase, read=[archive]),
                    'alias': task('alias.txt', room='P11', role='level', phase=phase,
                                  needs=['source'], read=['source.txt']),
                    'reward': task('hint.txt', room='P11', role='art', phase=phase, rewards=True)}
                (self.root / 'source.txt').unlink(missing_ok=True)
                self.init()
                peer = self.submit()
                self.act('approve', token=peer['token'], evidence='ok')
                for name in ('copy', 'alias', 'reward'):
                    with self.assertRaisesRegex(ValueError, '匿名入口'):
                        self.act('start', name, actor='reader')
        for path in ('docs/project/worklines/plains_m8/candidates-84.zip', 'tools/m8/data/rooms.json',
                     'tools/m8/data/inventory.json', 'production/rooms/world/P11.json'):
            with self.assertRaisesRegex(ValueError, '不可直接投递'):
                dispatch.inputs(task('old.txt', read=[path]))

    def test_same_role_does_not_resume_after_exposure(self):
        self.enterContext(patch('work_room.room_facts', return_value=dict(plan={'region': 'P'})))
        self.plan['tasks'] = {'source': task('source.txt', role='art'),
                              'later': task('later.txt', role='art', room='P11')}
        self.init()
        first = self.act('start', actor='artist')
        (self.root / 'source.txt').write_text('prior material')
        self.act('submit', token=first['token'], evidence='worked on prior case')
        with self.assertRaisesRegex(ValueError, '新开'):
            self.act('start', 'later', actor='artist', resume=True)
        self.assertEqual(self.act('start', 'later', actor='fresh')['fork_turns'], 'none')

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

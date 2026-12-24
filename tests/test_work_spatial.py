"""Anonymous graphics, advisor separation and creative evidence integrity."""
from pathlib import Path
import unittest

import test_dispatch_selection as fixture
import dispatch
import work_grey_gate as grey
import work_spatial as spatial


class SpatialReview(unittest.TestCase):
    def setUp(self):
        self.base = fixture.RoomSelection()
        self.addCleanup(self.base.doCleanups)
        self.base.setUp()
        self.group = self.base.group
        self.paths = self.base.concepts()
        for i, p in enumerate(self.paths + [self.base.draft]):
            Path(p).with_suffix('.svg').write_text(
                f'<svg xmlns="{spatial.NS}" viewBox="0 0 10 10"><circle r="{i+1}"/></svg>')
        self.contract = self.base.root / 'visit.json'
        dispatch.save(self.contract, dict(entry='d005', goal='d006', abilities=[]))

    def cmd(self, *args):
        return spatial.run(spatial.parser().parse_args([str(self.group), *map(str, args)]))

    def freeze(self):
        self.cmd('freeze', 'P06', *self.paths, '--contract', self.contract)

    def file(self, name, data=None):
        path = self.base.root / name
        path.write_bytes(data if data is not None else name.encode())
        return path

    def advise(self):
        self.freeze()
        self.base.observe()
        self.cmd('expose')
        self.cmd('advise', self.file('first.md'), self.file('second.md'))
        self.base.distill()

    def test_initial_reader_keeps_review_private_and_does_not_select(self):
        from work_draft_reader import export
        self.freeze()
        root = Path(self.group)
        output = self.base.root / 'reader'
        before = {f: f.read_bytes() for f in root.rglob('*') if f.is_file()}
        status = export(str(root), str(output))
        self.assertEqual(status['stage'], 'outline')
        self.assertEqual({f: f.read_bytes() for f in root.rglob('*') if f.is_file()}, before)
        self.assertEqual({str(f.relative_to(output)) for f in output.rglob('*') if f.is_file()},
                         {f'{part}/{code}.{suffix}' for code in status['codes']
                          for part, suffix in [('outline', 'svg'), ('outline', 'md'), ('details', 'md')]})
        with self.assertRaises(ValueError):
            export(str(root), str(output))
        self.base.observe()
        with self.assertRaises(ValueError):
            export(str(root), str(self.base.root / 'next'))

    def test_director_sees_only_the_checked_round_and_revealed_layers(self):
        from work_ideation import ideation
        visit = dict(dispatch.load(self.contract), history=['recoil'], stage='早期')
        dispatch.save(self.contract, visit)
        self.freeze()
        _, author, _ = ideation('P06', visit)
        packet = self.cmd('focus', 'director')
        self.assertEqual(set(packet), {'首访', '空间与动作', '只读入口', '问题', '候选'})
        self.assertEqual(packet['首访'], {k: author['首访'][k] for k in ('从口', '已有额外能力')})
        self.assertEqual(packet['空间与动作'], author['空间与动作'])
        self.assertEqual(packet['只读入口'], spatial.route('director')['read'])
        material = str(packet) + ''.join((dispatch.ROOT / p).read_text() for p in packet['只读入口'])
        for secret in ('P06', 'd005', '风铃平原', '坡腰回升', 'group.json', 'work_mission.py',
                       'room_queue.md', '此前可能经历', '沿用邻房', 'build/', 'windchime_plains', 'FIRST_VIEW'):
            self.assertNotIn(secret, material)
        self.assertEqual(set(packet['候选']), {'01', '02', '03', '04'})
        for code, row in packet['候选'].items():
            self.assertEqual(row, {key: (self.group / 'outline' / f'{code}.{ext}').read_text()
                                   for key, ext in [('outline', 'md'), ('svg', 'svg')]})
        self.base.observe()
        revealed = self.cmd('focus', 'director')
        self.assertNotIn('FIRST_VIEW', str(revealed))
        for key in ('首访', '进程', '硬职责', '空间与动作'):
            self.assertEqual(revealed[key], author[key])
        for code, row in revealed['候选'].items():
            details = (self.group / 'details' / f'{code}.md').read_text()
            self.assertEqual(row, dict(packet['候选'][code], details=details))

    def test_director_and_reveal_reject_changed_drawings(self):
        self.freeze()
        (self.group / 'outline' / '01.svg').write_text('<svg/>')
        with self.assertRaises(ValueError):
            self.cmd('focus', 'director')
        with self.assertRaises(ValueError):
            self.base.observe()
        self.assertFalse((self.group / 'details').exists())

    def test_reject_room_identifiers_and_quoted_source_before_exposure(self):
        from work_room import World
        path = Path(self.paths[0])
        original = path.read_text()
        world = World()
        for text in ('P０６', 'd005', world.rooms['P07']['name'], world.rooms['P06']['details'][0]):
            path.write_text(original + text)
            with self.subTest(text=text), self.assertRaises(ValueError):
                self.freeze()
            self.assertFalse((self.group / 'outline').exists())
        path.write_text(original + '玩家自己转动风车，两侧草丛渐次倒伏。')
        self.freeze()
        self.base.observe()
        with self.assertRaises(ValueError):
            self.base.distill(brief='沿用坡腰回升的做法？')
        self.assertFalse((self.group / 'author.md').exists())

    def test_static_subset(self):
        path = Path(self.paths[0]).with_suffix('.svg')
        original = path.read_text()
        for fragment in ['<script/>', '<text>name</text>', '<!--name-->', '<style/>', '<use/>',
                         '<g id="author"/>', '<circle onload="alert()"/>', '<rect fill="url(#x)"/>']:
            path.write_text(original.replace('</svg>', fragment + '</svg>'))
            with self.assertRaises(ValueError):
                self.freeze()
        path.write_text(Path(self.paths[1]).with_suffix('.svg').read_text())
        with self.assertRaises(ValueError):
            self.freeze()

    def test_anonymous_pairs(self):
        self.freeze()
        with self.assertRaises(ValueError):
            self.cmd('expose')
        with self.assertRaisesRegex(ValueError, '选稿'):
            self.cmd('focus', 'enemy')
        self.base.observe()
        self.cmd('expose')
        for role in ('composition', 'challenge'):
            folder = self.group / role
            self.assertEqual(len(list(folder.iterdir())), 9)
            self.assertEqual('首访' in dispatch.load(folder / 'facts.json'), role == 'challenge')
            for p in folder.glob('*.md'):
                text = p.read_text()
                self.assertEqual('首访' in text, role == 'challenge')
                i = int(text.splitlines()[0].strip()[-2:])
                self.assertIn(f'r="{i+1}"', p.with_suffix('.svg').read_text())
        (self.group / 'composition' / 'answer.md').write_text('leak')
        with self.assertRaises(ValueError):
            self.cmd('status')

    def test_old_selection_cannot_bypass(self):
        self.freeze()
        self.base.observe()
        self.base.distill()
        self.base.rework()
        self.base.decide()
        with self.assertRaises(ValueError):
            self.cmd('layout', self.file('plan'), self.file('feasibility'))

    def build(self, name, route=None, queue=None):
        return self.cmd('build', name, self.file(name),
                        self.file(name+'.webm', b'\x1aE\xdf\xa3'+name.encode()),
                        self.file(name+'.png', b'\x89PNG\r\n\x1a\n'+name.encode()),
                        *(['--route', *route] if route else []), *(['--queue', queue] if queue else []))

    def production_row(self, version):
        scope = grey.run(grey.parser().parse_args([str(self.group), 'status']))['interfaces']
        name = version['version']
        video = str(self.base.root / (name + '.webm'))
        trace = str(self.file(name + '-seams.csv'))

        def run(key):
            return dict(segment=key, video=video, trace=trace, passage=key+'通行', offset=key+'偏轴',
                        landing=key+'落脚', readability=key+'轮廓')

        return dict(fingerprint=version['fingerprint'], reviewer='art_review', verdict='pass', basis='realtime',
                    art=dict(segment='整程', video=video, silhouette='踏面', depth='前后景', motion='运动', feedback='读招'),
                    pending=scope['pending'], seams={edge: dict(out=run(edge+'去'), back=run(edge+'回'))
                                                    for edge in scope['connected']})

    def pass_production(self, version):
        path = self.base.root / (version['version'] + '-production.json')
        dispatch.save(path, self.production_row(version))
        return grey.run(grey.parser().parse_args([str(self.group), 'production', str(path)]))

    def pass_duties(self, version):
        name = version['version']

        def record(action, **fields):
            path = self.base.root / f'{name}-{action}.json'
            dispatch.save(path, dict(fingerprint=version['fingerprint'], **fields))
            return grey.run(grey.parser().parse_args([str(self.group), action, str(path)]))

        result = record('submit', creators=['author'], traces=[str(self.file(name+'.csv'))],
                        cast=[dict(name='地形', behavior='折返', source=str(self.file(name+'.gd')))])
        checks = {key: dict(segment='折返', notes='观察'+key, evidence=str(self.base.root / (name+'.webm')))
                  for key in result['duties']}
        record('review', reviewer='duty', basis='play', checks=checks, verdict='pass')

    def report(self, version, role, verdict='pass', reviewer=None, basis='realtime', segment='过缝后到出口',
               coverage=None):
        name = reviewer or role
        path = self.base.root / (version['version']+name+'.json')
        row = dict(fingerprint=version['fingerprint'], reviewer=name, notes='检查'+name)
        if coverage is not None:
            row['coverage'] = coverage
        if role != 'first':
            row.update(role=role, verdict=verdict)
        if role != 'director':
            row.update(basis=basis)
            if role != 'first':
                row['segment'] = segment
        # Never alter the previously sealed record when testing duplicate identities.
        if path.exists():
            path = self.base.root / ('attempt-' + path.name)
        dispatch.save(path, row)
        return self.cmd('first' if role == 'first' else 'review', path)

    def solo(self, counter=False, route=None):
        contract = dispatch.load(self.contract)
        dispatch.save(self.contract, dict(contract, mission=dict(primary='connector')))
        args = ['freeze', 'P06', self.paths[0], '--contract', self.contract]
        if counter:
            args.append('--counter')
        self.assertEqual(self.cmd(*args)['mode'], 'solo')
        with self.assertRaises(ValueError):
            self.cmd('select', '过早')
        self.base.observe()
        self.cmd('select', '保留经过的节奏，试走转角可见性')
        self.cmd('layout', self.file('plan'), self.file('feasibility'))
        return self.build('one', route)

    def test_enemy_focus_is_optional_and_bound_to_current_first_observation(self):
        v = self.solo()
        self.assertIn('.agents/skills/enemy-creator/SKILL.md', self.cmd('focus', 'enemy')['只读入口'])

        def questions():
            return self.cmd('focus', 'gameplay_review', '--enemy')

        with self.assertRaisesRegex(ValueError, '首遇'):
            questions()
        self.assertNotIn('构建指纹', self.cmd('focus', 'art_review'))
        self.report(v, 'first', reviewer='hidden_first')
        for role in ('art_review', 'gameplay_review', 'quality'):
            focus = self.cmd('focus', role)
            self.assertEqual(focus['构建指纹'], v['fingerprint'])
            self.assertNotIn('hidden_first', str(focus))
        for role in ('blind', 'enemy', 'art_review'):
            with self.assertRaises(ValueError):
                self.cmd('focus', role, '--enemy')
        packet = questions()
        self.assertIn('.agents/skills/gameplay-reviewer/SKILL.md', packet['只读入口'])
        self.assertEqual(packet['构建指纹'], v['fingerprint'])
        self.assertNotIn('hidden_first', str(packet))
        self.assertNotIn('怪物复核', self.cmd('focus', 'gameplay_review'))
        for prompt in ('观察', '主动利用', '反馈'):
            self.assertIn(prompt, packet['怪物复核'])
        self.assertEqual(self.report(v, 'gameplay_review', 'rework')['creative'], 'rework')
        v2 = self.build('two')
        with self.assertRaisesRegex(ValueError, '首遇'):
            questions()
        self.assertNotIn('构建指纹', self.cmd('focus', 'gameplay_review'))
        self.report(v2, 'first', reviewer='fresh')
        self.assertEqual(questions()['构建指纹'], v2['fingerprint'])

    def test_short_route_keeps_review(self):
        v = self.solo()
        task = self.base.task()
        packet = dispatch.packet(task, dispatch.inputs(task))
        self.assertIn('outline/01.svg', packet)
        self.assertIn('房间意图', packet)
        self.assertNotIn('FIRST_VIEW', packet)
        self.assertNotIn('私有', packet)
        with self.assertRaises(ValueError):
            self.report(v, 'art_review')
        self.report(v, 'first', basis='frames')
        with self.assertRaises(ValueError):
            self.report(v, 'first', reviewer='FIRST')
        with self.assertRaises(ValueError):
            self.report(v, 'gameplay_review', reviewer='First')
        with self.assertRaises(ValueError):
            self.report(v, 'gameplay_review', segment='')
        self.report(v, 'gameplay_review', basis='frames')
        with self.assertRaises(ValueError):
            self.report(v, 'first', reviewer='late')
        self.report(v, 'art_review', basis='frames')
        with self.assertRaises(ValueError):
            self.report(v, 'director')
        self.assertFalse(self.cmd('status')['live'])
        self.report(v, 'gameplay_review', reviewer='fresh', basis='play')
        self.pass_duties(v)
        self.pass_production(v)
        final = self.report(v, 'director')
        self.assertEqual(final['creative'], 'pass')
        self.assertTrue(final['live'])
        self.assertIsNone(final['route'])
        self.assertFalse(final['coverage']['full'])
        old = dispatch.load(self.group / 'spatial.json')['builds'][-1]['earlier'][0]
        Path(old['source']).write_text('changed')
        with self.assertRaises(ValueError):
            self.cmd('status')

    def test_missing_spatial_record_cannot_downgrade_selection(self):
        self.solo()
        (self.group / 'spatial.json').unlink()
        with self.assertRaises(ValueError):
            dispatch.inputs(self.base.task())

    def test_counter_must_see_the_journey(self):
        v = self.solo(counter=True)
        self.report(v, 'first')
        self.report(v, 'gameplay_review')
        self.report(v, 'art_review')
        self.report(v, 'quality', basis='frames')
        with self.assertRaises(ValueError):
            self.report(v, 'director')
        self.report(v, 'quality', reviewer='counter-fresh')
        self.pass_duties(v)
        self.pass_production(v)
        self.assertEqual(self.report(v, 'director')['creative'], 'pass')

    def test_counter_route_supplement_keeps_partial_and_requires_continuity(self):
        route = ['底口', '巢', '底口']
        v = self.solo(counter=True, route=route)
        full = dict(route=route, start_frame=11, end_frame=910, continuous_frames=900)
        self.assertEqual(v['route'], route)
        self.report(v, 'first')
        self.report(v, 'art_review', basis='frames')
        self.report(v, 'gameplay_review', coverage=full)
        self.report(v, 'quality', basis='play', segment='只走到左井')
        status = self.cmd('status')
        self.assertFalse(status['live'])
        self.assertEqual(status['coverage']['partial'][0]['segment'], '只走到左井')
        self.assertEqual(status['coverage']['frames'][0]['role'], 'art_review')
        with self.assertRaises(ValueError):
            self.report(v, 'director')
        for basis, claim in [
            ('frames', full), ('play', None), ('play', dict(full, route=route[:-1])),
            ('realtime', dict(full, end_frame=12, continuous_frames=2)),
            ('play', dict(full, continuous_frames=2)), ('play', dict(full, start_frame=True)),
        ]:
            with self.subTest(basis=basis, claim=claim), self.assertRaises(ValueError):
                self.report(v, 'quality', reviewer='retry', basis=basis, coverage=claim)
        with self.assertRaises(ValueError):
            self.report(v, 'quality', reviewer='Quality', coverage=full)
        self.report(v, 'quality', reviewer='new', segment='底口至巢再回底口', coverage=full)
        self.pass_duties(v)
        self.pass_production(v)
        result = self.report(v, 'director')
        self.assertEqual(result['creative'], 'pass')
        self.assertTrue(result['live'])
        self.assertEqual(result['coverage']['partial'], status['coverage']['partial'])
        self.assertEqual({r['role'] for r in result['coverage']['full']}, {'quality', 'gameplay_review'})
        self.assertEqual(self.cmd('status'), result)

    def test_route_rework_cannot_be_replaced_or_carried_into_next_version(self):
        route = ['入口', '出口']
        v = self.solo(route=route)
        full = dict(route=route, start_frame=0, end_frame=899, continuous_frames=900)
        self.report(v, 'first')
        self.report(v, 'art_review', 'rework', basis='play', segment='入口整图与转角平台的轮廓')
        with self.assertRaisesRegex(ValueError, '美术未通过'):
            self.pass_production(v)
        with self.assertRaises(ValueError):
            self.report(v, 'art_review', reviewer='fresh', coverage=full)
        result = self.report(v, 'gameplay_review', coverage=full)
        self.assertTrue(result['live'])
        self.assertEqual(result['creative'], 'rework')
        with self.assertRaises(ValueError):
            self.report(v, 'director')
        with self.assertRaises(ValueError):
            self.build('two', route=['入口'])
        w = self.build('two')
        self.assertIsNone(w['route'])
        self.assertFalse(w['live'])
        self.assertFalse(w['coverage']['full'])

    def test_counter_is_independent(self):
        v = self.solo(counter=True)
        self.report(v, 'first')
        self.report(v, 'gameplay_review')
        self.report(v, 'art_review')
        with self.assertRaises(ValueError):
            self.report(v, 'director')
        with self.assertRaises(ValueError):
            self.report(v, 'quality', reviewer='art_review')
        r = self.report(v, 'quality', 'rework')
        self.assertEqual(r['creative'], 'rework')
        with self.assertRaises(ValueError):
            self.report(v, 'director', reviewer='dir')
        newer = self.build('two')
        self.assertEqual(newer['first'], 0)
        self.assertIn('quality', newer['outstanding'])
        with self.assertRaises(ValueError):
            self.report(v, 'first', reviewer='stale')

    def test_pair_keeps_synthesis_and_role_isolation(self):
        old = dispatch.load(self.contract)
        dispatch.save(self.contract, dict(old, mission=dict(primary='play', secondary=['landmark'])))
        with self.assertRaises(ValueError):
            self.freeze()
        self.cmd('freeze', 'P06', *self.paths[:2], '--contract', self.contract)
        self.base.observe()
        with self.assertRaises(ValueError):
            self.cmd('select', '跳过比较')
        self.cmd('expose')
        self.assertIn('房间意图', dispatch.load(self.group / 'challenge/facts.json'))
        self.assertNotIn('首访', dispatch.load(self.group / 'composition/facts.json'))
        self.cmd('advise', self.file('a'), self.file('b'))
        self.base.distill(**self.base.synthesis(2))
        self.cmd('rework', self.base.draft)
        comparison = self.cmd('focus', 'director')
        self.assertEqual(comparison['对照原稿'], '02')
        self.assertEqual(comparison['候选']['revision']['svg'], (self.group / 'revision.svg').read_text())
        self.assertNotIn('findings', str(comparison))
        self.base.decide('original')
        self.assertIn('outline/02.svg', dispatch.inputs(self.base.task())['drawing'])
        # Editing the original staffing plan cannot steer a sealed review.
        dispatch.save(self.contract, old)
        art = self.cmd('focus', 'art_review')
        play = self.cmd('focus', 'gameplay_review')
        self.assertNotEqual(art['问题'], play['问题'])
        self.assertTrue(play['房间意图'])
        self.assertNotIn('play', art['问题'])
        with self.assertRaises(ValueError):
            self.cmd('focus', 'blind')

    def test_region_after_selection_is_explicit_and_role_specific(self):
        self.advise()
        source = self.group
        target = self.base.root / 'new'
        direction = self.file('direction.md', '试探私有假设'.encode())
        self.group = target
        with self.assertRaises(ValueError):
            self.cmd('region', source, direction)
        self.group = source
        self.cmd('rework', self.base.draft)
        self.base.decide()
        self.assertNotIn('区域方向', self.cmd('focus', 'level'))
        self.group = target
        with self.assertRaises(ValueError):
            self.cmd('region', source, self.file('empty.md', b' '))
        self.assertTrue(self.cmd('region', source, direction)['needs_layout'])
        with self.assertRaises(ValueError):
            self.cmd('region', source, direction)
        questions = set()
        for role in ('level', 'composition', 'art', 'story', 'challenge', 'encounter', 'engineer',
                     'director', 'art_review', 'gameplay_review', 'quality'):
            packet = self.cmd('focus', role)
            self.assertIn('风铃平原', packet['区域方向']['区域'])
            self.assertIn('铜铃', packet['区域方向']['方向'])
            self.assertNotIn('共用像素画风', str(packet))
            self.assertEqual('画风依据' in packet, role in ('art', 'composition', 'director', 'art_review'))
            self.assertNotIn('FIRST_VIEW', str(packet))
            self.assertEqual('私有假设' in str(packet), role not in ('art_review', 'gameplay_review', 'quality'))
            self.assertNotIn(packet['区域问题'], questions)
            questions.add(packet['区域问题'])
        for role in ('blind', 'first', 'ideation'):
            with self.assertRaises(ValueError):
                self.cmd('focus', role)
        self.assertNotIn('风铃平原', str(spatial.region_identity('unknown')))
        self.cmd('layout', self.file('new-plan'), self.file('new-test'))
        self.assertEqual(self.build('new-version')['creative'], 'pending')
        direction.write_text('changed')
        with self.assertRaises(ValueError):
            self.cmd('focus', 'director')

    def test_region_from_pass_preserves_old_seal_and_requires_new_evidence(self):
        v = self.solo(counter=True)
        source = self.group
        target = self.base.root / 'new'
        direction = self.file('direction.md')
        self.group = target
        with self.assertRaises(ValueError):
            self.cmd('region', source, direction)
        self.group = source
        for role in ('first', 'gameplay_review', 'art_review', 'quality'):
            self.report(v, role)
        self.pass_duties(v)
        self.pass_production(v)
        self.report(v, 'director')
        old = (source / 'spatial.json').read_bytes()
        self.group = target
        status = self.cmd('region', source, direction)
        self.assertEqual(status['creative'], 'pending')
        self.assertNotIn('fingerprint', status)
        with self.assertRaises(ValueError):
            self.build('premature')
        with self.assertRaises(ValueError):
            self.report(v, 'first', reviewer='other')
        self.cmd('layout', self.file('new-plan'), self.file('new-test'))
        with self.assertRaises(ValueError):
            self.cmd('layout', self.file('third-plan'), self.file('third-test'))
        with self.assertRaises(ValueError):
            self.cmd('build', 'two', self.file('copy', b'one'),
                     self.file('copy.webm', b'\x1aE\xdf\xa3copy'), self.file('copy.png', b'\x89PNG\r\n\x1a\ncopy'))
        w = self.build('two')
        self.assertEqual(w['first'], 0)
        self.assertIn('quality', w['outstanding'])
        for old_reviewer in ('FIRST', 'art_review', 'Quality', 'director'):
            with self.assertRaises(ValueError):
                self.report(w, 'first', reviewer=old_reviewer)
        self.report(w, 'first', reviewer='newcomer')
        for role in ('gameplay_review', 'art_review', 'quality'):
            self.report(w, role)
        self.pass_duties(w)
        self.pass_production(w)
        status = self.report(w, 'director')
        self.assertEqual(status['creative'], 'pass')
        self.assertEqual((source / 'spatial.json').read_bytes(), old)
        self.group = self.base.root / 'next'
        self.assertTrue(self.cmd('region', target, self.file('next.md'))['needs_layout'])
        (source / 'spatial.json').write_bytes(old + b' ')
        with self.assertRaises(ValueError):
            self.cmd('status')

    def test_legacy_batch_and_new_no_contract(self):
        self.cmd('freeze', 'P06', *self.paths)
        self.assertEqual(self.cmd('status')['mode'], 'studio')
        self.assertTrue(self.cmd('focus', 'quality')['问题'])
        legacy = {'reviews': {r: dict(verdict='pass') for r in spatial.ROLES}}
        self.assertEqual(spatial.verdict(legacy), 'pass')

    def test_review_and_rework(self):
        self.advise()
        self.cmd('rework', self.base.draft)
        self.base.decide()
        self.cmd('layout', self.file('plan'), self.file('feasibility'))
        first = self.build('one')
        self.assertEqual(first['creative'], 'pending')
        self.assertIn('revision.svg', dispatch.inputs(self.base.task())['drawing'])
        self.report(first, 'first')
        self.report(first, 'art_review', 'rework')
        self.assertEqual(self.cmd('status')['creative'], 'rework')
        second = self.build('two')
        with self.assertRaises(ValueError):
            self.report(first, 'director')
        with self.assertRaises(ValueError):
            self.report(second, 'first', reviewer='art_review')
        with self.assertRaises(ValueError):
            self.report(second, 'first')
        self.report(second, 'first', reviewer='new-observer')
        with self.assertRaises(ValueError):
            self.report(second, 'director')
        with self.assertRaises(ValueError):
            self.report(second, 'art_review', reviewer='new-observer')
        self.report(second, 'art_review')
        self.assertEqual(self.cmd('status')['creative'], 'pending')
        self.assertEqual(self.report(second, 'gameplay_review')['creative'], 'pending')
        self.pass_duties(second)
        self.pass_production(second)
        self.assertEqual(self.report(second, 'director')['creative'], 'pass')
        for path in [self.group / 'revision.svg', self.base.root / 'one.webm', self.base.root / 'two.png']:
            prior = path.read_bytes()
            path.write_bytes(b'changed')
            with self.assertRaises(ValueError):
                self.cmd('status')
            path.write_bytes(prior)


if __name__ == '__main__':
    unittest.main()

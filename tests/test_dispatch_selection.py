"""Blind review ordering, version integrity and production handoff."""
from pathlib import Path
import shutil
import sys
import tempfile
from types import SimpleNamespace
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import dispatch
import work_selection as selection


class RoomSelection(unittest.TestCase):
    def setUp(self):
        Path('build').mkdir(exist_ok=True)
        folder = tempfile.TemporaryDirectory(dir='build')
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name).resolve().relative_to(dispatch.ROOT)
        self.group = self.root / 'group'
        self.plan_file = self.root / 'plan.json'
        self.draft = self.root / 'draft.md'
        self.draft.write_text('    钟楼\n入口 ↗ 回廊\n---\n首访沿楼梯折返，回访从天井落下。')
        self.candidates = []
        for i in range(4):
            p = self.root / f'author{i}.json'
            dispatch.save(p, dict(title=f'DRAFT{i}', idea='IDEA', visit='A', revisit='B', risk='C',
                                  ground=[[0, 300+i*50, 300, 200]], ledges=[], lifts=[],
                                  route=[[10, 10], [20, 20]], shots=[[30, 30], [40, 40], [50, 50]],
                                  **{'return': []}))
            self.candidates.append(str(p))

    @property
    def manifest(self):
        return self.group / 'group.json'

    def task(self):
        return dict(role='level', room='P06', selection=str(self.manifest), read=[], write=['example'],
                    review={'mode': 'peer'}, brief='deepen', rules=[], free='path', accept='test')

    def run_cmd(self, action, **params):
        return selection.run(SimpleNamespace(folder=str(self.group), room='P06', action=action, **params))

    def freeze(self):
        self.run_cmd('freeze', candidates=self.candidates)

    def observe(self):
        self.run_cmd('observe', observation='FIRST_VIEW')

    def concepts(self, count=4):
        paths = []
        for i in range(count):
            path = self.root / f'author{i}.md'
            path.write_text(f'    出口{i:02}\n入口 ↗\n---\n首访要绕行{i:02}\n回程较快\n')
            paths.append(str(path))
        return paths

    def synthesis(self, count=4):
        return dict(base=f'{count:02}', core='回访时发现捷径',
                    findings={f'{i:02}': f'保留折返节奏，舍弃支路{i}' for i in range(1, count + 1)},
                    brief='怎样让玩家在回程发现近路？')

    def distill(self, **changes):
        dispatch.save(self.plan_file, {**self.synthesis(), **changes})
        return self.run_cmd('distill', plan=str(self.plan_file))

    def rework(self):
        return self.run_cmd('rework', draft=str(self.draft))

    def decide(self, version='revision', reason='复稿回程更直接，需验证落点可读性'):
        return self.run_cmd('decide', version=version, reason=reason)

    def assert_unreleased(self, stage):
        self.assertEqual(dispatch.load(self.manifest)['round'], stage)
        self.assertFalse((self.group / 'selected.json').exists())
        with self.assertRaises(ValueError):
            dispatch.inputs(self.task())

    def test_concept_blind_release(self):
        for count in (4, 12):
            with self.subTest(count=count):
                self.group = self.root / f'group{count}'
                candidates = self.concepts(count)
                self.run_cmd('freeze_concepts', candidates=candidates)
                names = {f'{i:02}.md' for i in range(1, count + 1)}
                outline, details = self.group / 'outline', self.group / 'details'
                self.assertEqual({p.name for p in outline.iterdir()}, names)
                for p in outline.iterdir():
                    self.assertTrue(p.read_text().startswith('    出口'))
                    self.assertNotIn('首访', p.read_text())
                self.assertNotIn('author', self.manifest.read_text())
                with self.assertRaises(ValueError):
                    self.run_cmd('observe', observation=' ')
                with self.assertRaises(ValueError):
                    self.distill(**self.synthesis(count))
                self.assertFalse((self.group / 'author.md').exists())
                self.assertFalse(details.exists())
                self.observe()
                self.assertEqual({p.name for p in details.iterdir()}, names)
                self.assertEqual({((outline / name).read_text(), (details / name).read_text())
                                  for name in names},
                                 {tuple(Path(p).read_text().rstrip().split('\n---\n')) for p in candidates})
                with self.assertRaises(ValueError):
                    self.run_cmd('select', code='01', reason='skip synthesis')
                self.assert_unreleased('revealed')

    def concept_for(self, code):
        return {part: (self.group / part / f'{code}.md').read_text() for part in ('outline', 'details')}

    def test_concept_review_and_handoff(self):
        for count in (4, 12):
            with self.subTest(count=count):
                self.group = self.root / f'group{count}'
                self.run_cmd('freeze_concepts', candidates=self.concepts(count))
                self.observe()
                plan = self.synthesis(count)
                self.distill(**plan)
                self.assert_unreleased('distilled')
                original = self.concept_for(plan['base'])
                author = (self.group / 'author.md').read_text()
                self.assertEqual([part.rstrip('\n') for part in author.split('\n---\n')],
                                 [original['outline'], original['details'], plan['brief']])
                self.rework()
                self.assert_unreleased('reworked')
                revision = selection.concept(self.draft)
                self.assertEqual(selection.concept(self.group / 'revision.md'), revision)
                # Keep the same pool, base and reason so only the chosen version differs.
                branch = shutil.copytree(self.group, self.root / f'revision{count}')
                first = self.check_handoff(plan, 'original', original, revision)
                self.group = branch
                second = self.check_handoff(plan, 'revision', revision, original)
                self.assertNotEqual(first, second)

    def check_handoff(self, plan, version, expected, other):
        result = self.decide(version)
        self.assertEqual(result['choice'], plan['base'])
        self.assertCountEqual(result['archived'], plan['findings'].keys() - {plan['base']})
        state = dispatch.load(self.manifest)
        self.assertEqual(state['plan'], plan)
        self.assertEqual(state['version'], version)
        path, decision = selection.selected(self.manifest, 'P06')
        self.assertEqual(dispatch.load(path), expected)
        task = self.task()
        info = dispatch.inputs(task)
        self.assertEqual(info['decision'], decision)
        self.assertEqual(info['winner'], str(self.group / 'selected.json'))
        packet = dispatch.packet(task, info)
        self.assertIn(info['winner'], packet)
        for secret in ('group.json', 'author.md', 'revision.md', 'FIRST_VIEW', plan['brief'], plan['core'],
                       *plan['findings'].values(), state['reason'], *other.values()):
            self.assertNotIn(secret, packet)
        with self.assertRaises(ValueError):
            self.decide('revision' if version == 'original' else 'original')
        dispatch.save(path, other)
        with self.assertRaises(ValueError):
            selection.selected(self.manifest, 'P06')
        self.assertFalse(dispatch.fresh(task, {'state': 'working', 'input': dispatch.digest(info)}))
        return decision

    def test_character_map_fences_preserve_indent(self):
        file = self.root / 'sketch.md'
        file.write_text('```text\n    壁\n  ╱  ╲\n```\n---\n回访')
        self.assertEqual(selection.concept(file)['outline'], '    壁\n  ╱  ╲')

    def test_distill_requires_complete_review_and_anonymous_brief(self):
        self.run_cmd('freeze_concepts', candidates=self.concepts())
        self.observe()
        with self.assertRaises(ValueError):
            self.rework()
        with self.assertRaises(ValueError):
            self.decide()
        findings = self.synthesis()['findings']
        for change in (dict(base='05'), dict(core=' '), dict(brief=''),
                       dict(findings={k: v for k, v in findings.items() if k != '03'}),
                       dict(findings={**findings, '01': ' '}), dict(findings={**findings, '05': '额外案'}),
                       dict(findings={**findings, '03': findings['01']}),
                       dict(brief='能否做到' + findings['03'] + '？'),
                       dict(brief='！？ 。'), dict(brief='请看 A.md里的内容'),
                       dict(brief='参照 /tmp/author.txt'), dict(brief=r'参考 C:\drafts\original'),
                       dict(brief='请参照 02 号方案'), dict(brief='作者：甲')):
            with self.subTest(change=change), self.assertRaises(ValueError):
                self.distill(**change)
        self.assertFalse((self.group / 'author.md').exists())
        self.assert_unreleased('revealed')

    def test_multiline_brief_and_symbol_only_sketch(self):
        self.run_cmd('freeze_concepts', candidates=self.concepts())
        self.observe()
        self.distill(brief='落地时能看到什么？\r\n回程时呢？\r如何引导？')
        brief = '落地时能看到什么？\n回程时呢？\n如何引导？'
        self.assertEqual(dispatch.load(self.manifest)['plan']['brief'], brief)
        self.assertTrue((self.group / 'author.md').read_text().endswith(brief + '\n'))
        sketch = '____\n    ____'
        self.draft.write_text(sketch + '\n---\n落地后回看上层的缺口。')
        self.rework()
        self.decide()
        winner, _ = selection.selected(self.manifest, 'P06')
        self.assertEqual(dispatch.load(winner)['outline'], sketch)

    def test_rework_requires_new_anonymous_concept_before_decision(self):
        self.run_cmd('freeze_concepts', candidates=self.concepts())
        self.observe()
        self.distill()
        with self.assertRaises(ValueError):
            self.decide('original')
        valid = self.draft.read_text()
        invalid = ['无分隔线', '新图\n---\n作者：乙', '新图\n---\n宽 100px', '新图\n---\n 。？ ']
        invalid.append(self.concept_for('04')['outline'] + '\n---\n' + self.concept_for('02')['details'])
        for code in ('04', '02'):
            body = '\n---\n'.join(self.concept_for(code).values())
            invalid.extend([body, body + '。'])
        for body in invalid:
            self.draft.write_text(body)
            with self.subTest(body=body), self.assertRaises(ValueError):
                self.rework()
        self.assertFalse((self.group / 'revision.md').exists())
        self.draft.write_text(valid)
        self.rework()
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='04', reason='skip comparison')
        with self.assertRaises(ValueError):
            self.decide(reason=' ')
        with self.assertRaises(ValueError):
            self.decide('02')
        with self.assertRaises(ValueError):
            self.rework()
        self.assert_unreleased('reworked')

    def test_concept_limits_and_anonymity(self):
        paths = self.concepts(12)
        for invalid in (paths[:3], paths[:5], paths + paths[:1], paths[:3] + paths[:1], self.candidates):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                self.run_cmd('freeze_concepts', candidates=invalid)
        for invalid in ('无分隔线', '一 --- 二', '一\n---\n二\n---\n三', '一\n---\n ',
                        '---\n二', '# 标题\n一\n---\n二', '一\n---\n作者：甲',
                        '{"title":"test"}\n---\n二', '一\n---\n[1]', '一\n---\n站在 (-10, 20)',
                        '落点 x=30\n---\n二', '宽 100px\n---\n二'):
            Path(paths[0]).write_text(invalid)
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                self.run_cmd('freeze_concepts', candidates=paths[:4])
        self.assertFalse(any(self.group.iterdir()))

    def assert_tamper_blocked(self, filename, changed, step):
        path = self.group / filename
        original = path.read_text()
        path.write_text(changed)
        with self.assertRaises(ValueError, msg=filename):
            step()
        path.write_text(original)

    def test_concept_tampering(self):
        self.run_cmd('freeze_concepts', candidates=self.concepts())
        self.assert_tamper_blocked('outline/01.md', '换图', self.observe)
        self.assert_tamper_blocked('private/01.json', '{}', self.observe)
        self.assertFalse((self.group / 'details').exists())
        self.observe()
        state = dispatch.load(self.manifest)
        changed = dispatch.encode(dict(state, observation='替换初读'))
        self.assert_tamper_blocked('group.json', changed, self.distill)
        self.assert_tamper_blocked('details/03.md', '新说明', self.distill)
        self.distill()
        self.assert_tamper_blocked('author.md', '改写问题', self.rework)
        self.rework()
        self.assert_tamper_blocked('revision.md', '新图\n---\n新取舍', lambda: self.decide('original'))
        self.assert_unreleased('reworked')
        self.decide()
        self.assert_tamper_blocked('author.md', '改写问题', lambda: dispatch.inputs(self.task()))

    def test_blind_release_single_winner_and_stale_decision(self):
        self.freeze()
        self.assertFalse((self.group / 'details').exists())
        for path in (self.group / 'outline').glob('*.svg'):
            for hidden in ('author', 'DRAFT', 'IDEA', 'polyline points="10,10'):
                self.assertNotIn(hidden, path.read_text())
        t = self.task()
        with self.assertRaises(ValueError):
            dispatch.inputs(t)
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='01', reason='early')
        self.observe()
        with self.assertRaises(ValueError):
            self.observe()
        with self.assertRaises(ValueError):
            self.distill()
        self.assertEqual(len(list((self.group / 'details').glob('*.svg'))), 16)
        self.assertEqual(len(self.run_cmd('select', code='01', reason='reason')['archived']), 3)
        info = dispatch.inputs(t)
        body = dispatch.packet(t, info)
        self.assertIn('selected.json', body)
        for secret in ['group.json', 'DRAFT', 'FIRST_VIEW', 'reason', 'archived']:
            self.assertNotIn(secret, body)
        with self.assertRaises(ValueError):
            selection.selected(self.manifest, 'P05')
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='02', reason='again')
        dispatch.save(self.group / 'selected.json', {'changed': True})
        self.assertFalse(dispatch.fresh(t, {'state': 'working', 'input': dispatch.digest(info)}))

    def test_tamper_and_duplicates(self):
        with self.assertRaises(ValueError):
            self.run_cmd('freeze', candidates=self.candidates[:3] + self.candidates[:1])
        self.freeze()
        p = self.group / 'outline/01.svg'
        original = p.read_text()
        p.write_text('changed')
        with self.assertRaises(ValueError):
            self.observe()
        p.write_text(original)
        self.observe()
        (self.group / 'details/01.json').write_text('{}')
        with self.assertRaises(ValueError):
            self.run_cmd('select', code='01', reason='wrong version')

    def test_revise_and_reject_do_not_release_graybox(self):
        for action in ('revise', 'reject'):
            for mode, stages in [('freeze', ()), ('freeze_concepts', ()), ('freeze_concepts', (self.distill,)),
                                 ('freeze_concepts', (self.distill, self.rework))]:
                with self.subTest(action=action, mode=mode, stages=len(stages)):
                    self.group = self.root / mode / action / str(len(stages))
                    self.run_cmd(mode, candidates=self.candidates if mode == 'freeze' else self.concepts())
                    self.observe()
                    for stage in stages:
                        stage()
                    params = dict(code='04') if action == 'revise' else {}
                    self.run_cmd(action, reason='samey', **params)
                    self.assert_unreleased(action)
                    with self.assertRaises(ValueError):
                        self.decide()


if __name__ == '__main__':
    unittest.main()

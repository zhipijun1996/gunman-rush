"""Exercise anonymous first-pass inputs without issuing work into the checkout."""
import argparse
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import dispatch
import work_isolate
import work_lenses


class VarietyTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        for name in work_isolate.route('ideation')['read']:
            copy = self.root / name
            copy.parent.mkdir(parents=True, exist_ok=True)
            copy.write_bytes((dispatch.ROOT / name).read_bytes())
        for module in (dispatch, work_isolate):
            override = patch.object(module, 'ROOT', self.root)
            override.start()
            self.addCleanup(override.stop)

        self.contract = dict(entry='d004', goal='d005', abilities=[], stage='早期')
        self.facts = {'共同事实': '入场时没有额外能力。'}
        self.plan = dict(climate='草坡起伏，空气里有青草的清香。', lanes=[
            dict(focus='free', question=''),
            dict(focus='space', question='什么地方让人愿意多看一眼？'),
            dict(focus='action', question='玩家怎样判断时机？'),
            dict(focus='world', question='周遭有何动静？'),
        ])
        self.args = argparse.Namespace(room='P05', folder='build/jobs', contract='build/contract.json',
                                       variety='build/plan.json', facts='build/public.json')
        for name, data in [('contract', self.contract), ('variety', self.plan), ('facts', self.facts)]:
            dispatch.save(self.root / getattr(self.args, name), data)

    def isolate(self, index):
        job = f'build/jobs/{index}.json'
        folder = f'build/desk{index}'
        result = work_isolate.run('prepare', job, folder)
        self.assertEqual(set(result['files']), {'brief.json', 'flow.md', 'SKILL.md'})
        work_isolate.run('verify', job, folder)
        return dispatch.load(self.root / folder / 'brief.json')

    def test_shared_conditions_and_private_choices(self):
        self.assertEqual(work_lenses.run(self.args)['packets'], 4)
        shared = None
        for i, lane in enumerate(self.plan['lanes']):
            brief = self.isolate(i)
            self.assertEqual(brief.pop('可选问题', ''), lane['question'])
            self.assertNotIn('接触部位', brief.get('游戏能力', ''))
            self.assertIn('反冲期间仍可能受伤', brief['说明'])
            self.assertEqual(brief.pop('游戏能力', ''), work_lenses.OBSERVATIONS[lane['focus']])
            self.assertEqual(brief['区域自然'], self.plan['climate'])
            self.assertEqual(brief['共同事实'], self.facts['共同事实'])
            self.assertEqual(brief['进程'], '早期')
            self.assertIn('金币', brief['说明'])
            for key in ('角色', '视野', '基础运动', '接口', '轮廓'):
                self.assertIn(key, brief['空间与动作'])
            for key in ('普通视野', '连续', '探索', '挑战'):
                self.assertIn(key, brief['目标'])
            self.assertNotRegex(dispatch.encode(brief),
                                'P05|d004|build/|plan[.]json|focus|lanes|free|action|space|(?<!_)world|'
                                '可用系统|房间意图|生物|巡逻|可选问题|追击|压力与反制')
            for other in self.plan['lanes']:
                if other['question']:
                    self.assertNotIn(other['question'], dispatch.encode(brief))
            if shared is None:
                shared = brief
            self.assertEqual(shared, brief)

    def test_no_quota_or_implicit_public_file(self):
        self.args.facts = None
        self.plan['lanes'] = [dict(focus='free', question='')] * 4
        dispatch.save(self.root / self.args.variety, self.plan)
        work_lenses.run(self.args)
        brief = self.isolate(0)
        self.assertFalse({'游戏能力', '共同事实', '可选问题'} & brief.keys())
        self.assertEqual(brief, self.isolate(3))

    def test_rejects_disclosure_and_invalid_shapes_before_writing(self):
        for plan in [self.plan | dict(lanes=self.plan['lanes'][:3]), self.plan | dict(extra='x'),
                     self.plan | dict(climate='风铃平原'), self.plan | dict(climate='作者：某人'),
                     self.plan | dict(climate='按区域提案设计')]:
            with self.subTest(plan=plan), self.assertRaises(ValueError):
                work_lenses.varied_packets('P05', {}, plan, None)
        for lane in [dict(focus='other'), dict(extra='x'), dict(question=None),
                     dict(question='谁？何时？'), dict(question='旧案怎样？'), dict(question='上次。如何？'),
                     dict(question='Ｐ０５怎样？'), dict(question='参照 docs/a.md？'), dict(question='focus 是什么？')]:
            plan = self.plan | dict(lanes=[self.plan['lanes'][0] | lane] + self.plan['lanes'][1:])
            with self.subTest(lane=lane), self.assertRaises(ValueError):
                work_lenses.varied_packets('P05', {}, plan, None)
        for bad in [None, {}, {'共同事实': 'd004'}, {'共同事实': '区域方案'}, {'共同事实': '先做什么？'},
                    {'共同事实': '一行\n二行'}, self.facts | dict(extra='x')]:
            dispatch.save(self.root / self.args.facts, bad)
            with self.subTest(facts=bad), self.assertRaises(ValueError):
                work_lenses.run(self.args)
            self.assertFalse(any((self.root / 'build/jobs').iterdir()))
            self.assertFalse((self.root / 'build/jobs.manifest.json').exists())

    def test_inputs_are_pinned_through_verification(self):
        work_lenses.run(self.args)
        self.isolate(0)
        sources = dispatch.load(self.root / 'build/desk0.manifest.json')['sources']
        for name in (self.args.contract, self.args.variety, self.args.facts):
            with self.subTest(name=name):
                path = self.root / name
                original = path.read_bytes()
                self.assertEqual(sources[name], work_isolate.digest(original))
                path.write_bytes(original + b' ')
                with self.assertRaisesRegex(ValueError, '摘要'):
                    work_isolate.run('verify', 'build/jobs/0.json', 'build/desk0')
                path.write_bytes(original)

    def test_conflicting_modes_or_wrong_facts_path(self):
        for change in [dict(two_plus_two=True), dict(variety=None), dict(facts='build/other/public.json'),
                       dict(facts='build/other.json'), dict(facts=''), dict(variety='')]:
            args = argparse.Namespace(**(vars(self.args) | change))
            with self.subTest(change=change), self.assertRaises(ValueError):
                work_lenses.run(args)

    def test_original_modes_still_issue_and_verify(self):
        self.args.variety = self.args.facts = None
        work_lenses.run(self.args)
        self.assertEqual(self.isolate(0)['游戏能力'], work_lenses.GAMEPLAY)
        self.assertNotIn('inputs', dispatch.load(self.root / 'build/jobs.manifest.json'))
        for options in [dict(two_plus_two=True), dict(questions={str(i): '' for i in range(4)})]:
            folder = self.root / next(iter(options))
            work_lenses.prepare(folder, 'P05', self.contract, **options)
            packet = dispatch.load(folder / '3.json')
            self.assertEqual(json.loads(packet['message'])['游戏能力'], work_lenses.GAMEPLAY)


if __name__ == '__main__':
    unittest.main()

"""A recommendation, an experience judgment and a blind visit answer different questions."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import work_rounds as rounds
from work_duties import run, summarize


class Duties(unittest.TestCase):
    def setUp(self):
        self.motion = {side: dict.fromkeys(rounds.IDS, '【成立】玩家改变了原判断')
                       for side in rounds.SIDES}
        self.motion['region']['01'] = '【退回】在入口处已一览无余'
        self.motion['room']['03'] = '【待证】画面缺关键瞬间'
        self.hit = dict(reached=True, evidence='乙首遇 31 秒，误认岔路为死路')
        self.miss = dict(reached=False, evidence='甲首遇 42 秒，直至离场没经过岔路')

    def test_reports_do_not_erase_one_another(self):
        cases = summarize(self.motion, {'01': self.hit, '02': [self.miss, self.hit], '03': self.hit})
        self.assertEqual(cases['01']['status'], '退回')
        self.assertEqual(cases['02']['reports'], [self.miss, self.hit])
        self.assertEqual(cases['02']['status'], '双评成立')
        self.assertEqual(cases['03']['status'], '待证')

    def test_coverage_is_independent_of_judgment(self):
        cases = summarize(self.motion, {'02': self.miss})
        for case in cases.values():
            self.assertEqual(case['coverage'], '未覆盖')
        self.assertEqual(cases['01']['status'], '退回')
        self.assertEqual(cases['02']['status'], '待证')
        self.assertEqual(cases['02']['opinions'], dict(room='成立', region='成立'))

    def test_ambiguous_reports_rejected(self):
        for invalid in (None, {'reached': 'false', 'evidence': 'x'}, dict(self.hit, evidence=' '),
                        {}, [self.hit, 0]):
            with self.assertRaises(ValueError):
                summarize(self.motion, {'01': invalid})
        with self.assertRaises(ValueError):
            summarize(self.motion, {'04': self.hit})
        for note in ('偏好此案', '【成立】 ', '【通过】体验', '【成立】【退回】矛盾'):
            self.motion['room']['01'] = note
            with self.assertRaises(ValueError):
                summarize(self.motion, {})

    def test_rechecks_seals_and_media_even_when_both_prefer_returned_case(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name).resolve()
        self.enterContext(patch('dispatch.ROOT', root))
        base = 'build/example'
        desk = root / base
        desk.mkdir(parents=True)
        (desk / 'issue.json').write_text('{"issued":1}')
        media = root / 'media'
        media.mkdir()
        for name in rounds.STILLS:
            (media / name).write_text(name)
        rounds.run(base, 'prepare', folder=media, room='iris', region='reed')
        for phase in rounds.ROUNDS:
            if phase == 'motion':
                for name in rounds.EXTRA:
                    (media / name).write_text('{}' if name == 'rules.json' else name)
                rounds.run(base, 'motion', folder=media)
            for side, actor in [('room', 'iris'), ('region', 'reed')]:
                with self.assertRaises(ValueError):
                    run(base, media)
                note = dict.fromkeys(rounds.IDS, '第一眼') if phase == 'still' else self.motion[side]
                (desk / f'{side}-{phase}.json').write_text(json.dumps(dict(note, pick='01', why='相对领先')))
                rounds.run(base, 'seal', phase=phase, side=side, actor=actor)
        self.assertEqual(run(base, media)['cases']['02']['coverage'], '未覆盖')
        evidence = desk / 'duties.json'
        evidence.write_text('{"02":[],"02":[]}')
        with self.assertRaises(ValueError):
            run(base, media)
        evidence.write_text(json.dumps({'01': self.hit}))
        report = run(base, media)
        self.assertEqual(report['picks'], dict(room='01', region='01'))
        self.assertEqual(report['cases']['01']['status'], '退回')
        self.assertFalse(report['selected'] or report['approved'])
        (media / '02.mp4').write_text('换片')
        with self.assertRaises(ValueError):
            run(base, media)

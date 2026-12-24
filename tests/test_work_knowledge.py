"""Exercise attribution, context routing and knowledge retirement with frozen inputs."""
import hashlib
import json
from pathlib import Path
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import work_knowledge as kb
from work_roles import roles


class KnowledgeTests(unittest.TestCase):
    def setUp(self):
        self.rows, errors = kb.collect()
        self.assertEqual(errors, [])

    def test_foundation_scope(self):
        for role in roles():
            for phase in kb.PHASES:
                entries = kb.select(role, phase, 'P')
                if role in ('coordinator', 'blind'):
                    self.assertEqual(entries, [])
                if role == 'ideation' or phase == 'ideation':
                    self.assertLessEqual({r['category'] for r in entries}, {'identity', 'engineering'})
                for row in entries:
                    self.assertEqual(set(row), {'id', 'summary', 'category', 'source', 'sha256'})
        with self.assertRaises(ValueError):
            kb.select('anonymous', 'review')
        with self.assertRaises(ValueError):
            kb.select('blind', 'past')

    def test_first_look_never_opens_the_archive(self):
        with patch.object(kb, 'collect', side_effect=AssertionError('sealed')):
            for phase in ('first', 'selection', 'blind'):
                for role in roles():
                    self.assertEqual(kb.select(role, phase, 'P'), [])
                with self.assertRaises(ValueError):
                    kb.check_routes(dict(category='lesson', routes={'director':[phase]}), roles())

    def test_resume_and_scope(self):
        a = kb.select('director', 'resume', 'P')
        self.assertTrue(any(row['category'] == 'experience' for row in a))
        b = kb.select('director', 'resume', 'F')
        self.assertFalse({r['id'] for r in a if r['category'] == 'experience'}
                         .intersection(r['id'] for r in b))
        self.assertTrue(any(row['category'] == 'visual' for row in kb.select('art', 'merge', 'P')))

    def fixture(self):
        temp = self.enterContext(tempfile.TemporaryDirectory())
        root = Path(temp).resolve()
        for row in self.rows:
            target = root / row['source']
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(kb.ROOT / row['source'], target)
        self.enterContext(patch.object(kb, 'ROOT', root))
        return root

    def save(self):
        path = kb.ROOT / kb.INDEX
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(self.rows), encoding='utf-8')

    def test_experience_must_match_accepted_room_goal(self):
        self.fixture()
        row = next(r for r in self.rows if r['by'] == 'record')
        row['summary'] = '这段历史没有来源'
        self.save()
        self.assertTrue(kb.collect()[1])
        self.assertNotIn(row['id'], [r['id'] for r in kb.select('director', 'resume', 'P')])

    def test_stale_summaries_and_forged_approvals_not_shared(self):
        root = self.fixture()
        visual = next(row for row in self.rows if row['category'] == 'visual')
        visual['summary'] = '未授权推广到整区'
        self.save()
        self.assertTrue(kb.collect()[1])
        self.assertNotIn(visual['id'], [r['id'] for r in kb.select('art', 'merge', 'P')])
        source = self.rows[0]
        (root / source['source']).write_text('new')
        self.assertNotIn(source['id'], [r['id'] for r in kb.select('director', 'resume', 'P')])
        (root / source['source']).unlink()
        self.assertTrue(kb.collect()[1])

    def test_match_director_and_lesson_signoff(self):
        root = self.fixture()
        record = root / 'docs' / 'decision.md'
        record.write_text('确认 P.decision director 只在回程验证\n', encoding='utf-8')
        row = dict(id='P.decision', topic='handoff', category='experience', status='candidate',
                   region='P', by='director', summary='只在回程验证', source='docs/decision.md',
                   sha256=hashlib.sha256(record.read_bytes()).hexdigest())
        self.rows.append(row)

        def visible():
            self.save()
            return row['id'] in {r['id'] for r in kb.select('director', 'resume', 'P')}

        self.assertFalse(visible())
        row['status'] = 'current'
        self.assertTrue(visible())
        row['category'] = 'lesson'
        self.assertTrue(visible())
        for owner in ('user', 'curator', 'engineer'):
            row['by'] = owner
            self.assertFalse(visible())
        row.update(by='director', status='retired')
        self.assertFalse(visible())

    def test_region_resume_reads_recent_decisions_only(self):
        root = self.fixture()
        document = root / 'docs' / 'handoff.md'
        count = kb.WINDOW['experience'] + 2
        document.write_text(''.join(f'确认 P.step{i} director 新决定{i}\n' for i in range(count)),
                            encoding='utf-8')
        for i in range(count):
            self.rows.append(dict(id=f'P.step{i}', category='experience', by='director',
                                  topic=f'new{i}', summary=f'新决定{i}', region='P',
                                  status='current', source='docs/handoff.md',
                                  sha256=hashlib.sha256(document.read_bytes()).hexdigest()))
        self.save()
        selected = kb.select('director', 'resume', 'P')
        self.assertEqual([r['id'] for r in selected if r['category'] == 'experience'],
                         [f'P.step{i}' for i in range(2, count)])

    def test_region_director_handoff_stays_local_and_out_of_independent_review(self):
        root = self.fixture()
        document = root / 'docs' / 'handoff.md'
        document.write_text('确认 P.next region_director 复核捷径回程\n', encoding='utf-8')
        row = dict(id='P.next', category='experience', by='region_director',
                   topic='next', summary='复核捷径回程', region='P', status='current',
                   source='docs/handoff.md', sha256=hashlib.sha256(document.read_bytes()).hexdigest())
        self.rows.append(row)
        self.save()
        self.assertEqual(kb.collect()[1], [])
        for role in ('director', 'region_director', 'global_director', 'region_review', 'ideation'):
            for region in ('P', 'F'):
                visible = {r['id'] for r in kb.select(role, 'resume', region)}
                self.assertEqual('P.next' in visible, region == 'P' and role in ('director', 'region_director'))
        row['region'] = '*'
        self.save()
        self.assertTrue(kb.collect()[1])

    def test_conflict(self):
        self.fixture()
        for changes in ({}, {'id': 'second', 'summary': '与已有主题冲突'}):
            self.rows.append(dict(self.rows[0], **changes))
            self.save()
            with self.assertRaises(ValueError):
                kb.collect()
            self.rows.pop()


if __name__ == '__main__':
    unittest.main()

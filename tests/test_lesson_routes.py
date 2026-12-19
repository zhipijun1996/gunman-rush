"""Exercise lesson delivery against isolated, signed records."""
import hashlib
from io import StringIO
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import work_knowledge as kb
from work_roles import roles


class LessonRoutesTests(unittest.TestCase):
    def setUp(self):
        root = Path(self.enterContext(tempfile.TemporaryDirectory())).resolve()
        (root / 'docs').mkdir()
        self.enterContext(patch.object(kb, 'ROOT', root))
        self.rows = []
        self.enterContext(patch.object(kb, 'read_json', return_value=self.rows))

    def lesson(self, key, **fields):
        source = f'docs/{key}.md'
        path = kb.ROOT / source
        path.write_text(f'确认 {key} director 判断 {key}\n', encoding='utf-8')
        row = dict(id=key, topic=key, category='lesson', status='current', region='P',
                   by='director', summary=f'判断 {key}', source=source,
                   sha256=hashlib.sha256(path.read_bytes()).hexdigest())
        row.update(fields)
        self.rows.append(row)
        return row

    def visible(self, role, phase, region='P'):
        return [row['id'] for row in kb.select(role, phase, region)]

    def test_explicit_routes_replace_default_readers_only_for_that_lesson(self):
        self.lesson('default')
        routes = {'art': ['merge', 'production'], 'animation': ['production'],
                  'environment': ['merge'], 'art_review': ['review']}
        self.lesson('scoped', routes=routes)
        defaults = {'director', 'quality', 'gameplay_review', 'art_review', 'engineer', 'integration'}
        for role in roles():
            for phase in kb.PHASES:
                with self.subTest(role=role, phase=phase):
                    expected = []
                    if phase != 'ideation' and (role in defaults or role == 'curator'):
                        expected.append('default')
                    if phase in routes.get(role, []) or (role == 'curator' and phase != 'ideation'):
                        expected.append('scoped')
                    self.assertEqual(self.visible(role, phase), expected)
        self.assertEqual(self.visible('art', 'merge', 'F'), [])
        self.assertEqual(self.visible('animation', 'production', None), [])
        self.assertNotIn('routes', kb.select('art', 'merge', 'P')[0])

    def test_only_delivered_lessons_count_towards_window(self):
        self.lesson('oldest')
        self.lesson('old')
        self.lesson('new', routes={'director': ['resume']})
        self.lesson('other_phase', routes={'director': ['merge']})
        self.lesson('other_role', routes={'art': ['resume']})
        self.assertEqual(self.visible('director', 'resume'), ['old', 'new'])
        self.assertEqual(self.visible('director', 'review'), ['oldest', 'old'])
        self.assertEqual(self.visible('curator', 'resume'), ['other_phase', 'other_role'])

    def test_routes_cannot_override_confirmation_hash_or_status(self):
        row = self.lesson('signed', routes={'environment': ['production']})
        self.assertEqual(self.visible('environment', 'production'), ['signed'])
        for status in ('candidate', 'retired'):
            row['status'] = status
            self.assertEqual(self.visible('environment', 'production'), [])
        row['status'] = 'current'
        row['summary'] += '追加'
        self.assertTrue(kb.collect()[1])
        self.assertEqual(self.visible('environment', 'production'), [])
        row['summary'] = '判断 signed'
        (kb.ROOT / row['source']).write_text('变更', encoding='utf-8')
        self.assertTrue(kb.collect()[1])
        self.assertEqual(self.visible('environment', 'production'), [])

    def test_bad_routes_excluded_and_reported_by_check(self):
        self.lesson('valid')
        invalid = [None, {}, [], 'art', {'art': []}, {'art': 'review'}, {'art': [None]},
                   {'art': [['merge']]}, {'art': ['merge', 'merge']}, {'art': ['ideation']},
                   {'art': ['production', 'unknown']}]
        for role in ('blind', 'coordinator', 'anonymous', 'unknown', 'level', 'ideation', 'curator'):
            invalid.append({'art': ['merge'], role: ['review']})
        for index, routes in enumerate(invalid):
            self.lesson(f'bad{index}', routes=routes)
        self.lesson('wrong_category', category='experience', routes={'director': ['resume']})
        self.lesson('candidate', status='candidate', routes={})
        self.assertEqual(self.visible('curator', 'resume'), ['valid'])
        self.assertEqual(self.visible('art', 'merge'), [])
        with patch.object(sys, 'argv', ['work_knowledge.py', 'check']), \
                patch('sys.stderr', new_callable=StringIO) as stderr, self.assertRaises(SystemExit) as exc:
            kb.main()
        self.assertEqual(exc.exception.code, 2)
        for row in self.rows[1:]:
            self.assertIn(row['id'] + ' ', stderr.getvalue())


if __name__ == '__main__':
    unittest.main()

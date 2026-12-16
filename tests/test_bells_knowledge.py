"""Check the signed A0 lesson and P06 handoff independently of unrelated history."""
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import work_knowledge as kb


CASE = 'docs/project/worklines/autonomy/bells-case.md'
LESSON = 'lesson.optional-purpose'
HANDOFF = 'plains.bells-handoff'


def visible(role, phase, region='P'):
    return {row['id'] for row in kb.select(role, phase, region) if row['source'] == CASE}


class BellsKnowledgeTests(unittest.TestCase):
    def test_audience_and_region(self):
        self.assertEqual(visible('director', 'resume'), {LESSON, HANDOFF})
        self.assertEqual(visible('director', 'resume', 'F'), {LESSON})
        self.assertEqual(visible('gameplay_review', 'review', None), {LESSON})
        self.assertEqual(visible('level', 'production'), {HANDOFF})
        self.assertEqual(visible('level', 'production', 'F'), set())
        self.assertEqual(visible('art', 'merge'), set())
        for phase in kb.PHASES:
            for role in ('blind', 'ideation', 'coordinator'):
                with self.subTest(role=role, phase=phase):
                    self.assertEqual(visible(role, phase), set())
        self.assertEqual(visible('director', 'ideation'), set())

    def test_source_and_confirmation_must_both_match(self):
        current, errors = kb.collect()
        self.assertEqual(errors, [])
        case = {row['id']: row for row in current if row['source'] == CASE}
        self.assertEqual(set(case), {LESSON, HANDOFF})
        for row in case.values():
            self.assertEqual(row['by'], 'director')
        with patch.object(kb, 'read_json', return_value=list(case.values())):
            case[HANDOFF]['summary'] += '正式画风已定。'
            self.assertEqual(visible('director', 'resume'), {LESSON})
            case[LESSON]['sha256'] = 'outdated'
            self.assertEqual(visible('director', 'resume'), set())


if __name__ == '__main__':
    unittest.main()

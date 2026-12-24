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
    def test_retired_direction_does_not_reach_authors(self):
        history = {r['id']:r for r in kb.read_json(kb.ROOT / kb.INDEX)}
        self.assertEqual(history[HANDOFF]['status'], 'retired')
        self.assertEqual(visible('director', 'resume'), {LESSON})
        self.assertEqual(visible('level', 'production'), set())
        for role in ('director','region_director','level'):
            self.assertNotIn('正式画风未定', str(kb.select(role,'resume','P')))

class HistoricalBellsKnowledgeTests(unittest.TestCase):
    def setUp(self):
        # Replay the original signed release without returning it to current knowledge.
        records = [r for r in kb.read_json(kb.ROOT / kb.INDEX) if r['source'] == CASE]
        for row in records:
            if row['id'] == HANDOFF:
                row['status'] = 'current'
        patcher = patch.object(kb, 'read_json', return_value=records)
        patcher.start()
        self.addCleanup(patcher.stop)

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

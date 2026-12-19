"""Exercise actual first-pass delivery for every locked Plains room."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import load
from test_work_plains import VISITS
from m8.isolation import probe, scan


class Isolation(unittest.TestCase):
    def test_real_packets(self):
        visits = {f'P{i:02d}': dict(entry=a, goal=b, abilities=['W', 'H'] if i == 22 else
                                  ['W'] if i in (13, 14, 15) else []) for i, (a, b) in enumerate(VISITS, 1)}
        with tempfile.TemporaryDirectory() as temp:
            destination = Path(temp) / 'export'
            result = probe(visits, destination)
            self.assertEqual(result['standard_jobs'], 88)
            self.assertEqual(result['initial_pairs'], 4)
            before = load(destination / 'reader/brief.json')
            after = load(destination / 'revealed/brief.json')
            self.assertEqual(set(before['首访']), {'从口', '已有额外能力'})
            self.assertNotIn('条件说明', before)
            self.assertNotIn('硬职责', before)
            self.assertIn('到口', after['首访'])
            self.assertEqual(len(after['条件说明']), 5)
            self.assertTrue(after['硬职责'])
            for code, row in before['候选'].items():
                self.assertEqual(set(row), {'outline', 'svg'})
                self.assertTrue(after['候选'][code]['details'])
            for role in ('author', 'reader', 'revealed'):
                self.assertEqual({p.name for p in (destination / role).iterdir()}, {'brief.json', 'flow.md', 'SKILL.md'})

    def test_reject_hidden_references_in_entry_or_material(self):
        for text in ('[更多](README.md)', '../../records', 'tools/m8', 'P05', 'd007', 'PRIVATE', '隐藏说明'):
            with self.subTest(text=text), self.assertRaises(ValueError):
                scan(text, {'隐藏说明'})

"""Check the exact author handoff against a coordinator-issued work_lenses job."""
from argparse import Namespace
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import ROOT, encode, hashes, load, save
from work_isolate import run
import work_lenses
from work_roles import route


class Isolate(unittest.TestCase):
    def setUp(self):
        (ROOT / 'build').mkdir(exist_ok=True)
        temp = tempfile.TemporaryDirectory(dir=ROOT / 'build')
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.base = self.root.relative_to(ROOT).as_posix()
        self.folder = self.base + '/private-session'
        self.target = ROOT / self.folder
        self.receipt = self.root / 'private-session.manifest.json'
        self.job = self.base + '/jobs/2.json'
        self.index = self.root / 'jobs.manifest.json'
        save(self.root / 'visit.json', dict(entry='d012', goal='d013', abilities=[]))
        work_lenses.run(Namespace(folder=self.base + '/jobs', room='P11',
                                  contract=self.base + '/visit.json', two_plus_two=True))

    def test_exact_copies_without_sources_or_other_jobs(self):
        packet = json.loads(load(ROOT / self.job)['message'])
        for i in (0, 1, 3):
            (self.root / 'jobs' / f'{i}.json').unlink()
        for command in ('prepare', 'verify'):
            result = subprocess.check_output([sys.executable, 'tools/work_isolate.py', command,
                                              self.job, self.folder], cwd=ROOT, text=True)
            self.assertEqual(json.loads(result)['manifest'], self.folder + '.manifest.json')
        files = {'brief.json', 'flow.md', 'SKILL.md'}
        self.assertEqual({p.name for p in self.target.iterdir()}, files)
        self.assertEqual(load(self.target / 'brief.json'), packet | {'只读入口': ['flow.md', 'SKILL.md']})
        for name, original in zip(['flow.md', 'SKILL.md'], route('ideation')['read']):
            self.assertEqual((self.target / name).read_bytes(), (ROOT / original).read_bytes())
            self.assertFalse((self.target / name).samefile(ROOT / original))
        self.assertEqual(load(self.receipt)['sources'], hashes([self.job, *packet['只读入口']]))
        self.assertEqual(set(load(self.receipt)['files']), files)
        for phrase in ('人物移动路线骨架', '场景结构', '平台', '危险', '构图'):
            self.assertIn(phrase, (self.target / 'SKILL.md').read_text())
        for file in self.target.iterdir():
            for hidden in ('P11', self.base, 'jobs/', *packet['只读入口']):
                self.assertNotIn(hidden, file.read_text(encoding='utf-8'))

    def test_unissued_or_modified_content_is_rejected(self):
        job = load(ROOT / self.job)
        message = json.loads(job['message'])
        message['空间与动作']['接口'][0]['附录'] = '注入任意历史'
        save(ROOT / self.job, job | dict(message=encode(message)))
        with self.assertRaises(ValueError):
            run('prepare', self.job, self.folder)
        self.index.unlink()
        with self.assertRaises(ValueError):
            run('prepare', self.job, self.folder)
        self.assertFalse(self.target.exists())

    def test_ordinary_four_jobs_and_binding_to_identical_reframed_jobs(self):
        visit = dict(entry='d005', goal='d006', abilities=[], mission=dict(primary='explore'))
        save(self.root / 'visit.json', visit)
        save(self.root / 'questions.json', dict.fromkeys('0123', ''))
        stem = self.base + '/ordinary'
        work_lenses.run(Namespace(folder=stem, room='P06', contract=self.base + '/visit.json',
                                  questions=self.base + '/questions.json'))
        first = stem + '/0.json'
        second = stem + '/1.json'
        self.assertEqual(load(ROOT / first), load(ROOT / second))
        run('prepare', first, self.folder)
        run('verify', first, self.folder)
        self.assertIn('房间意图', load(self.target / 'brief.json'))
        with self.assertRaises(ValueError):
            run('verify', second, self.folder)

    def test_history_extra_keys_and_wrong_role_even_with_matching_digest(self):
        job = load(ROOT / self.job)
        message = json.loads(job['message'])
        read = message['只读入口']
        invalid = [dict(fork_turns='all'), dict(history=[]), dict(message='{}')]
        for extra in (dict(附录='extra'), dict(只读入口=read + ['x']), dict(只读入口=read[::-1]),
                      dict(只读入口=[read[0], '../SKILL.md'])):
            invalid.append(dict(message=encode(message | extra)))
        for patch in invalid:
            save(ROOT / self.job, job | patch)
            save(self.index, load(self.index) | hashes([self.job]))
            with self.assertRaises(ValueError):
                run('prepare', self.job, self.folder)
        self.assertFalse(self.target.exists())

    def test_reject_aliases_and_cross_task_reuse(self):
        (self.root / 'alias').symlink_to(self.root / 'jobs')
        for job, folder in ((self.job.replace('/jobs/', '/alias/'), self.folder),
                            (self.job, self.base + '/jobs/session'), (self.job, 'build/elsewhere'),
                            (self.job, self.base + '/../session'), (str(ROOT / self.job), self.folder)):
            with self.assertRaises(ValueError):
                run('prepare', job, folder)
        run('prepare', self.job, self.folder)
        with self.assertRaises(ValueError):
            run('prepare', self.job, self.folder)
        with self.assertRaises(ValueError):
            run('verify', self.base + '/jobs/1.json', self.folder)
        self.receipt.write_text('{}')
        with self.assertRaises(ValueError):
            run('verify', self.job, self.folder)

    def test_tampering_extra_entries_and_links(self):
        run('prepare', self.job, self.folder)
        extra = self.target / '.hidden'
        extra.mkdir()
        with self.assertRaises(ValueError):
            run('verify', self.job, self.folder)
        extra.rmdir()
        copy = self.target / 'flow.md'
        copy.write_bytes(b'changed')
        with self.assertRaises(ValueError):
            run('verify', self.job, self.folder)
        backup = self.root / 'copy'
        backup.write_bytes((ROOT / route('ideation')['flow']).read_bytes())
        for link in (copy.symlink_to, copy.hardlink_to):
            copy.unlink()
            link(backup)
            with self.assertRaises(ValueError):
                run('verify', self.job, self.folder)


if __name__ == '__main__':
    unittest.main()

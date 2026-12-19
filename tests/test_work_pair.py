"""Open two-author comparison from real world facts, with synthetic art and judgments."""
import sys
import tempfile
import unittest
from argparse import Namespace
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from dispatch import ROOT, encode, hashes, load, save
import work_dual as dual
import work_isolate as isolate
import work_pair as pair
import work_room_queue as queue
import work_selection as selection
import work_spatial as spatial


class Pair(unittest.TestCase):
    def setUp(self):
        (ROOT/'build').mkdir(exist_ok=True)
        tmp = tempfile.TemporaryDirectory(dir=ROOT/'build')
        self.addCleanup(tmp.cleanup)
        self.dir = Path(tmp.name)
        self.base = self.dir.relative_to(ROOT).as_posix()
        self.contract = dict(entry='d004', goal='d005', abilities=[], mission=dict(primary='play'))
        save(self.dir/'contract.json', self.contract)
        save(self.dir/'public.json', {'共同事实': '三口可往返。'})
        (self.dir/'climate.txt').write_text('天高云淡。')
        (self.dir/'intent.md').write_text('内部判断')

    def q(self, *args):
        return queue.run(queue.parser().parse_args([self.base + '/queue', *args]))

    def test_scoped(self):
        for flags in ([], ['--contrast','--wait-user']):
            with self.assertRaises(ValueError):
                self.q('init', 'P05', '--kind', 'open', '--count', '2', '--pair', *flags)
        (self.dir/'climate.txt').write_text('P05 旧稿')
        with self.assertRaises(ValueError):
            pair.issue(self.base, 'P05')
        (self.dir/'climate.txt').write_text('天晴。')
        save(self.dir/'contract.json', dict(self.contract, mission={}))
        with self.assertRaises(ValueError):
            pair.issue(self.base, 'P05')

    def test_issue_and_review(self):
        self.q('init', 'P05', '--kind', 'open', '--count', '2', '--pair', '--wait-user')
        pair.issue(self.base, 'P05')
        with self.assertRaises(ValueError):
            pair.issue(self.base, 'P05')
        drafts, briefs = [], []
        for n in range(2):
            for op in ('prepare','verify'):
                isolate.run(op, f'{self.base}/jobs/{n}.json', f'{self.base}/desk{n}')
            briefs.append(load(self.dir/f'desk{n}/brief.json'))
            draft = self.dir/f'art{n}.md'
            draft.write_text(f'有岸 {n}\n---\n动作 {n}')
            draft.with_suffix('.svg').write_text(
                f'<svg viewBox="0 0 1900 1425" xmlns="http://www.w3.org/2000/svg"><circle cx="5" cy="2" r="{n+1}"/></svg>')
            drafts.append(draft.relative_to(ROOT).as_posix())
        idx = next(i for i, b in enumerate(briefs) if '成熟事实' in b)
        self.assertEqual(briefs[idx].pop('成熟事实'), [r['fact'] for r in load(ROOT/pair.CATALOG)])
        self.assertEqual(*briefs)
        self.assertEqual(briefs[0]['游戏能力'], pair.GAMEPLAY)
        group = self.base + '/group'
        spatial.run(spatial.parser().parse_args([group,'freeze','P05',*drafts,
                                                '--contract',self.base+'/contract.json','--counter']))
        self.q('bind', group)
        initial = self.base + '/initial'
        isolate.run('prepare', group, initial, True)
        isolate.run('verify', group, initial, True)
        notes = {'01':'左侧', '02':'右侧'}
        save(self.dir/'first.json', notes)
        selection.run(Namespace(folder=group, action='observe', observation=encode(notes)))
        dual.run(self.base, 'prepare', actors=dual.assign('r','s',['a','b']))
        for role, who in [('region','s'),('room','r')]:
            brief = load(self.dir/role/'brief.json')
            self.assertEqual(brief['游戏能力'], pair.GAMEPLAY)
            for hidden in ('内部判断','成熟事实','P05','repertoire.json'):
                self.assertNotIn(hidden, encode(brief))
            save(self.dir/f'{role}.json', dict(readings=notes, preference='未定', reason=role,
                 risk='空档', verdicts={'01':'待验甲','02':'待验乙'}))
            dual.run(self.base, 'seal', side=role, actor=who)
        self.assertFalse(dual.run(self.base, 'verify')['selected'])
        self.assertEqual('revealed', self.q('status')['stage'])
        self.assertFalse((self.dir/'group/selected.json').exists())
        (self.dir/'intent.md').write_text('变更')
        with self.assertRaises(ValueError):
            pair.verify(self.base)
        (self.dir/'intent.md').write_text('内部判断')
        copied = self.dir/'desk0/brief.json'
        raw = copied.read_bytes()
        copied.write_bytes(raw + b' ')
        with self.assertRaises(ValueError):
            pair.verify(self.base)
        copied.write_bytes(raw)
        # Even a new digest of an otherwise valid second job cannot conceal a duplicated treatment.
        job = self.dir/f'jobs/{1-idx}.json'
        job.write_bytes((self.dir/f'jobs/{idx}.json').read_bytes())
        manifest = self.dir/'jobs.manifest.json'
        save(manifest, load(manifest) | hashes([job.relative_to(ROOT).as_posix()]))
        with self.assertRaisesRegex(ValueError,'恰有一份'):
            pair.verify(self.base)

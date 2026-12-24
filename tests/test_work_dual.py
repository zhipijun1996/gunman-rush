"""Two advisory readings bound to the actual issued packet and diagrams."""
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'tools'))
from dispatch import ROOT, encode, load, save
import work_dual as dual
import work_isolate
import work_lenses
import work_selection
import work_spatial
from argparse import Namespace


def dummy(text, codes=dual.CODES):
    return {i: text + i for i in sorted(codes)}


class Dual(unittest.TestCase):
    def test_distinct_roles_and_complete_notes(self):
        with self.assertRaises(ValueError):
            dual.assign('one','two',['one','a','b','c'])
        with self.assertRaises(ValueError):
            dual.assign('two','two',list('abcd'))
        with self.assertRaises(ValueError):
            dual.check_report(dict(readings=dummy('a'), preference='x', reason='-', risk=''))
        with self.assertRaises(ValueError):
            dual.check_readings(dict.fromkeys(dual.CODES,'copy'))

    def test_pair_requires_individual_judgments(self):
        for authors in (['a'], list('abc'), list('abcde'), ['a', 'a'], ['one', 'other']):
            with self.subTest(authors=authors), self.assertRaises(ValueError):
                dual.assign('one', 'two', authors)
        codes = dual.PAIR_CODES
        report = dict(readings=dummy('a', codes), preference='全退', reason='text', risk='pending')
        with self.assertRaises(ValueError):
            dual.check_report(report, codes)
        for verdicts in (None, {'01': 'a'}, {'01': 'a', '03': 'b'}, dummy('a'),
                         {'01': 'a', '02': ' '}, {'01': 'a', '02': ' a '}):
            with self.subTest(verdicts=verdicts), self.assertRaises(ValueError):
                dual.check_report(dict(report, verdicts=verdicts), codes)
        dual.check_report(dict(report, verdicts=dummy('退回理由', codes)), codes)
        with self.assertRaises(ValueError):
            dual.check_report(dict(report, readings=dummy('a'), verdicts=dummy('退回理由')))

    def workspace(self):
        (ROOT/'build').mkdir(exist_ok=True)
        tmp=tempfile.TemporaryDirectory(dir=ROOT/'build')
        self.addCleanup(tmp.cleanup)
        work=Path(tmp.name)
        return work, work.relative_to(ROOT).as_posix()

    def freeze(self, work, base, count):
        drafts=[]
        for i in range(count):
            path=work/f'draft{i}.md'
            path.write_text(f'轮廓 {i}\n---\n尝试 {i}\n')
            path.with_suffix('.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1900 1425"><circle cx="20" cy="15" r="{i+1}"/></svg>')
            drafts.append(path.relative_to(ROOT).as_posix())
        group=base+'/group'
        work_spatial.run(work_spatial.parser().parse_args([group,'freeze','P05',*drafts,
                                                           '--contract',base+'/contract.json','--counter']))
        return group

    def test_pair_snapshot(self):
        work, base = self.workspace()
        contract = dict(entry='d004', goal='d005', abilities=[], mission=dict(primary='play'))
        save(work/'contract.json', contract)
        group = self.freeze(work, base, 2)
        actors = dual.assign('one', 'two', ['a', 'b'])
        first = dummy('first', dual.PAIR_CODES)
        save(work/'first.json', first)
        with self.assertRaisesRegex(ValueError, '初读'):
            dual.run(base, 'prepare', actors=actors)
        work_selection.run(Namespace(folder=group, action='observe', observation=encode(first)))
        with self.assertRaisesRegex(ValueError, '候选数'):
            dual.run(base, 'prepare', actors=dual.assign('one', 'two', list('abcd')))
        for wrong in (dummy('first'), dummy('changed', dual.PAIR_CODES)):
            save(work/'first.json', wrong)
            with self.assertRaises(ValueError):
                dual.run(base, 'prepare', actors=actors)
        save(work/'first.json', first)
        save(work/'contract.json', dict(contract, mission=dict(primary='play', before='peak')))
        with self.assertRaisesRegex(ValueError, '同版开放玩法合同'):
            dual.run(base, 'prepare', actors=actors)
        save(work/'contract.json', contract)
        _, common, _ = work_spatial.ideation('P05', contract)
        common.update(游戏能力='公共能力', 成熟事实='private', 可选问题='private')
        # Check the delivery allow-list independently of the pair issuer.
        with patch('work_pair.verify', return_value=(common, {})) as verify:
            dual.run(base, 'prepare', actors=actors)
            verify.assert_called_with(base)
            for side in dual.ROLES:
                packet = load(work/side/'brief.json')
                self.assertEqual(packet['游戏能力'], '公共能力')
                for word in ('private', 'first01', 'P05'):
                    self.assertNotIn(word, encode(packet))
            report = dict(readings=dummy('room', dual.PAIR_CODES), preference='全退', reason='text', risk='pending')
            save(work/'room.json', report)
            with self.assertRaisesRegex(ValueError, 'verdicts'):
                dual.run(base, 'seal', side='room', actor='one')
            self.assertFalse((work/'room.seal.json').exists())

    def test_real_blind_handoff(self):
        work, base = self.workspace()
        focus=['free','action','space','world']
        plan=dict(climate='风平草暖。', lanes=[dict(focus=k, question='') for k in focus])
        save(work/'plan.json',plan)
        save(work/'contract.json',dict(entry='d004',goal='d005',abilities=[]))
        save(work/'public.json',{'共同事实':'可往返。'})
        (work/'intent.md').write_text('private intent')
        work_lenses.run(Namespace(folder=base+'/jobs', room='P05', contract=base+'/contract.json',
                                  variety=base+'/plan.json', facts=base+'/public.json', questions=None))
        group=self.freeze(work, base, 4)
        work_isolate.run('prepare',group,base+'/initial',True)
        actors=dual.assign('one','two',list('abcd'))
        with self.assertRaises(ValueError):
            dual.run(base,'prepare',actors=actors)
        save(work/'first.json',dummy('first'))
        work_selection.run(Namespace(folder=group,action='observe',observation=encode(dummy('first'))))
        dual.run(base,'prepare',actors=actors)
        messages=[load(work/side/'brief.json') for side in dual.ROLES]
        self.assertEqual(messages[0]['候选'],messages[1]['候选'])
        for msg in messages:
            self.assertEqual('可往返。',msg['共同事实'])
            for word in ('private intent','可选问题','游戏能力','first01','P05'):
                self.assertNotIn(word,encode(msg))
        for side in dual.ROLES:
            save(work/(side+'.json'),dict(readings=dummy(side),preference='open',reason='text',risk='pending'))
        with self.assertRaises(ValueError):
            dual.run(base,'seal',side='room',actor='two')
        # The second director may still be typing. The first seal must never parse that draft.
        private = work/'region.json'
        report = private.read_bytes()
        private.write_bytes(b'{')
        dual.run(base,'seal',side='room',actor='one')
        with self.assertRaisesRegex(ValueError, '尚未齐全'):
            dual.run(base,'verify')
        private.write_bytes(report)
        with self.assertRaises(ValueError):
            dual.run(base,'seal',side='room',actor='one')
        dual.run(base,'seal',side='region',actor='two')
        self.assertFalse(dual.run(base,'verify')['selected'])
        self.assertEqual('revealed',load(work/'group/group.json')['round'])
        self.assertFalse((work/'group/selected.json').exists())
        # A duplicate opinion with different indentation still fails.
        original = private.read_bytes()
        seal = work/'region.seal.json'
        sealed = seal.read_bytes()
        private.write_bytes((work/'room.json').read_bytes() + b' ')
        seal.unlink()
        dual.run(base, 'seal', side='region', actor='two')
        with self.assertRaisesRegex(ValueError, '完全相同'):
            dual.run(base, 'verify')
        private.write_bytes(original)
        seal.write_bytes(sealed)
        for name in ('room.json','region/flow.md','first.json','public.json','intent.md','group/outline/02.svg'):
            file=work/name
            raw=file.read_bytes()
            file.write_bytes(raw+b' ')
            with self.subTest(name=name), self.assertRaises(ValueError):
                dual.run(base,'verify')
            file.write_bytes(raw)


if __name__=='__main__':
    unittest.main()

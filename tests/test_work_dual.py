"""Two advisory readings bound to the actual issued packet and diagrams."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'tools'))
from dispatch import ROOT, encode, load, save
import work_dual as dual
import work_isolate
import work_lenses
import work_selection
import work_spatial
from argparse import Namespace


def dummy(text):
    return {i: text + i for i in sorted(dual.CODES)}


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

    def test_real_blind_handoff(self):
        (ROOT/'build').mkdir(exist_ok=True)
        tmp=tempfile.TemporaryDirectory(dir=ROOT/'build')
        self.addCleanup(tmp.cleanup)
        work=Path(tmp.name)
        base=work.relative_to(ROOT).as_posix()
        focus=['free','action','space','world']
        plan=dict(climate='风平草暖。', lanes=[dict(focus=k, question='') for k in focus])
        save(work/'plan.json',plan)
        save(work/'contract.json',dict(entry='d004',goal='d005',abilities=[]))
        save(work/'public.json',{'共同事实':'可往返。'})
        (work/'intent.md').write_text('private intent')
        work_lenses.run(Namespace(folder=base+'/jobs', room='P05', contract=base+'/contract.json',
                                  variety=base+'/plan.json', facts=base+'/public.json', questions=None))
        drafts=[]
        for i in range(4):
            path=work/f'draft{i}.md'
            path.write_text(f'轮廓 {i}\n---\n尝试 {i}\n')
            path.with_suffix('.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1900 1425"><circle cx="20" cy="15" r="{i+1}"/></svg>')
            drafts.append(path.relative_to(ROOT).as_posix())
        group=base+'/group'
        work_spatial.run(work_spatial.parser().parse_args([group,'freeze','P05',*drafts,
                                                           '--contract',base+'/contract.json','--counter']))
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

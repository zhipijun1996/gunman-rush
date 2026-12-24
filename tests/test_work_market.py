"""M11 choice evidence, staged knowledge and isolated commission packets."""
import json
import sys
from tempfile import TemporaryDirectory
from pathlib import Path
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from work_market import BOOK, CATALOG, fingerprint, library, parse, read, report, room_refs


class Market(unittest.TestCase):
    def setUp(self):
        self.book, self.catalog = read(BOOK), read(CATALOG)
        self.book['choices'] = []
        self.header = '风铃平原 ' + self.catalog['edition'] + '\n'
        self.req = dict(room='P19', mode='free', source='测试', quote='自由发挥')
        self.a, self.b = [x['title'] for x in self.catalog['ideas'][:2]]

    def vote(self, ticket):
        self.book['choices'].append(dict(fingerprint=fingerprint(self.catalog),
                                         source='测试', quote='回传', ballot=self.header + ticket))

    def test_kept(self):
        out = report(self.book, self.catalog, 'P02')
        self.assertEqual(out['proposals'], 5)
        self.assertTrue({'reed','porter','parasol'} <= out['kept'].keys())
        self.assertNotIn('preferences', out)
        self.assertNotIn('quote', str(out))
        self.assertFalse(report(self.book, self.catalog)['preferences'])
        self.assertTrue(out['room']['stage'])

    def test_draft_choices(self):
        ticket = f'01 喜欢 {self.a} ｜ 原话\n02 有潜力 {self.b}\n整体 ｜ 其它'
        self.assertEqual(parse(self.header + ticket, self.catalog)['01']['note'], '原话')
        with self.assertRaises(ValueError):
            room_refs('P19', dict(self.req, ideas=['01']), self.book, self.catalog)
        self.vote(ticket)
        facts, prefs = library(self.book, self.catalog)
        self.assertEqual(facts['01']['stage'], '已选创意')
        self.assertNotIn('02', facts)
        self.assertEqual(prefs['整体'], '其它')
        refs = room_refs('P19', dict(self.req, ideas=['01']), self.book, self.catalog)
        self.assertEqual(set(refs[0]), {'阶段', '设想'})
        self.assertEqual(refs[0]['设想'], self.catalog['ideas'][0]['hook'])
        self.vote(f'01 未选 {self.a} ｜ 仅备注')
        self.assertIn('01', library(self.book, self.catalog)[0])
        self.vote(f'01 不考虑 {self.a}')
        self.assertNotIn('01', library(self.book, self.catalog)[0])
        self.catalog['ideas'][1]['play'] += '改动'
        with self.assertRaises(ValueError):
            library(self.book, self.catalog)

    def test_reject(self):
        line = '01 喜欢 ' + self.a
        for sample in ['', '风铃平原 P-M11-0\n' + line, self.header, self.header + line + '错',
                       self.header + line + '\n' + line, self.header + '99 喜欢 虚构',
                       self.header + '01 通过 ' + self.a]:
            with self.subTest(sample=sample), self.assertRaises(ValueError):
                parse(sample, self.catalog)
        for update in [dict(room='P18'),dict(quote=''),dict(source=' '),dict(mode='auto'),
                       dict(ideas=['parasol']*2),dict(ideas=['02'])]:
            with self.subTest(update=update), self.assertRaises(ValueError):
                room_refs('P19', dict(self.req, **update), self.book, self.catalog)

    def test_collect(self):
        from work_ideas import prepare, freeze
        with TemporaryDirectory() as tmp:
            root = Path(tmp) / 'new'
            prepare(root, b'common', [b'from_one', b'from_two'])
            packet = root / 'brief/s01.txt'
            content = packet.read_bytes()
            self.assertIn(b'from_one', content)
            self.assertNotIn(b'from_two', content)
            keys = ('title','play','twist','hook','art','risk')
            entry = dict.fromkeys(keys, '测试')
            for n in (1, 2):
                path = root / f'authors/s{n:02}.json'
                path.write_text(json.dumps([dict(entry, title=str(i)) for i in range(n)]))
            packet.write_bytes(b'changed')
            with self.assertRaises(ValueError):
                freeze(root)
            packet.write_bytes(content)
            path.write_text(json.dumps([dict(entry, author='identity')]))
            with self.assertRaises(ValueError):
                freeze(root)
            path.write_text(json.dumps([entry, entry]))
            freeze(root)
            drafts = json.loads((root / 'review/raw.json').read_text())
            mapping = json.loads((root / 'private.json').read_text())
            self.assertEqual(len(drafts), 3)
            self.assertEqual(set(mapping), {x['id'] for x in drafts})
            self.assertTrue(all(set(x) == {'id', *keys} for x in drafts))
            with self.assertRaises(FileExistsError):
                freeze(root)

    def test_delivery(self):
        from hashlib import sha256
        from work_market import ROOT
        folder = (ROOT / CATALOG).parent
        seal = read(folder / 'bundle.json')
        proof = read(folder / 'verification.json')
        self.assertEqual(sha256((ROOT / CATALOG).read_bytes()).hexdigest(), seal['catalog'])
        self.assertEqual(seal['edition'], self.catalog['edition'])
        self.assertEqual(set(seal['art']), {x['id'] + suffix for x in self.catalog['ideas']
                                            for suffix in ('a','b')})
        self.assertEqual(len(set(seal['art'].values())), len(seal['art']))
        interaction = read(folder / 'extras.json')
        self.assertFalse(proof['errors'] or interaction['errors'])
        self.assertEqual(interaction['digest'], proof['digest'])
        self.assertTrue(all(interaction[k] for k in ('storageDenied', 'touchSwipe', 'replay',
                                                      'freeze', 'rapidSwitch', 'autoOnce')))
        self.assertTrue(all(x['frames'] == 2 * len(self.catalog['ideas']) for x in proof['cases']))
        self.assertEqual(proof['digest'], seal['digest'])
        self.assertTrue(all(x['seen'] == len(self.catalog['ideas']) and x['retained']
                            for x in proof['cases']))
        self.assertTrue(any(x['width'] <= 390 for x in proof['cases']))

    def test_mobile_build(self):
        from idea_shelf.build import render
        with TemporaryDirectory() as tmp:
            image = Path(tmp) / '01.svg'
            image.write_text('<svg viewBox="0 0 800 420"/>')
            idea = dict(self.catalog['ideas'][0], title='</script>')
            page = render(dict(edition='test', ideas=[idea]), image.parent, '测试', '', '0')
            self.assertNotIn('风铃平原', page)
            self.assertNotIn('/*DATA*/', page)
            self.assertIn('data:image/svg+xml;base64,', page)
            self.assertIn(r'\u003c/script>', page)

    def test_archived_vote_cannot_cross_batches(self):
        from work_market import ARCHIVE, index
        old = read(ARCHIVE + '/catalog.json')
        decision = read(ARCHIVE + '/decision.json')
        self.assertEqual(fingerprint(old), decision['fingerprint'])
        self.assertEqual(decision['opinion'], 'reject_all')
        with self.assertRaises(ValueError):
            parse('风铃平原 ' + old['edition'] + '\n01 喜欢 ' + self.a, self.catalog)
        with self.assertRaises(ValueError):
            index(dict(self.catalog, ideas=self.catalog['ideas'][:-1]))
        self.assertNotEqual(self.catalog['edition'], old['edition'])

    def test_pair_privacy(self):
        from idea_shelf.build import render
        with TemporaryDirectory() as tmp:
            root = Path(tmp)
            first = b'<svg viewBox="0 0 800 420"/>'
            (root / '01a.svg').write_bytes(first)
            (root / '01b.svg').write_bytes(first)
            card = dict(self.catalog['ideas'][0], risk='internal-note', art='private-text')
            batch = dict(edition='test', ideas=[card])
            with self.assertRaises(ValueError):
                render(batch, root, '测试', '', '0', paired=True)
            (root / '01b.svg').write_text('<svg viewBox="0 0 800 420"><g/></svg>')
            page = render(batch, root, '测试', '', '0', paired=True)
            self.assertNotIn('internal-note', page)
            self.assertNotIn('private-text', page)
            self.assertNotIn('风铃平原', page)
            self.assertEqual(page.count('data:image/svg+xml;base64,'), 2)

    def test_previous_round_and_current_rules(self):
        from work_market import ARCHIVE
        previous = read(ARCHIVE + '/second/catalog.json')
        decision = read(ARCHIVE + '/second/decision.json')
        self.assertEqual(previous['edition'], decision['edition'])
        original = decision['choices'][0]
        self.assertEqual(fingerprint(previous), original['fingerprint'])
        votes = parse(original['ballot'], previous)
        self.assertEqual(votes['05']['mood'], '喜欢')
        self.assertEqual(votes['02']['mood'], '有潜力')
        with self.assertRaises(ValueError):
            parse(original['ballot'], self.catalog)
        self.assertEqual(self.book['edition'], 'P-M11-3')
        from work_market import ROOT
        rules = read((ROOT / CATALOG).parent / 'retained.json')
        self.assertEqual(rules, [{k: item[k] for k in ('name','rule','kind') if k in item}
                                 for item in self.book['kept']])
        info = report(self.book, self.catalog)
        self.assertEqual(set(info['kept']), {'reed', 'porter', 'parasol', 'wind', 'hopper'})
        self.assertEqual([r['key'] for r in info['reserve']], ['stilt'])
        for key in ('stilt', '05', '02'):
            with self.assertRaises(ValueError):
                room_refs('P19', dict(self.req, ideas=[key]), self.book, self.catalog)
        refs = room_refs('P19', dict(self.req, ideas=['wind', 'hopper']), self.book, self.catalog)
        self.assertEqual([r['类别'] for r in refs], ['环境机制', '区域独有怪物'])
        self.assertIn('起跳', refs[1]['设想'])
        self.assertIn('地面受击', refs[1]['设想'])
        self.assertNotIn('落地', refs[1]['设想'])
        self.assertTrue(all(r['阶段'] == '已选创意' for r in refs))
        self.assertNotIn('reserve', report(self.book, self.catalog, 'P19'))

    def test_cross_region_reserve(self):
        from work_market import transfer_rules
        book = read(BOOK)
        facts, votes = library(book, self.catalog)
        entries = transfer_rules(book, self.catalog)
        self.assertEqual(len(entries), 6)
        self.assertEqual({e['key'] for e in entries}, {e['key'] for e in book['reserve']})
        self.assertEqual({e['id'] for e in book['reserve'] if e['edition'] == book['edition']},
                         {k for k, v in votes.items() if k != '整体' and v['mood'] == '有潜力'})
        for entry in entries:
            self.assertEqual(set(entry), {'key', 'rule', 'need', 'limit'})
            self.assertNotIn(entry['key'], facts)
            with self.assertRaises(ValueError):
                room_refs('P19', dict(self.req, ideas=[entry['key']]), book, self.catalog)
        self.book = book
        self.vote(f'02 不考虑 {self.b}')
        remaining = transfer_rules(self.book, self.catalog)
        self.assertEqual(len(remaining), 5)
        self.assertIn('stilt', {x['key'] for x in remaining})

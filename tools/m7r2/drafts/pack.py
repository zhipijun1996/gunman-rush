#!/usr/bin/env python3
"""Publishable static bundle from four handoff SVGs plus their authors' text."""
import argparse
import hashlib
import json
import math
import re
import shlex
import subprocess
import sys
from pathlib import Path
from string import Template
from tempfile import TemporaryDirectory

from lxml import etree, html

HERE = Path(__file__).resolve().parent
IDS = ['01', '02', '03', '04']
EDITIONS = {
    'r2': dict(title='四份整房初稿', badge='整房初稿',
               intro='侧视 · 早期房间 · 从右往左走，也可反走<br>基础跳跃 ＋ 定向反冲'),
    'r3': dict(title='第三轮 · 四份整房草稿', badge='第三轮',
               intro='首访从右向左 · 四份匿名草稿，编号不分先后'),
    'r4': dict(title='第四轮 · 四份整房草稿', badge='第四轮',
               intro='首访从右向左 · 编号不分先后'),
}
R4_ORIGINALS = {'01', '04'}


def require(test, message):
    if not test:
        raise ValueError(message)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def inspect_svg(data):
    xml = etree.fromstring(data, etree.XMLParser(resolve_entities=False, no_network=True))
    require(xml.tag == '{http://www.w3.org/2000/svg}svg', 'Expected SVG')
    require(not xml.getroottree().docinfo.doctype and b'<?xml-stylesheet' not in data,
            'Unexpected SVG doctype or stylesheet')
    for node in xml.iter():
        if not isinstance(node.tag, str):
            continue
        require(etree.QName(node).localname not in {'script', 'foreignObject', 'iframe'},
                'Active content in SVG')
        for key, attr in node.attrib.items():
            key = etree.QName(key).localname.lower()
            require(not key.startswith('on') and (key != 'href' or attr.startswith('#')),
                    'Nonlocal reference or event in SVG')
    require(not re.search(rb"""@import|url\(\s*['"]?(?:https?:|//|data:)""", data, re.I),
            'External resource in SVG')
    if xml.get('viewBox'):
        _, _, w, h = map(float, re.split(r'[\s,]+', xml.get('viewBox').strip()))
    else:
        w, h = [float(xml.get(key).removesuffix('px')) for key in ('width', 'height')]
    require(all(math.isfinite(n) and n > 0 for n in [w, h]), 'Invalid drawing bounds')
    return w, h


def markdown(data):
    # Disable smart punctuation, generated anchors, raw HTML and automatic URLs.
    result = subprocess.check_output([
        'pandoc', '--from=gfm-raw_html-gfm_auto_identifiers-autolink_bare_uris-emoji-yaml_metadata_block',
        '--to=html5', '--wrap=none'], input=data).decode().strip()
    require(result, 'Missing author text')
    block = html.fragment_fromstring(result, create_parent='section')
    require(not block.xpath('.//script|.//img|.//a|.//iframe|.//*[@id]'),
            'Unexpected embedded content or links in author text')
    return result


def validate(site, manifest):
    files = {'index.html', *(i + '.svg' for i in IDS)}
    require({p.name for p in site.iterdir()} == files, 'Unexpected public files')
    doc = html.fromstring((site / 'index.html').read_text())
    require(len(doc.xpath('//script')) == 1 and not doc.xpath('//script/@src'), 'Script count')
    subprocess.run(['node', '--check'], input=doc.find('.//script').text.encode(), check=True)
    ids = doc.xpath('//@id')
    require(len(ids) == len(set(ids)), 'Duplicate control IDs')
    require(len(doc.xpath('//nav/a')) == len(doc.xpath('//article')) == 4, 'Incomplete review')
    require(doc.xpath('//div[@id="notes"]/@hidden') and not doc.xpath('//dialog/@open'),
            'All notes and the viewer must be closed initially')
    require(not doc.xpath('//*[@src and not(self::img)]'), 'Unexpected embedded content')
    for i in IDS:
        source = i + '.svg'
        card, = doc.xpath(f'//nav/a[@data-id="{i}"]')
        require(card.get('href') == source and card.xpath('./img/@src') == [source],
                f'Bad direct link or preview {i}')
        require(sha((site / source).read_bytes()) == manifest['inputs']['outline/' + source],
                f'Original SVG changed {i}')
        article, = doc.xpath(f'//article[@data-id="{i}"]')
        require('hidden' in article.attrib and article.text_content().strip(),
                f'Bad notes {i}')
    require([a.get('data-id') for a in doc.xpath('//article')] == IDS ==
            [a.get('data-id') for a in doc.xpath('//nav/a')], 'Order mismatch')


def build(source, output, edition='r2'):
    site = output / 'dist' / edition
    site.mkdir(parents=True)
    manifest = dict(route=f'/{edition}/', source=str(source.resolve()), command=shlex.join(sys.orig_argv),
                    inputs={}, dimensions={}, files={}, tools={})
    cards, articles = [], []

    def read(path):
        data = (source / path).read_bytes()
        manifest['inputs'][path] = sha(data)
        return data

    for i in IDS:
        svg = read(f'outline/{i}.svg')
        w, h = inspect_svg(svg)
        (site / f'{i}.svg').write_bytes(svg)
        manifest['dimensions'][i] = [w, h]
        number = f'<b>{i}</b>'
        if edition == 'r4':
            if i in R4_ORIGINALS:
                kind, label = 'new', '<span>全新</span>原创'
            else:
                kind, label = 'reference', '<span>第三轮</span>原样对照'
            number = f'<span class="origin {kind}">{number}<small>{label}</small></span>'
        cards.append(f'''    <a class="card" data-id="{i}" data-ratio="{w / h}" href="{i}.svg">
      {number}<img src="{i}.svg" alt="第 {i} 份整房原稿">
      <svg aria-hidden="true"><use href="#chevron"/></svg>
    </a>''')
        text = '\n<hr>\n'.join(f'<h2>{label}</h2>\n' + markdown(read(f'{folder}/{i}.md'))
                                 for folder, label in [('outline', '空间'), ('details', '玩法')])
        articles.append(f'      <article data-id="{i}" hidden>\n{text}\n      </article>')
    assets = ['pack.py', 'index.html.in', 'screen.css', 'viewer.js']
    css = (HERE / 'screen.css').read_text()
    if edition == 'r4':
        css += (HERE / 'r4.css').read_text()
        assets.append('r4.css')
    page = Template((HERE / 'index.html.in').read_text()).substitute(
        css=css, js=(HERE / 'viewer.js').read_text(),
        cards='\n'.join(cards), notes='\n'.join(articles), **EDITIONS[edition])
    (site / 'index.html').write_text(page)
    validate(site, manifest)
    manifest['files'] = {p.name: sha(p.read_bytes()) for p in sorted(site.iterdir())}
    manifest['tools'] = {name: sha((HERE / name).read_bytes()) for name in assets}
    (output / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('reader', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--edition', choices=EDITIONS, default='r2')
    args = parser.parse_args()
    require(not args.output.exists(), 'Choose a new output directory')
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=args.output.parent) as tmp:
        result = Path(tmp) / 'bundle'
        build(args.reader, result, args.edition)
        result.rename(args.output)
    print('PASS', args.output / 'dist' / args.edition, 'original SVG hashes, links, notes and JS syntax')

"""Render a self-contained mobile reader from a curated catalog and trusted SVG files."""
import argparse
import base64
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET


def read_frame(path):
    data = path.read_bytes()
    svg = ET.fromstring(data)
    if svg.attrib.get('viewBox') != '0 0 800 420':
        raise ValueError(f'请核对 {path.name} 的画布')
    return 'data:image/svg+xml;base64,' + base64.b64encode(data).decode()


def render(catalog, art, region, retained, count, paired=False):
    if not re.fullmatch(r'[\w·]+', region) or not re.fullmatch(r'[\w-]+', catalog['edition']):
        raise ValueError('请核对区域名和批次')
    if not re.fullmatch(r'[\w、· ]*', retained) or not re.fullmatch(r'\w+', count):
        raise ValueError('请核对保留条目')
    prefix = '另有' + count + '则已保留' if retained else ''
    template = Path(__file__).with_name('pair.html' if paired else 'page.html').read_text(encoding='utf-8')
    template = template.replace('{{region}}', region)
    for name, separator in [('retained', ' · '), ('retainedCompact', '　')]:
        template = template.replace('{{'+name+'}}', separator.join((prefix, retained)) if retained else '')
    images = []
    for n, item in enumerate(catalog['ideas'], 1):
        if item['id'] != f'{n:02}' or not all(item[k].strip() for k in
                ('title', 'hook', 'tag', 'play', 'twist', 'art', 'risk')):
            raise ValueError(f'请核对第 {n} 张卡片')
        if paired:
            frames = [read_frame(art / f'{n:02}{suffix}.svg') for suffix in ('a', 'b')]
            if frames[0] == frames[1]:
                raise ValueError('动作前后画面相同')
            images.append(frames)
        else:
            images.append(read_frame(art / f'{n:02}.svg'))
    if paired:
        public = ('id', 'title', 'tag', 'hook', 'play', 'twist')
        catalog = dict(edition=catalog['edition'],
                       ideas=[{k: item[k] for k in public} for item in catalog['ideas']])
    if not images:
        raise ValueError('缺卡片')
    for field, value in [('ART', images), ('DATA', catalog)]:
        content = json.dumps(value, ensure_ascii=False, separators=(',', ':')).replace('<', r'\u003c')
        template = template.replace('/*'+field+'*/', content)
    return template


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('catalog', type=Path)
    cli.add_argument('art', type=Path)
    cli.add_argument('out', type=Path)
    cli.add_argument('--region', required=True)
    cli.add_argument('--kept', default='')
    cli.add_argument('--count', default='0')
    cli.add_argument('--paired', action='store_true')
    args = cli.parse_args()
    page = render(json.loads(args.catalog.read_text(encoding='utf-8')), args.art,
                  args.region, args.kept, args.count, args.paired)
    args.out.write_text(page, encoding='utf-8')

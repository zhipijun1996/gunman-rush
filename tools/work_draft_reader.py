"""Export an anonymous, unranked reader before any director observation."""
import argparse
from xml.etree.ElementTree import ParseError

from dispatch import encode, load, local, require, single_writer
from work_spatial import check


def export(group, destination):
    require(group.startswith('build/') and destination.startswith('build/'), '使用 build/ 中的私有草稿目录')
    source = local(group + '/spatial.json')
    target = local(destination + '/outline').parent
    require(not target.exists() and source.parent not in target.parents, '送审使用独立的新目录')
    with single_writer(source):
        state = load(source)
        selection, _, rows = check(source.parent, state)
        require(selection.get('format') == 'concept' and selection['round'] == 'outline'
                and 'observation' not in state and 'region' not in state, '仅供匿名首稿直接送审')
        # Freeze already sanitized the drawings. Copy only bound documents, never metadata.
        copies = {}
        for code, row in rows.items():
            for part in ('outline', 'details'):
                copies[f'{part}/{code}.md'] = row[part].encode()
            copies[f'outline/{code}.svg'] = (source.parent / 'outline' / f'{code}.svg').read_bytes()
        target.mkdir(parents=True)
        for name, data in copies.items():
            path = target / name
            path.parent.mkdir(exist_ok=True)
            with path.open('xb') as stream:
                stream.write(data)
        return dict(batch=state['batch'], codes=sorted(rows), stage='outline')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('group')
    parser.add_argument('destination')
    args = parser.parse_args()
    try:
        print(encode(export(args.group, args.destination)))
    except (ValueError, KeyError, TypeError, OSError, ParseError) as exc:
        parser.error(str(exc))

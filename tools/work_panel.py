"""Pool two sealed, compatible four-draft batches without changing either one."""
import argparse
from xml.etree.ElementTree import ParseError

from dispatch import digest, encode, load, local, require, save, single_writer
import work_selection as selection
import work_spatial as spatial


def cohort(folder):
    require(folder.startswith('build/'), '仅从 build/ 封存批次复评')
    manifest = local(folder + '/spatial.json')
    state = load(manifest)
    group, _, rows = spatial.check(manifest.parent, state)
    require(group.get('format') == 'concept' and group['round'] == 'outline'
            and len(rows) == 4 and state['counter'] and '首访' in state['context'],
            '须使用有首访合同和独立主审的未评四案')
    pairs = {}
    for code, row in rows.items():
        image = spatial.drawing(local(folder + '/outline/' + code + '.svg'))
        pairs[digest(row)] = (row, image)
    return state, group, pairs


def combine(destination, left, right):
    require(destination.startswith('build/'), '使用单独的 build/ 目录')
    path = local(destination + '/spatial.json')
    root = path.parent
    require(all(local(f + '/spatial.json').parent not in (root, *root.parents)
                for f in (left, right)), '复评不可写入来源批次')
    sources = [cohort(f) for f in (left, right)]
    state, first, pairs = sources[0]
    _, second, extra = sources[1]
    require(all(first.get(k) == second.get(k) for k in
                ('room', 'facts', 'anonymous_space', 'spatial', 'intent', 'duties')),
            '复评仅限同房间、同来向、同进度、同使命')
    for key in pairs.keys() & extra.keys():
        require(pairs[key] == extra[key], '同一文字对应了不同图稿')
    merged = pairs | extra
    require(len(merged) == len({image for _, image in merged.values()}) ==
            len({row['outline'].strip() for row, _ in merged.values()}) == 6,
            '两批应恰有两份相同对照、六份不同图文')
    program = dict(state['program'], mode='panel', count=6)
    with single_writer(path):
        require(not any(root.iterdir()), '使用独立空目录')
        group = selection.archive(root, first['room'], [x[0] for x in merged.values()], 'concept')
        review = spatial.seal_drawings(root, group, {k: v[1] for k, v in merged.items()},
                                       program, state['context'], True)
        review['packets'] = {'outline': spatial.packet_digest(root, 'outline')}
        # This index is coordinator-only. Never send the group or its parent to a reviewer.
        review['origins'] = {new: {s['batch']: old for s, g, _ in sources
                                   for old, key in g['codes'].items() if key == code}
                             for new, code in group['codes'].items()}
        review['seal'] = digest(review)
        save(path, review)
    return dict(batch=review['batch'], count=6, stage='outline')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('destination', 'left', 'right'):
        parser.add_argument(name)
    try:
        print(encode(combine(**vars(parser.parse_args()))))
    except (OSError, ValueError, TypeError, KeyError, ParseError) as exc:
        parser.error(str(exc))

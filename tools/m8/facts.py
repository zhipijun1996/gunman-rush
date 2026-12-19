"""A shared, title-free regional commission, never a room ideation packet."""
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools.m69.source import load, locked_data


def duties():
    return {r['id']: {'hard':r['hard']} for r in json.loads((ROOT / "tools/m69/data/rooms.json").read_text())}


def facts():
    world, cards = load(), duties()
    _, tables, _ = locked_data()
    rows = {r['id']: r for r in tables['rooms']}
    yield "尺寸为外接框像素。W 壁攀，H 钩索，D 二段跳。门无锁仍可能受房内路径限制。下列仅为锁包条件，仍需现场主动取得或确认。商店与兑换货单另查。"
    for r in sorted(world['rooms'], key=lambda row: row['id']):
        i = r['id']
        yield f"\n{i} {r['w']:g}×{r['h']:g} " + ''.join(cards[i]['hard'])
        for z in rows[i]['zone_links']:
            if z['requires'] or z.get('reverse_requires'):
                yield f"  内部 {z['from']}→{z['to']} 需 {z['requires']}，返回 {z.get('reverse_requires',[])}"
        for k in ['coin_caches', 'rewards']:
            for item in tables[k]:
                if item['room'] == i and item.get('delivery_mode') not in ('purchase', 'exchange'):
                    what = f"金币{item['amount']}" if k=='coin_caches' else item.get('display_name') or item['id']
                    gates = '、'.join(item['requires']) or '无额外能力条件'
                    yield f"  {what}（{gates}）"
    yield "\n门段两端与门槛（首开方向以标注为准）"
    for e in world['doors']:
        yield "{id} {a}{side_a}—{b}{side_b} {gate}".format(**e).rstrip()


if __name__ == '__main__':
    print('\n'.join(facts()))

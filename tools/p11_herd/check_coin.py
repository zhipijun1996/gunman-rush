"""Check every frame of a fresh or previously paid P11 route."""
from math import hypot


def check_coin(rows, *, paid=False):
    for row in rows:
        tick = row['tick']
        for event in row['events']:
            if event['kind'] != 'coin':
                continue
            if paid or event['data'] != {'id': 'drop_p11:herd', 'amount': 5, 'gold': 5}:
                raise ValueError(f'{tick}: duplicate or incorrect payout')
            dx = max(0, abs(row['x'] - event['x']) - 12)
            dy = max(0, abs(row['y'] - event['y']) - 18)
            if (event['x'], event['y']) != (1433, 331) or hypot(dx, dy) > 12:
                raise ValueError(f'{tick}: pickup without contact')
            paid = True
        if (row['coin_claimed'] is not paid or row['gold'] != (5 if paid else 0)
                or (row['extra']['cargo'] == 'claimed') != paid):
            raise ValueError(f'{tick}: inconsistent wallet, receipt or cargo')
    return paid

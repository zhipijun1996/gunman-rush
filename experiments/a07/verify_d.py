"""Check A1 renders and reproduce the missed east interaction independently."""
import json
from compare import OUT, digest, encode, inspect, parity, require


def check():
    film = OUT / 'D-show-film'
    route = encode.checked(film)
    for key in ('A-show-film', 'B-show-film', 'C-show-film', 'D-show-sim'):
        path = OUT / key
        for filename in ('sequence.json', 'room.json'):
            require(digest(path / filename) == digest(film / filename), key + ' ' + filename)
        parity(encode.checked(path), route)
    require(route[-1]['gold'] == 35 and route[-1]['room'] == 'P08', 'expected successful crossing')
    pilot = OUT / 'D-pilot-sim'
    live = OUT / 'D-review-live'
    for path in (OUT / 'D-show-sim', pilot, live):
        for filename in ('source.sha', 'room.json'):
            require(digest(path / filename) == digest(film / filename), str(path / filename))
    blind = encode.checked(live)
    parity(blind, encode.checked(pilot))
    last = blind[-1]
    require(last['released'] and len(last['enemies']) == 5 and
            all(enemy['dead'] for enemy in last['enemies'].values()), 'expected both waves defeated')
    require(last['room'] == 'P07' and last['gold'] == 0 and last['hp'] == 3 and
            any(r['prompt'] for r in blind) and not last['prompt'], 'missed interaction changed')
    return dict(main=inspect(film, route), steps=len(route), movie=digest(film / 'run.mp4'),
                confirm=next(r['t'] for r in route if r['gold'] == 35),
                exit=next(r['t'] for r in route if r['room'] == 'P08'),
                first_play=inspect(live, blind), first_steps=len(blind),
                unconfirmed={key: last[key] for key in ('room', 'x', 'hp', 'gold', 'released')})


if __name__ == '__main__':
    print(json.dumps(check(), indent=2))

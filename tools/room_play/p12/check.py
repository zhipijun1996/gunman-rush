"""Check raw Godot run.gd traces, one JSON array per *.keys input."""
import json
from pathlib import Path
import sys


def check(name, rows):
    for tick, row in enumerate(rows):
        assert tick == row["t"], (name, tick)
    end = rows[-1]
    assert min(row["hp"] for row in rows) == (4 if name == "fault" else 5)
    if name == "first":
        assert [row["room"] for i, row in enumerate(rows)
                if i == 0 or row["room"] != rows[i-1]["room"]] == ["P12", "Z01", "P12"]
        assert end["floor"] and end["entry"] == "d246" and not end["crossing"]
    elif name in ("west", "return"):
        room, edge, height = ("P11", "d013", 750) if name == "west" else ("P08", "d016", 54)
        assert [row["room"] for i, row in enumerate(rows)
                if i == 0 or row["room"] != rows[i-1]["room"]] == ["P12", room]
        assert end["entry"] == edge and end["gun"] and end["floor"] and not end["crossing"]
        assert abs(end["y"] - height) < 1
    elif name == "fault":
        assert rows[272]["hp"] == 5 and rows[273]["hp"] == 4 and rows[286]["wall"]
    else:
        assert rows[435]["enemies"][0]["hp"] == 0
        assert not rows[578]["reward"] and rows[579]["reward"]
        assert end["reward"] and end["floor"]
        if name == "descend":
            assert end["coins"] == 20 and abs(end["y"] - 1857) < 1
        else:
            assert abs(end["y"] - 42) < 1
    print(name, len(rows), 'ticks', end["room"], end["hp"], 'HP')


if __name__ == "__main__":
    directory = Path(sys.argv[1])
    for source in sorted(Path(__file__).parent.glob("*.keys")):
        check(source.stem, json.loads((directory / source.with_suffix(".json").name).read_text()))

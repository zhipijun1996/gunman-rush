"""Stage P07's two shutters at the edges of the existing fixed camera."""
import json
from pathlib import Path
import sys


def stage(room):
    view, = [z["display"] for z in room["camera"]["zones"]
             if z.get("encounter") == "enc_P07"]
    if room["room_id"] != "P07" or view != [750, 290, 800, 450]:
        raise ValueError("Expected arena7 P07 fixed viewport")
    entities = room["entities"]
    vault = entities["vault"]["properties"]["points"]
    # Extend only the two horizontal lintels, so the physical ceiling
    # still meets the whole gate head, including the outermost corner.
    for name, old, new, edge in (("west_gate", 784, 750, 0),
                                 ("east_gate", 1484, 1518, 32)):
        bounds = entities[name]["properties"]["bounds"]
        if bounds != [old, 438, 32, 184]:
            raise ValueError(f"Unexpected arena7 geometry for {name}")
        vault[vault.index([old + edge, 438])] = [new + edge, 438]
        bounds[0] = new
    return room


if __name__ == "__main__":
    src, dst = map(Path, sys.argv[1:])
    if src.resolve() == dst.resolve() or (dst.exists() and src.samefile(dst)):
        raise ValueError("A07 needs a separate output file")
    result = stage(json.loads(src.read_text(encoding="utf-8")))
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

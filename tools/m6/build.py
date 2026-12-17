"""Build a standalone Chinese field guide from the M6 atlas sources."""
import ctypes as ct
import hashlib
import json
from pathlib import Path
import re
from xml.etree import ElementTree as ET


SOURCE = Path(__file__).resolve().parent
OUT = SOURCE.parents[1] / "build" / "m6"


def render_png(src, dst, view):
    """Rasterize the same SVG with librsvg and Cairo, no network or browser."""
    svg, cairo = ct.CDLL("librsvg-2.so.2"), ct.CDLL("libcairo.so.2")
    ptr, number, real, path = ct.c_void_p, ct.c_int, ct.c_double, ct.c_char_p

    def bind(lib, name, result, *args):
        fun = getattr(lib, name)
        fun.restype, fun.argtypes = result, args
        return fun

    scale = min(4096 / view[2], 5120 / view[3])
    w, h = round(view[2] * scale), round(view[3] * scale)
    canvas = bind(cairo, "cairo_image_surface_create", ptr, number, number, number)(0, w, h)
    context = bind(cairo, "cairo_create", ptr, ptr)(canvas)
    handle = bind(svg, "rsvg_handle_new_from_file", ptr, path, ptr)(bytes(src), None)
    draw = bind(svg, "rsvg_handle_render_document", number, ptr, ptr, ptr, ptr)
    write = bind(cairo, "cairo_surface_write_to_png", number, ptr, path)
    try:
        if not handle or not draw(handle, context, (real*4)(0, 0, w, h), None):
            raise RuntimeError(f"Could not render {src}")
        if write(canvas, bytes(dst)) != 0:
            raise RuntimeError(f"Could not save {dst}")
    finally:
        bind(cairo, "cairo_destroy", None, ptr)(context)
        bind(cairo, "cairo_surface_destroy", None, ptr)(canvas)
        if handle:
            bind(svg, "g_object_unref", None, ptr)(handle)


def package(source=SOURCE, output=OUT):
    files = {}

    def load(name):
        raw = (source / name).read_bytes()
        files[name] = hashlib.sha256(raw).hexdigest()
        return raw.decode("utf-8-sig")

    def dataset(name):
        return json.loads(load(f"data/{name}.json"))

    plan = dataset("plan")
    rooms = [row for i in range(1, 4) for row in dataset(f"rooms-{i}")]
    light = dataset("light")
    overview = dataset("overview") if (source / "data/overview.json").exists() else []
    data = dict(plan=plan, rooms=rooms, light=light, overview=overview)
    svg = load("world.svg")
    root = ET.fromstring(svg)
    view = [float(x) for x in re.split(r"[,\s]+", root.get("viewBox", "").strip())]
    if len(view) != 4 or min(view[2:]) <= 0 or not root.tag.endswith("svg"):
        raise ValueError("Invalid world.svg viewBox")
    ids = [el.get("id") for el in root.iter() if el.get("id")]
    if len(ids) != len(set(ids)):
        raise ValueError("Duplicate element id in world.svg")
    for el in root.iter():
        if el.tag.split("}")[-1] in ("script", "foreignObject") or any(
            k.startswith("on") or (k.endswith("href") and not v.startswith("#"))
            for k, v in el.attrib.items()
        ):
            raise ValueError("External or executable SVG content")
    wanted = {f"P{i:02}" for i in range(1, 23)}
    for rows in (plan["rooms"], rooms):
        if {row["id"] for row in rows} != wanted or len(rows) != len(wanted):
            raise ValueError("Room sets do not match")
    if {zone["zone"] for zone in light} != {r["zone"] for r in plan["rooms"]}:
        raise ValueError("Missing zone palette")
    required = {"room-" + key for key in wanted}
    steps = set()
    for i, edge in enumerate(plan["edges"]):
        a, b = edge["a"], edge["b"]
        required.update((f"edge-{i}", "room-" + a, "room-" + b))
        steps.add((a, b))
        if not edge["one"]:
            steps.add((b, a))
    if missing := required.difference(ids):
        raise ValueError(f"Missing elements {sorted(missing)}")
    if not plan["routes"]:
        raise ValueError("No routes")
    for route in plan["routes"]:
        path = route["path"]
        if not path or not set(zip(path, path[1:])).issubset(steps):
            raise ValueError(f"Broken route {route['id']}")
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    replacements = {
        "CSS": load("style.css"),
        "SVG": svg[svg.index("<svg"):svg.rindex("</svg>") + 6],
        "DATA": payload,
        "JS": load("app.js")
    }
    html = re.sub(r"<!--@(CSS|SVG|DATA|JS)-->", lambda m: replacements[m[1]], load("index.html"))
    dist = output / "dist"
    dist.mkdir(parents=True, exist_ok=True)
    (dist / "index.html").write_text(html, encoding="utf-8")
    (dist / "world.svg").write_bytes((source / "world.svg").read_bytes())
    render_png(dist / "world.svg", dist / "map.png", view)
    records = {f"dist/{name}": hashlib.sha256((dist / name).read_bytes()).hexdigest()
               for name in ("index.html", "world.svg", "map.png")}
    files["build.py"] = hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
    audit = output / "ui"
    audit.mkdir(exist_ok=True)
    (audit / "bundle.json").write_text(json.dumps({"source": files, "built": records}, indent=2) + "\n")
    print(json.dumps(records))


if __name__ == "__main__":
    package()

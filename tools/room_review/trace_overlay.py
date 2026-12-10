"""Export a whole-room collision section with samples from actual Godot runs."""
import math
import xml.etree.ElementTree as ET

from room_review.production_sources import digest, read_json, snapshot

COLORS = ("#ffce62", "#65d8ff", "#ef97c7", "#b1f496")


def write_overlay(document, traces, output):
    geometry = snapshot("--section", str(document))
    sha = digest(document)
    x, y, width, height = geometry["bounds"]
    svg = ET.Element("svg", xmlns="http://www.w3.org/2000/svg",
                     viewBox=f"{x} {y} {width} {height}")
    ET.SubElement(svg, "title").text = f'{geometry["room"]} 实测身位与固定碰撞'
    ET.SubElement(svg, "rect", x=str(x), y=str(y), width=str(width), height=str(height), fill="#142a39")
    for points in geometry["polygons"]:
        ET.SubElement(svg, "polygon", points=" ".join(f"{a},{b}" for a, b in points), fill="#716453")
    for key, color in (("solids", "#716453"), ("one_way", "#95a499")):
        for left, top, w, h in geometry[key]:
            ET.SubElement(svg, "rect", x=str(left), y=str(top), width=str(w), height=str(h), fill=color)
    legend = []
    for index, path in enumerate(traces):
        run = read_json(path)
        if run.get("room") != geometry["room"] or run.get("room_document_sha256") != sha:
            raise ValueError(f"实走来源与当前房源不符：{path}")
        samples = run.get("samples", [])
        if run.get("schema") != 1 or not samples:
            raise ValueError(f"缺少物理采样：{path}")
        color = COLORS[index % len(COLORS)]
        title = f'{run.get("entry")} → {run.get("exit") or "…"} · {run.get("status")}'
        group = ET.SubElement(svg, "g", fill=color)
        ET.SubElement(group, "title").text = title
        # Discrete samples preserve holes after a portal or recovery.
        points = set()
        for sample in samples:
            point = (sample.get("x"), sample.get("y"))
            if not all(type(v) in (int, float) and math.isfinite(v) for v in point):
                raise ValueError(f"物理采样坐标无效：{path}")
            if point not in points:
                ET.SubElement(group, "circle", cx=str(point[0]), cy=str(point[1]), r="5")
                points.add(point)
        legend.append(dict(trace=str(path), color=color, route=title, samples=len(samples)))
    ET.SubElement(svg, "desc").text = "圆点是实测时角色中心的位置。单向台与固定实心碰撞分色显示。"
    output.parent.mkdir(parents=True, exist_ok=True)
    ET.ElementTree(svg).write(output, encoding="utf-8", xml_declaration=True)
    return dict(room=geometry["room"], room_document_sha256=sha, routes=legend, output=str(output))

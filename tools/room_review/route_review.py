"""Check the provenance and extent of a gameplay review. Its verdict belongs to the reviewer."""
import math

from room_review.production_sources import ROOT, digest, read_json


def complete_traversal(world, room, trial, trace_ref, *, bound=False):
    registered = {entry["path"]: entry["sha256"] for entry in trial.get("probe_artifacts", [])}
    if not isinstance(trace_ref, str) or trace_ref not in registered:
        return False
    path = ROOT / trace_ref
    if not path.resolve().is_relative_to(ROOT) or not path.is_file() or digest(path) != registered[trace_ref]:
        return False
    try:
        trace = read_json(path)
    except (ValueError, UnicodeError):
        return False
    document_path = ROOT / trial["room_document"]
    doc = read_json(document_path)
    if (not isinstance(trace, dict) or doc.get("room_id") != room or trace.get("room") != room
            or trace.get("schema") != 1 or trace.get("status") != "complete"
            or trace.get("room_document_sha256") != digest(document_path)):
        return False
    if bound and trace.get("source") != "bound":
        return False
    state = trace.get("start_state")
    if not isinstance(state, dict) or not isinstance(state.get("flags"), list) or type(state.get("gun")) is not bool:
        return False
    exits = doc.get("exits", {})
    entry, exit_id = trace.get("entry"), trace.get("exit")
    if (not isinstance(entry, str) or not isinstance(exit_id, str) or not isinstance(trace.get("destination"), str)
            or entry not in exits or exit_id not in exits or trace.get("expected_exit") not in ("", exit_id)):
        return False
    if not any(d["id"] == exit_id and {d["a"], d["b"]} == {room, trace.get("destination")}
               for d in world.data["doors"]):
        return False
    samples = trace.get("samples")
    if not isinstance(samples, list) or len(samples) < 2:
        return False
    previous = None
    for sample in samples:
        if not isinstance(sample, dict) or any(type(sample.get(k)) not in (float, int) or not math.isfinite(sample[k])
                                              for k in ("x", "y", "frame")):
            return False
        frame = sample["frame"]
        if int(frame) != frame or (previous is None and frame != 0) or (previous is not None and not 0 < frame - previous <= 6):
            return False
        previous = frame

    def position(sample):
        return (sample["x"], sample["y"])

    origin = trace.get("start_mode", "spawn")
    start = position(samples[0])
    if origin == "spawn":
        if math.dist(exits[entry]["spawn"], start) > 1.01:
            return False
    elif origin == "physical_arrival":
        approach = trace.get("entry_from")
        if not isinstance(approach, str) or not any(
                d["id"] == entry and {d["a"], d["b"]} == {room, approach} for d in world.data["doors"]):
            return False
        landing = trace.get("entry_landing")
        if (not isinstance(landing, list) or not landing or any(
                not isinstance(point, list) or len(point) != 2 or
                any(type(value) not in (int, float) or not math.isfinite(value) for value in point)
                for point in landing) or math.dist(landing[-1], start) > 0.02):
            return False
    else:
        return False
    gate = exits[exit_id]
    end = position(samples[-1])
    if "interaction" in gate:
        return math.dist(end, gate["interaction"]["at"]) <= 44.02
    # The engine tests the intersection and span on the final physics tick.
    # Stored coordinates are rounded to 0.01. Check the outward side as well.
    return sum((v - p) * n for v, p, n in zip(end, gate["point"], gate["direction"])) >= -0.01


def route_review(world, room, record, signature):
    result = {"item": "route_review", "input_sha256": signature}
    review = record.get("route_review", {})
    if review.get("input_sha256") != signature:
        return dict(result, status="未验", action="用当前房源复看普通来向的完整实走，记录沿途的判断、节奏与结果")
    verdict = review.get("status")
    observed = review.get("observation", "").strip()
    if not observed or not review.get("reviewer", "").strip() or verdict not in ("通过", "失败"):
        return dict(result, status="未验", action="登记独立审看者、可定位的整程观察和实际结论")
    if verdict == "失败":
        return dict(result, status=verdict, action=observed)
    if not complete_traversal(world, room, record["trial"], review.get("trace")):
        return dict(result, status="未验", action="需当前房源从入场到实际离房的连续物理采样，随房登记并核对原件")
    return dict(result, status=verdict, action=observed)

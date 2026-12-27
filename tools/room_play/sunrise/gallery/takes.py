"""Read sealed sunrise captures and select only public images and film chapters."""
import hashlib
import itertools
import json
import re
import subprocess
from fractions import Fraction
from pathlib import Path

from PIL import Image

from bundle import require as insist

HERE = Path(__file__).resolve().parent
ROOMS = json.loads((HERE / "rooms.json").read_bytes())
NEW = "P04 P11 P10 P22 P21 P18 P09 P14 P13 P15".split()
ORDER = NEW + sorted(ROOMS.keys() - set(NEW))
HEX = r"[0-9a-f]{64}"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def load(path):
    return json.loads(path.read_bytes())


def lines(text):
    files = {}
    for row in text.splitlines():
        sha, name = row.split("  ", 1)
        insist(re.fullmatch(HEX, sha) and name and name not in files, "摘要清单格式异常")
        files[name] = sha
    return files


def checks(root, name):
    found = lines((root / name).read_text())
    for file, sha in found.items():
        insist(not Path(file).is_absolute() and ".." not in Path(file).parts, "不应读取目录外文件")
        path = root / file
        insist(not path.is_symlink() and path.resolve().is_relative_to(root.resolve())
               and path.is_file() and digest(path) == sha, f"{file} 摘要不符或缺失")
    return found


def batch_proof(batch, partial):
    """A journey seal covers the selected route seals, not just their existence."""
    if not (batch / "DONE").exists():
        insist(partial or not any((batch / k).exists() for k in ("source.lock", "batch.json")),
               "整批采集尚未封存")
        return None
    seal = checks(batch, "DONE")
    insist(set(seal) == {"checks.sha256"}, "批次完成标记不符")
    hashes = checks(batch, "checks.sha256")
    insist({"source.lock", "source.sha256", "plan.json", "batch.json"} <= hashes.keys(), "批次缺少版锁或主档")
    descriptor = load(batch / "batch.json")
    insist(descriptor.get("completed") and descriptor["source_lock_sha256"] == hashes["source.lock"],
           "批次未完成或锁版不符")
    insist(hashes["source.sha256"] in lines((batch / "source.lock").read_text()).values(),
           "来源清单与批次锁不符")
    return {"seal": seal["checks.sha256"], "hashes": hashes}


def match_batch(root, proof, source, meta):
    if proof:
        files = proof["hashes"]
        key = root.name
        insist(source["kind"] == "lock" and source["sha256"] == files["source.lock"]
               and files.get(f"{key}/report.json") == meta["report"]
               and {f"{key}.check.json", f"{key}/DONE"} <= files.keys(), f"{key} 未在同批次封存")


def identify(root, report):
    # The per-take source file also includes input keys, save and sometimes a driver.
    # Its SHA intentionally changes between runs, even with a fixed game tree.
    files = lines((root / "source.sha256").read_text())
    capture = {}
    for tool in ("film.py", "watch.gd"):
        values = [v for k, v in files.items() if Path(k).name == tool and "production/" not in k]
        insist(len(values) == 1, f"采集器来源不明 {tool}")
        capture[tool] = values[0]
        if (root / tool).exists():
            insist(digest(root / tool) == values[0], f"采集器留本不符 {tool}")
    lock = report["source_lock_sha256"]
    if lock:
        insist(lock in files.values(), "版本锁未纳入采集清单")
        kind, source = "lock", lock
    else:
        names = sorted(k for k in files if k.startswith("production/"))
        insist(all(f"production/rooms/world/{rid}.json" in names for rid in ROOMS)
               and "production/project.godot" in names, "采集版缺失房源或工程")
        rows = "".join(f"{files[k]}  {k}\n" for k in names)
        kind, source = "production", hashlib.sha256(rows.encode()).hexdigest()
    return dict(kind=kind, sha256=source, engine=report["engine"], capture=capture)


def read_take(root):
    insist(set(checks(root, "DONE")) == {"checks.sha256"}, "采集未封存")
    files = checks(root, "checks.sha256")
    insist("report.json" in files, "采集报告未封存")
    r = load(root / "report.json")
    insist(r["completed"] and r["exit_code"] == 0 and r["baseline_equal_bytes"]
           and r["scripted"] and not r["audio"] and r["controller"] == "production world"
           and r["camera"] == "follow HUD" and r["physics_hz"] == 60 and r["fps"] == 30,
           "非原速、未完成或非正式跟随录制")
    insist(all(files.get(k) == sha for k, sha in r["sha256"].items())
           and files.get("source.sha256") == r["source_sha256"]
           and files.get("live/trace.json") == files.get("headless/trace.json") == r["trace_sha256"]
           and files.get("input.keys") == r["input_sha256"]
           and {"events.json", "originals.json"} <= files.keys(), "采集清单与报告不一致")
    source = identify(root, r)
    trace = load(root / "live/trace.json")
    insist(len(trace) == r["ticks"] and r["route"] == [k for k, _ in itertools.groupby(t["room"] for t in trace)]
           and r["start"] == trace[0]["room"] and r["first"] == trace[0] and r["last"] == trace[-1],
           "房序与采集记录不一致")
    events = {ev["tick"]: ev["changes"]["room"] for ev in load(root / "events.json") if "room" in ev["changes"]}
    for i, t in enumerate(trace):
        insist(t["t"] == i and not t.get("error"), f"异常输入或轨迹 {i}")
        changed = not i or t["room"] != trace[i - 1]["room"]
        insist(events.get(i) == (t["room"] if changed else None), f"切房时刻不一致 {i}")
    meta = dict(report=files["report.json"], source=r["source_sha256"], trace=r["trace_sha256"])
    receipt = root.parent / (root.name + ".check.json")
    if receipt.exists():
        check = load(receipt)
        insist(check["report"] == meta["report"] and check["revision"] == r["version"]
               and check["ticks"] == len(trace) and check["rooms"] == r["route"], "交接回执与采集不符")
    return r, trace, meta, source


def allowed_frame(row):
    return (not row.get("crossing") and row.get("view", "formal") == "formal"
            and not row.get("paused") and not row.get("menu"))


def check_map(rid, width, height, bounds):
    expected = ROOMS[rid]["bounds"]
    insist(len(bounds) == 4 and all(abs(a - b) < 0.01 for a, b in zip(bounds, expected)), f"{rid} 房界不符")
    w, h = expected[2:]
    insist(abs(width / max(width, height) - w / max(w, h)) <= 1 / max(width, height)
           and abs(height / max(width, height) - h / max(w, h)) <= 1 / max(width, height), f"{rid} 整图比例不符")


def image_check(path, size, fmt):
    with Image.open(path) as im:
        insist(im.format == fmt and list(im.size) == size, f"{path.name} 格式或尺寸不符")
        im.load()
        insist(any(b - a > 20 for a, b in im.getextrema()[:3]), f"{path.name} 空白")


def source_file(root, report, name):
    insist(name in report["sha256"] and (root / name).resolve().is_relative_to(root.resolve()),
           f"来源未收录 {name}")
    return root / name


def choose(records, selected, field, label):
    if selected is None:
        return records
    by_tick = {item[field]: item for item in records}
    insist(isinstance(selected, list) and all(type(t) is int and t in by_tick for t in selected)
           and len(selected) == len(set(selected)), f"所选{label}缺失、房号不符或重复")
    return [by_tick[t] for t in selected]


def probe(path, movie):
    data = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries",
        "stream=codec_name,pix_fmt,width,height,start_pts,duration_ts,time_base,avg_frame_rate,nb_frames",
        "-of", "json", str(path)
    ]))
    stream, = data["streams"]
    a, b = movie["from_tick"], movie["until_tick"]
    frames = (b - a + 1) // 2
    insist([stream[k] for k in ("codec_name", "pix_fmt", "avg_frame_rate", "start_pts")]
           == ["h264", "yuv420p", "30/1", 0] and Fraction(stream["time_base"]) * stream["duration_ts"] == Fraction(frames, 30)
           and int(stream["nb_frames"]) == movie["frames"] == frames
           and [stream["width"], stream["height"]] == movie["size"]
           and path.stat().st_size == movie["bytes"] and a % 2 == 0 and b > a,
           f"{path.name} 非原速 H.264 或时码不符")


def append_pictures(root, files, report, rows, take, rooms, entry):
    raw = load(root / "originals.json")
    for key in ("maps", "samples"):
        candidates = [s for s in report[key] if s["room"] in rooms]
        for shot in choose(candidates, entry.get(key), "tick", "整图" if key == "maps" else "跟随帧"):
            rid, tick = shot["room"], shot["tick"]
            insist(0 <= tick < len(rows) and rows[tick]["room"] == rid, f"{rid} 图像房号或时刻错误")
            if not allowed_frame(rows[tick]):
                insist(key != "maps" and entry.get(key) is None, f"{rid} 所选画面取在切房或非正式画面")
                continue
            if key == "maps":
                name = shot["name"]
                insist(re.fullmatch(rf"{rid.lower()}(?:[-_]\d+)?\.png", name), "整图文件名不符")
                check_map(rid, shot["width"], shot["height"], shot["bounds"])
                size = [shot["width"], shot["height"]]
                tag = "room"
            else:
                name = shot["file"]
                size, tag = report["size"], "view"
                insist(name == f"samples/{tick:06}.jpg" and raw[Path(name).name] == report["sha256"][name],
                       f"{rid} 跟随帧与原件不一致")
            pictures = rooms[rid][key]
            if any(p["sha256"] == report["sha256"][name] for p in pictures):
                continue
            base = f"{rid}-{tag}-{len(pictures)+1:02d}"
            path = source_file(root, report, name)
            dest = base + Path(name).suffix
            files[dest] = path
            image_check(path, size, "PNG" if key == "maps" else "JPEG")
            pictures.append(dict(file=dest, size=size, tick=tick, take=take, bytes=path.stat().st_size,
                                 preview=base + ".webp", sha256=report["sha256"][name]))


def append_clips(root, files, report, rows, take, rooms, movies, entry):
    # Segments refer to the unmodified file. Room changes at odd physics ticks
    # start on the next recorded frame. Never credit a transition-only visit.
    visits = entry.get("visits")
    if visits is not None:
        insist(isinstance(visits, list) and all(type(t) is int for t in visits)
               and len(visits) == len(set(visits)), "来访步号格式错误")
    found = set()
    for clip in choose(report["clips"], entry.get("clips"), "from_tick", "影片"):
        name = clip["file"]
        a, b = clip["from_tick"], clip["until_tick"]
        insist(re.fullmatch(r"run(?:-\d+)?\.mp4", name) and clip["rate"] == "30/1"
               and clip["exact_pts"] and clip["minimum_psnr_db"] > 28
               and 0 <= a < b <= len(rows) and a % 2 == 0, f"{name} 无效片段")
        sha = report["sha256"][name]
        ref = f"film-{sha[:16]}.mp4"
        for rid, group in itertools.groupby(range(a, b), lambda i: rows[i]["room"]):
            ticks = list(group)
            if rid not in rooms:
                continue
            start, end = ticks[0], ticks[-1] + 1
            if not any(allowed_frame(rows[i]) for i in range(start + start % 2, end, 2)):
                continue
            if visits is not None and start not in visits:
                continue
            found.add(start)
            if ref not in movies:
                files[ref] = source_file(root, report, name)
                movies[ref] = dict(size=report["size"], from_tick=a, until_tick=b, frames=clip["frames"],
                                   bytes=clip["bytes"], sha256=sha)
                if a or b < len(rows):
                    movies[ref]["excerpt"] = True
            movie = movies[ref]
            insist(movie["sha256"] == sha and movie["from_tick"] == a and movie["until_tick"] == b, "同片时码不一")
            neighbor = rows[start - 1]["room"] if start and rows[start - 1]["room"] != rid else ""
            insist(not neighbor or re.fullmatch(r"[A-Z]\d{2}", neighbor), "未知切房编号")
            side = ROOMS[rid]["sides"].get(rows[start].get("entry"), "") if not start else ""
            section = dict(file=ref, take=take, caption=entry.get("caption", ""), neighbor=neighbor, side=side,
                           feature=bool(entry.get("feature")) and len(found) == 1,
                           tick=start, end=end, frame=(start - a + 1) // 2)
            if not any(s["file"] == ref and s["tick"] == start for s in rooms[rid]["clips"]):
                rooms[rid]["clips"].append(section)
    insist(visits is None or set(visits) == found, "来访步号未覆盖有效片段")


def collect(plan_path, partial):
    files = {}
    plan = load(plan_path)
    batches = {}
    insist(plan.keys() <= {"takes", "source", "batch"} and plan.get("takes"), "需要 takes 采集目录清单")
    data = dict(schema=2, preview=partial, takes=[], films={})
    rooms = {rid: dict(id=rid, name=ROOMS[rid]["name"], new=rid in NEW,
                       bounds=ROOMS[rid]["bounds"], maps=[], samples=[], clips=[]) for rid in ORDER}
    for i, item in enumerate(plan["takes"]):
        entry = {"dir": item} if isinstance(item, str) else item
        insist(entry.keys() <= {"dir", "rooms", "caption", "maps", "samples", "clips", "visits", "feature"} and entry.get("dir"), f"第 {i+1} 份输入格式错误")
        selected, caption = entry.get("rooms", ORDER), entry.get("caption", "")
        insist(isinstance(selected, list) and selected and set(selected) <= rooms.keys(), "房号不符")
        insist(re.fullmatch(r"[\u3400-\u9fffA-Za-z0-9 ·，、（）＋与至-]{0,18}", caption), "片名请用 18 字以内短语")
        insist(type(entry.get("feature", False)) is bool and (not entry.get("feature") or 0 < len(caption) <= 6),
               "置顶片段需要 1 到 6 字的短片名")
        root = (plan_path.parent / entry["dir"]).resolve()
        try:
            if root.parent not in batches:
                batches[root.parent] = batch_proof(root.parent, partial)
            proof = batches[root.parent]
            insist("batch" not in plan or proof and proof["seal"] == plan["batch"], "批次封存摘要不符")
            report, rows, meta, source = read_take(root)
            match_batch(root, proof, source, meta)
            if proof:
                meta["batch"] = proof["seal"]
            insist(data.setdefault("source", source) == source
                   and source["sha256"] == plan.get("source", source["sha256"]), "来源、引擎或采集器版本不一致")
            subset = {rid: rooms[rid] for rid in selected}
            insist(set(subset).intersection(report["route"]), "所选房间未经过")
            data["takes"].append(meta)
            append_pictures(root, files, report, rows, i, subset, entry)
            append_clips(root, files, report, rows, i, subset, data["films"], entry)
        except Exception as exc:
            raise ValueError(f"第 {i+1} 份采集核对失败 · {exc}") from exc
    data["rooms"] = [r for r in rooms.values() if any(r[k] for k in ("maps", "samples", "clips"))]
    insist(data["rooms"], "无平原素材")
    features = [part for room in data["rooms"] for part in room["clips"] if part["feature"]]
    requested = sum(1 for entry in plan["takes"] if isinstance(entry, dict) and entry.get("feature"))
    insist(len(features) == requested <= 1, "最多置顶一个已入选的影片片段")
    required = data["rooms"] if partial else rooms.values()
    fields = [("maps", "整图")] if partial else [("maps", "整图"), ("samples", "跟随帧"), ("clips", "实录")]
    missing = [r["id"] + " " + label for r in required for key, label in fields if not r[key]]
    insist(not missing, "缺件 · " + "、".join(missing))
    return data, files

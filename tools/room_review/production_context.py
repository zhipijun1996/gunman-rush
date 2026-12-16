"""Recover a bounded stage input and validate only evidence that is claimed."""
from collections import Counter
from functools import lru_cache
import hashlib
import json
import re

from work_roles import route as role_route
from room_review.production_sources import (
    ELEMENTS, IMPORT, METHOD, PROJECT, ROOT, WORKLINE, digest, process, read_json, rel, resource, snapshot,
)
from room_review.production_catalog import mode_key
from room_review.route_review import complete_traversal, route_review

SKILLS = ROOT / ".agents/skills"
RECORDS = WORKLINE / "rooms"
EVIDENCE = {
    "sketch": {".svg", ".png", ".pdf"},
    "approval": {".md", ".json"},
    "runtime": {".mp4", ".webm"},
    "recovery": {".mp4", ".webm"},
    "normal_camera": {".png", ".webp", ".jpg"},
    "motion": {".mp4", ".webm"},
    "first_encounter": {".md"},
    "comparison": {".md"},
}
FILE_SIGNATURES = {".png": b"\x89PNG\r\n\x1a\n", ".jpg": b"\xff\xd8\xff",
                   ".webm": b"\x1a\x45\xdf\xa3", ".pdf": b"%PDF-"}


@lru_cache(maxsize=1)
def routes():
    source = METHOD.read_text(encoding="utf-8")
    rows = source.split("<!-- room-stage-routes -->", 1)[1].split("<!-- /room-stage-routes -->", 1)[0]
    result = {}
    for line in rows.splitlines():
        if line.startswith("| `"):
            stage, role, inputs, required, action = (x.strip() for x in line.split("|")[1:-1])
            owner = role_route(role.strip("`"))
            result[stage.strip("`")] = dict(skills=[owner["skill"]], worker=owner,
                                          inputs=inputs.strip("`").split(","),
                                          required=required.strip("`").split(","), action=action)
    if not result:
        raise ValueError("统一制作方法缺少阶段表")
    for stage, route in result.items():
        if set(route["required"]) - EVIDENCE.keys():
            raise ValueError(f"{stage} 阶段存在未登记的证据类型")
        missing = [str(SKILLS / skill / "SKILL.md") for skill in route["skills"]
                   if not (SKILLS / skill / "SKILL.md").is_file()]
        missing += [entry for entry in route["inputs"] if not (ROOT / entry.split("#")[0]).is_file()]
        if missing:
            raise ValueError(f"{stage} 的阶段入口失效：{', '.join(missing)}")
    return result


def read_record(room, directory=RECORDS):
    path = directory / f"{room}.json"
    if not path.exists():
        return None, None
    record = read_json(path)
    if record["room"] != room:
        raise ValueError(f"记录房号与文件不符：{path}")
    trial = record.get("trial", {})
    if "probe_artifacts" in trial:
        sources = [{"path": trial["room_document"], "sha256": trial["room_document_sha256"]}]
        sources += trial["probe_artifacts"]
        for artifact in sources:
            target = ROOT / artifact["path"]
            if not target.resolve().is_relative_to(ROOT) or not target.is_file() or digest(target) != artifact["sha256"]:
                raise ValueError(f"{room} 候选实测的房源或日志与记录不符：{artifact['path']}")
    return path, record


def fingerprint(values, paths):
    value = {"source": values, "files": {rel(p): digest(p) for p in sorted(set(paths))}}
    return hashlib.sha256(json.dumps(value, ensure_ascii=False, sort_keys=True).encode()).hexdigest()


def source_signatures(world, room, record, document=None):
    room_source = (world.document(room) or {}) if document is None else document
    all_gameplay = {k: v for k, v in room_source.items() if k not in {"scenery", "camera"}}
    local_connections = [r for r in world.data["doors"] if room in (r["a"], r["b"])]
    world_inputs = {
        "version": world.lock["content_version"], "room": world.rooms[room],
        "doors": local_connections,
        "sites": {key: [r for r in world.data[key] if r.get("room") == room]
                  for key in ("rewards", "coin_caches", "events", "encounters")},
    }
    design = (record or {}).get("design", {})
    sketch = fingerprint({"world": world_inputs, "design": design}, [])
    critical = [
        PROJECT / "rooms/world/world_game_host.gd", PROJECT / "rooms/ordinary_room_session.gd",
        PROJECT / "game/world/levels/world_room_document.gd",
        PROJECT / "game/content/world_content_catalog.gd",
        PROJECT / "game/player/player_motor.gd",
        PROJECT / "game/platform/input/input_router.gd",
        PROJECT / "game/platform/input/keyboard_mouse_adapter.gd",
        PROJECT / "game/world/elements/world_room_assembly.gd",
        PROJECT / "game/world/levels/room_recovery.gd",
        ROOT / "config/toolchain.json",
    ]
    ids = {r["definition_id"] for r in room_source.get("entities", {}).values()}
    index = read_json(ELEMENTS / "index.json")
    for identity in sorted(ids):
        path = resource(index["definitions"][identity])
        critical.append(path)
        definition = read_json(path)
        behavior = read_json(resource(index["behaviors"][definition["component"]]))
        critical.append(resource(index["behaviors"][definition["component"]]))
        for ref in (definition.get("definition_resource"), behavior.get("script")):
            if ref:
                critical.append(resource(ref))
    paths = (record or {}).get("source_dependencies", {})
    for scope, paths_for_scope in paths.items():
        if scope not in {"gameplay", "visual"}:
            raise ValueError(f"未知依赖范围：{scope}")
        for relative in paths_for_scope:
            p = ROOT / relative
            if not p.is_file() or not p.resolve().is_relative_to(ROOT):
                raise ValueError(f"房间证据依赖失效：{relative}")
    runtime = fingerprint(
        {"world": world_inputs, "room": all_gameplay, "binding": world.bindings["rooms"].get(room)},
        critical + [ROOT / p for p in paths.get("gameplay", [])],
    )
    visuals = [
        PROJECT / "config/terrain_materials.json",
        PROJECT / "game/presentation/ui/world/world_camera.gd",
        PROJECT / "game/presentation/ui/world/world_camera_zones.gd",
        PROJECT / "rooms/world/world_backdrop.gd",
        PROJECT / "rooms/world/world_room_dressing.gd",
        *[ROOT / p for p in paths.get("visual", [])],
    ]
    for value in re.findall(r'"(res://assets/[^"]+)"', json.dumps(room_source.get("scenery", {}))):
        visuals.append(resource(value))
    current_view = fingerprint(
        {"runtime": runtime, "camera": room_source.get("camera"), "scenery": room_source.get("scenery")},
        visuals,
    )
    combined = fingerprint({"sketch": sketch, "visuals": current_view}, [])
    return dict(sketch=sketch, approval=sketch, runtime=runtime, recovery=runtime,
                normal_camera=current_view, motion=current_view,
                first_encounter=current_view, comparison=combined)


def placed(catalog, document):
    if not document:
        return []
    result = []
    for row in document["entities"].values():
        definition = catalog.definitions[row["definition_id"]]
        properties = row["properties"]
        modes = []
        for field, choices in catalog.modes(definition).items():
            value = properties.get(field)
            if not any(type(value) is type(choice) and value == choice for choice in choices):
                raise ValueError(f"{document['room_id']}/{row['id']} 生效模式无定义：{field}={value!r}")
            modes.append(mode_key(field, value))
        result.append({
            "instance": row["id"], "object": definition["id"], "modes": modes,
            "assembly": row.get("assembly_definition_id"), "assembly_instance": row.get("assembly_id"),
        })
    for key, site in document.get("sites", {}).items():
        if isinstance(site, dict) and "boss" in site:
            result.append({"instance": key, "object": "boss." + site["boss"]["id"], "modes": [],
                           "assembly": None, "assembly_instance": None})
    return result


def context(world, catalog, room, stage, intent):
    current = world.rooms[room]
    record_path, record = read_record(room)
    route = routes()[stage]
    made = world.document(room) if stage == "art" else catalog.snapshot["rooms"].get(room)
    area = current["authoring"]
    construction = area["construction"]
    doors = {row["id"]: row for row in construction["doors"]}
    routes_in = []
    for row in world.data["doors"]:
        if room not in (row["a"], row["b"]):
            continue
        other = row["a"] if row["b"] == room else row["b"]
        note = world.rooms[other]
        other_binding = world.bindings["rooms"].get(other)
        other_path = world.document_path(other)
        other_doc = read_json(other_path) if other_path else {}
        routes_in.append({
            "door": row["id"], "from": other, "to": room, "type": row["connection_type"],
            "requires": row["requires"],
            "ability_minimum_at_seam": {key: world.abilities[key] for key in row["requires"] if key in world.abilities},
            "unlock_flag_for_traversal": row["unlock_flag"], "first_unlock_side": row["one_way_from"],
            "engine_contract": "WorldContentCatalog.passage_access / shortcut_candidate",
            "opening": doors.get(row["id"], {}).get("opening_world"),
            "target_landing": made.get("exits", {}).get(row["id"], {}).get("spawn") if made else None,
            "approach_opening": other_doc.get("exits", {}).get(row["id"]),
            "approach_room_role": note["role"], "approach_room_status": other_binding["status"] if other_binding else "unbound",
            "approach_source": rel(other_path) if other_path else None,
            "other_room_action": note.get("experience", {}).get("player_does"),
        })
    first = area.get("collector_review", {}).get("first_visit") or {}
    signatures = source_signatures(world, room, record)
    base = {
        "room": room, "goal_stage": stage, "intent": intent, "role": current["role"],
        "phase": record["stage"] if record else "未恢复房间记录",
        "record": rel(record_path) if record_path else None,
        "version": {"head": process(["git", "rev-parse", "HEAD"], capture_output=True).stdout.strip(),
                    "world": world.lock["content_version"], "bundle_sha256": world.lock["bundle_sha256"],
                    "source": rel(world.path), "engine": read_json(ROOT / "config/toolchain.json")["godot"]["build_id"]},
        "room_source": rel(world.document_path(room)) if made else None,
        "room_sha256": digest(world.document_path(room)) if made else None,
        "binding_status": world.bindings["rooms"].get(room, {}).get("status", "unbound"),
        "area": current["region"], "runtime_region": made["root"]["properties"]["region_id"] if made else None,
        "construction_scale": construction["scale"],
        "bounds_world": construction["bounds_world"],
        "arrivals": routes_in,
        "first_visit_planning_reference": {k: first[k] for k in ("from", "via", "abilities", "progress_flags")
                                           if k in first},
        "arrival_limit": "门条件只给通行下限。实际已有能力、资源及已知规则须从真实流程或存档恢复，禁止凭规划分析授予。",
        "new_game": "标题新游戏，醒来未拾枪" if room == "P01" else None,
        "skills": [{"path": rel(SKILLS / skill / "SKILL.md"), "sha256": digest(SKILLS / skill / "SKILL.md")}
                   for skill in route["skills"]],
        "worker": route["worker"],
        "audience": "工程核对与选稿后接续，禁止发送给独立构思或首遇",
        "read": route["inputs"],
        "method": rel(METHOD),
        "checks": evaluate(world, room, record, stage, signatures),
        "required": route["required"],
        "next": record["next"] if record and record["stage"] == stage else route["action"],
        "approval": record.get("approval", []) if record else "未核实认可，恢复来源后再确认",
        "evidence_fingerprints": signatures,
        "selected": record.get("selected", []) if record else [],
    }
    if stage == "design":
        base["design_inputs"] = {
            "source": rel(world.path),
            "scope": "锁包的区域职责与早期构想。接缝、资格和奖励按世界合同；本次布局与玩家体验以现行简报、用户意见和实走为准。",
            "goal": area.get("play_intent"), "space": area.get("spatial_relationship"),
            "revisit": area.get("revisit_intent"), "experience": current.get("experience"),
            "region_intent": next(r["role"] for r in world.data["regions"] if r["id"] == current["region"]),
            "locked_rewards": [{k: row.get(k) for k in ("id", "requires", "display_name")}
                               for row in world.data["rewards"] if row.get("room") == room],
        }
        base["discover"] = "python3 tools/room_review/room_production.py catalog（按需 search 和 detail）"
        base["discover_scope"] = len(catalog.search())
    if stage in ("implementation", "compare"):
        base["implemented_objects"] = placed(catalog, made)
        base["official_player"] = "production/game/player"
        base["test_entry"] = "python3 tools/check_ordinary_rooms.py"
    if stage in ("art", "compare") and made:
        scenery = made.get("scenery", {})
        base["view"] = {
            "camera": made.get("camera"), "bounds": made.get("bounds"),
            "scenery_sections": sorted(scenery),
            "assets": sorted(set(re.findall(r'"(res://assets/[^"]+)"', json.dumps(scenery)))),
            "composition_to_protect": (record or {}).get("design", {}).get("composition"),
        }
        base["material"] = made["root"]["properties"]["terrain_material"]
    if record:
        if stage in ("implementation", "compare") and record.get("trial"):
            base["trial"] = record["trial"]
        base["room_notes"] = record.get("notes", [])
        if stage != "art":
            base["current_design"] = record.get("design")
        base["conditions"] = record.get("conditions", [])
    return base


def validate_file(path, kind):
    if path.suffix.lower() not in EVIDENCE[kind] or not path.is_file() or path.stat().st_size == 0:
        return False
    with path.open("rb") as handle:
        header = handle.read(256)
    suffix = path.suffix.lower()
    if suffix in FILE_SIGNATURES:
        return header.startswith(FILE_SIGNATURES[suffix])
    if suffix == ".mp4":
        return header[4:8] == b"ftyp"
    if suffix == ".webp":
        return header[:4] == b"RIFF" and header[8:12] == b"WEBP"
    if suffix == ".svg":
        return b"<svg" in header
    if suffix == ".md":
        return header.lstrip().startswith(b"#")
    if suffix == ".json":
        try:
            return isinstance(read_json(path), dict)
        except ValueError:
            return False
    return False


def candidate_review_input(record, sketch_signature):
    trial = record.get("trial", {})
    drawings = record.get("checks", {}).get("sketch", {}).get("artifacts", [])
    artifacts = drawings + trial.get("probe_artifacts", [])
    files = [ROOT / item["path"] for item in artifacts]
    if trial.get("room_document"):
        files.append(ROOT / trial["room_document"])
    if any(not path.resolve().is_relative_to(ROOT) or not path.is_file() for path in files):
        raise ValueError("候选审看来源缺失或位于仓库外")
    return fingerprint(sketch_signature, files)


def candidate_review(record, sketch_signature, sketch_state):
    item = "candidate_review"
    review = record.get(item, {})
    if sketch_state != "通过":
        return dict(item=item, status="未验", action="先恢复本次送审的两张草图和来源")
    current = {"item": item, "input_sha256": candidate_review_input(record, sketch_signature)}
    if review.get("input_sha256") != current["input_sha256"]:
        return dict(current, status="未验", action="审看当前无字整图和关键操作，登记实际观察与取舍")
    if review.get("status") == "通过" and not review.get("first_read", "").strip():
        return dict(current, status="未验", action="保存打开作者标注前的独立读图观察")
    if review.get("status") in ("通过", "失败") and review.get("observation", "").strip():
        return dict(current, status=review["status"], action=review["observation"])
    return dict(current, status="未验", action="补当前候选的设计审看结论与观察依据")


@lru_cache(maxsize=64)
def inspect_surfaces(path, source_digest):
    # Cache only within one command; edited sources are separate entries.
    return snapshot("--surfaces", str(path))


def standing_surfaces(room, path):
    item = "standing_surfaces"
    try:
        if not path.resolve().is_relative_to(ROOT) or not path.is_file():
            raise ValueError("候选房源缺失")
        data = inspect_surfaces(path, digest(path))
        if data["room"] != room:
            raise ValueError("候选房号不符")
    except ValueError as error:
        return dict(item=item, status="失败", action=str(error))
    slopes = data["slopes"]
    action = (f"有 {len(slopes)} 段外露斜边可站立，逐段修平后复验" if slopes
              else "本房可站立的外露碰撞顶面均水平")
    return dict(item=item, status="失败" if slopes else "通过", action=action,
                slopes=slopes, polygon_rock_fraction=data["polygon_rock_fraction"],
                fixed_solid_fraction=data["fixed_solid_fraction"])


def approval_error(room, record, evidence):
    """Called only after paths, file types, digests and source signature match."""
    def present(value):
        return isinstance(value, str) and bool(value.strip())

    proof = evidence["artifacts"]
    authority = evidence.get("authority", "user")
    approvals = record.get("approval", [])
    if not isinstance(approvals, list) or any(
            not isinstance(a, dict) or a.get("authority", "user") != "user"
            or a.get("scope") == "room_selection" for a in approvals):
        return "用户认可记录中不得登记其他角色的决定"
    if authority == "user":
        for entry in proof:
            path = ROOT / entry["path"]
            payload = read_json(path) if path.suffix.lower() == ".json" else {}
            if (entry.get("role") in ("authorization", "selection")
                    or payload.get("authority", "user") != "user"
                    or payload.get("scope") == "room_selection"):
                return "总监选稿和授权材料不能作为用户确认"
        if not any(present(a.get("scope")) and present(a.get("source")) for a in approvals):
            return "需要用户确认的具体范围和来源"
        return None
    if (authority != "director" or len(proof) != 2
            or any(not entry["path"].endswith(".json") for entry in proof)
            or sorted(str(entry.get("role")) for entry in proof) != ["authorization", "selection"]):
        return "需要用户授权和区域总监选稿的两份 JSON 证据"
    files = {entry["role"]: entry for entry in proof}
    grant = read_json(ROOT / files["authorization"]["path"])
    decision = read_json(ROOT / files["selection"]["path"])
    if (grant.get("authority") != "user" or grant.get("scope") != "room_selection"
            or not isinstance(grant.get("rooms"), list) or room not in grant["rooms"]
            or not present(grant.get("source"))):
        return "用户授权必须注明本房、出处和逐房选稿范围"
    if (decision.get("authority") != "director" or decision.get("scope") != "room_selection"
            or decision.get("room") != room or not present(decision.get("choice"))
            or not present(decision.get("reason"))
            or decision.get("authorization_sha256") != files["authorization"]["sha256"]
            or decision.get("input_sha256") != evidence["input_sha256"]):
        return "总监选稿需绑定授权和本房当前草图，注明匿名编号与依据"
    return None


def evaluate(world, room, record, stage, signatures=None):
    if stage == "delivery":
        shared = source_signatures(world, room, record) if record else None
        result = {}
        for phase in routes():
            for row in evaluate(world, room, record, phase, shared):
                result.setdefault(row["item"], row | {"stage": phase})
        trial_source = (record or {}).get("trial", {}).get("room_document")
        bound = world.document_path(room)
        route = result.get("route_review", {})
        claimed = (record or {}).get("route_review", {}).get("trace")
        if (not trial_source or not bound or digest(ROOT / trial_source) != digest(bound)
                or (route.get("status") == "通过" and
                    not complete_traversal(world, room, record["trial"], claimed, bound=True))):
            result["route_review"] = dict(item="route_review", stage="delivery", status="未验",
                                          action="用正式绑定房源登记整程实走和独立观察后再交付")
        return list(result.values())
    if not record:
        return [{"item": item, "status": "未验", "action": "建立现行房间记录并登记当前来源与证据"}
                for item in routes()[stage]["required"]]
    expected = signatures if signatures is not None else source_signatures(world, room, record)
    checks = record.get("checks", {})
    result = []
    for kind in routes()[stage]["required"]:
        evidence = checks.get(kind, {})
        state = evidence.get("status", "未验")
        action = evidence.get("next", f"保存本阶段的 {kind} 证据后重跑 check")
        if kind == "recovery" and record.get("applicability", {}).get(kind, {}).get("applicable") is False:
            reason = record["applicability"][kind].get("reason")
            if state == "不适用" and reason and len(reason.strip()) >= 5:
                result.append({"item": kind, "status": state, "action": reason})
                continue
        if state == "通过":
            errors = []
            if evidence.get("input_sha256") != expected[kind]:
                errors.append("来源已变或未登记，按当前来源复核后更新指纹")
            proof = evidence.get("artifacts", [])
            if (not isinstance(proof, list) or not proof
                    or any(not isinstance(entry, dict) or not isinstance(entry.get("path"), str)
                           for entry in proof)):
                errors.append("缺证据产物")
                proof = []
            for item in proof:
                path = ROOT / item["path"]
                if not path.resolve().is_relative_to(ROOT) or not validate_file(path, kind):
                    errors.append(f"证据缺失或格式不适用：{item['path']}")
                elif item.get("sha256") != digest(path):
                    errors.append(f"证据哈希不匹配：{item['path']}")
            if kind == "sketch" and {p.get("role") for p in proof} != {"annotated", "silhouette"}:
                errors.append("需要标注草图与无字轮廓两种视图")
            if kind in ("normal_camera", "motion"):
                missing = set(record.get("art_segments", [])) - {item.get("segment") for item in proof}
                if missing:
                    errors.append(f"缺少重点区段的 {kind} 证据：{', '.join(sorted(missing))}")
            if kind == "approval" and not errors:
                error = approval_error(room, record, evidence)
                if error:
                    errors.append(error)
            if kind == "comparison":
                first = checks.get("first_encounter", {}).get("artifacts", [])
                seal_ref = evidence.get("seal_receipt")
                seal_path = ROOT / seal_ref if seal_ref else None
                if not seal_path or not seal_path.is_file() or not seal_path.resolve().is_relative_to(ROOT):
                    errors.append("需要 review seal 生成的首遇封存收据")
                else:
                    receipt = read_json(seal_path)
                    if (not first or receipt.get("observation_sha256") != first[0].get("sha256")
                            or receipt.get("room") != room or not receipt.get("sealed_at")):
                        errors.append("首遇封存收据与房号或观察原件不符")
            if errors:
                state, action = "失败", "；".join(errors)
            elif kind == "approval" and evidence.get("authority") == "director":
                action = "区域总监授权内选稿，仅用于本房施工，不代表用户认可"
            elif not evidence.get("next"):
                action = ("草图文件和来源匹配；构图与玩法需单独审看"
                          if kind == "sketch" else "来源指纹与证据哈希匹配")
        elif state not in ("失败", "未验"):
            state, action = "失败", f"{kind} 对此阶段必需，按实际范围提供证据"
        result.append({"item": kind, "status": state, "action": action})
        if kind == "sketch" and (record.get("stage") == "design" or "candidate_review" in record
                                 or record.get("trial", {}).get("room_document")):
            static = candidate_review(record, expected["sketch"], state)
            result.append(static)
            if record.get("trial", {}).get("room_document"):
                result.append(standing_surfaces(room, ROOT / record["trial"]["room_document"]))
                if state == "通过":
                    candidate = read_json(ROOT / record["trial"]["room_document"])
                    run = source_signatures(world, room, record, candidate)["runtime"]
                    signature = fingerprint({"candidate": static["input_sha256"], "runtime": run}, [])
                    result.append(route_review(world, room, record, signature))
                else:
                    result.append(dict(item="route_review", status="未验", action="先恢复本版本的候选草图与实走来源"))
    return result


def usage(world, catalog, only):
    objects, modes, assemblies = Counter(), Counter(), Counter()
    rows = {}
    for room, entry in world.bindings["rooms"].items():
        if entry["status"] != "authored" or (only and room not in only):
            continue
        place = placed(catalog, catalog.snapshot["rooms"][room])
        groups = {(row["assembly"], row["assembly_instance"]) for row in place if row["assembly"]}
        assemblies.update(group[0] for group in groups)
        objects.update(row["object"] for row in place)
        modes.update(row["object"] + "@" + mode for row in place for mode in row["modes"])
        _, record = read_record(room)
        rows[room] = {"objects": len(place), "assembly_groups": len(groups),
                      "decision": (record or {}).get("design", {}).get("decision"),
                      "actions": (record or {}).get("design", {}).get("actions")}
    pairs = []
    for edge in world.data["doors"]:
        if edge["a"] not in rows or edge["b"] not in rows:
            continue
        a, b = (rows[edge[key]]["actions"] for key in ("a", "b"))
        pairs.append({"via": edge["id"], "rooms": [edge["a"], edge["b"]],
                      "shared_action_steps": sorted(set(a or []) & set(b or [])),
                      "needs_design_read": a is None or b is None})
    return {
        "authored_room_count": len(rows), "room_details": rows,
        "selection": sorted(only) if only else "全部正式 authored 绑定",
        "expanded_instances": dict(objects), "effective_modes": dict(modes),
        "assembly_provenance_groups": dict(assemblies),
        "authored_adjacency": pairs,
        "missing_semantic_records": sorted(k for k, r in rows.items() if not r["actions"]),
        "interpretation": "展开成员和预组来源分别读，频率用于取样；相邻动作重合须看来向、节奏和实际画面。",
    }

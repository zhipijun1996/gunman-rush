#!/usr/bin/env python3
"""Import a checked, immutable content release. The running game never uses HTTP.

contract.py is the byte-for-byte producer contract. Change it at the producer,
then synchronize both consumers together; do not independently fork its rules.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import sys
import tempfile
from urllib.error import URLError
from urllib.parse import urljoin, urlsplit, unquote
from urllib.request import HTTPRedirectHandler, Request, build_opener

from contract import (
    ContractError, canonical_bytes, load_json_bytes, sha256_bytes,
    safe_relative_path, validate_latest, validate_manifest, validate_upgrade,
)

ORIGIN = "https://clock-world-explorer-1117.zhipijun1996.chatgpt.site"
CHANNEL_PATH = "/exports/channel-v1/"
LATEST_URL = ORIGIN + CHANNEL_PATH + "latest.json"
MAX_CONTENT = 16 * 1024 * 1024
MAX_METADATA = 1024 * 1024
ROOT = Path(__file__).resolve().parents[2]
DEFAULT_DEST = ROOT / "production/config/imported_world"
SHA = re.compile(r"^[0-9a-f]{64}$")


def require(test: bool, message: str) -> None:
    if not test:
        raise ContractError(message)


def approved_url(url: str) -> str:
    parsed = urlsplit(url)
    require(parsed.scheme == "https" and parsed.netloc == urlsplit(ORIGIN).netloc,
            "source_origin_not_allowed")
    require(not parsed.query and not parsed.fragment and not parsed.username and not parsed.password,
            "source_url_invalid")
    decoded = unquote(parsed.path)
    require(parsed.path == decoded and "\\" not in decoded and decoded.startswith(CHANNEL_PATH),
            "source_path_not_allowed")
    safe_relative_path(decoded[len(CHANNEL_PATH):])
    return url


class SameOriginRedirects(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        approved_url(newurl)
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def fetch(url: str, limit: int) -> bytes:
    approved_url(url)
    opener = build_opener(SameOriginRedirects())
    try:
        with opener.open(Request(url, headers={"User-Agent": "clock-world-content-import/1"}), timeout=20) as response:
            approved_url(response.url)
            raw = response.read(limit + 1)
    except (URLError, TimeoutError, OSError) as error:
        raise ContractError(f"content_download_failed: {error}") from error
    require(len(raw) <= limit, "content_download_too_large")
    return raw


def metadata(raw: bytes) -> dict:
    require(len(raw) <= MAX_METADATA, "metadata_too_large")
    value = load_json_bytes(raw)
    require(isinstance(value, dict), "metadata_object_required")
    return value


def read_release(manifest_path: Path) -> tuple[dict, bytes, bytes, str]:
    manifest_path = manifest_path.resolve(strict=True)
    manifest_raw = manifest_path.read_bytes()
    manifest = metadata(manifest_raw)
    descriptor = manifest.get("bundle")
    require(isinstance(descriptor, dict), "manifest_bundle_object_required")
    payload_path = safe_relative_path(descriptor.get("path", ""))
    require(payload_path == "content.json", "bundle_path_must_be_content_json")
    content_path = (manifest_path.parent / payload_path).resolve(strict=True)
    require(content_path.parent == manifest_path.parent, "local_bundle_path_escape")
    require(content_path.stat().st_size <= MAX_CONTENT, "content_too_large")
    raw = content_path.read_bytes()
    bundle = validate_manifest(manifest, raw)
    return bundle, manifest_raw, raw, "local-package"


def read_remote(manifest_url: str | None) -> tuple[dict, bytes, bytes, str]:
    latest = None
    if manifest_url is None:
        latest = metadata(fetch(LATEST_URL, MAX_METADATA))
        validate_latest(latest)
        manifest_url = urljoin(LATEST_URL, safe_relative_path(latest["manifest"]["path"]))
    approved_url(manifest_url)
    manifest_raw = fetch(manifest_url, MAX_METADATA)
    if latest is not None:
        require(len(manifest_raw) == latest["manifest"]["size_bytes"], "manifest_size_mismatch")
        require(sha256_bytes(manifest_raw) == latest["manifest"]["sha256"], "manifest_hash_mismatch")
    manifest = metadata(manifest_raw)
    descriptor = manifest.get("bundle")
    require(isinstance(descriptor, dict), "manifest_bundle_object_required")
    relative = safe_relative_path(descriptor.get("path", ""))
    require(relative == "content.json", "bundle_path_must_be_content_json")
    bundle_url = urljoin(manifest_url, relative)
    raw = fetch(bundle_url, MAX_CONTENT)
    bundle = validate_manifest(manifest, raw)
    expected = f"{CHANNEL_PATH}releases/{manifest['bundle']['sha256']}/manifest.json"
    require(urlsplit(manifest_url).path == expected, "immutable_manifest_path_mismatch")
    if latest is not None:
        for field in ("world_id", "content_version", "source_model_sha256"):
            require(latest[field] == manifest[field], f"latest_{field}_mismatch")
        require(latest["bundle_sha256"] == manifest["bundle"]["sha256"], "latest_bundle_hash_mismatch")
    return bundle, manifest_raw, raw, manifest_url


def safe_local(root: Path, relative: str) -> Path:
    relative = safe_relative_path(relative)
    resolved = (root / relative).resolve()
    require(resolved.is_relative_to(root.resolve()), "installed_path_escape")
    return resolved


def installed(dest: Path) -> tuple[dict, dict] | None:
    lock_path = dest / "current.lock.json"
    if not lock_path.exists():
        return None
    lock = metadata(lock_path.read_bytes())
    require(lock.get("format") == "clock-world-content-lock" and lock.get("schema_version") == 1,
            "lock_format_unsupported")
    sha = lock.get("bundle_sha256", "")
    require(isinstance(sha, str) and bool(SHA.fullmatch(sha)), "lock_hash_invalid")
    require(lock.get("manifest_path") == f"releases/{sha}/manifest.json", "lock_manifest_path_invalid")
    require(lock.get("content_path") == f"releases/{sha}/content.json", "lock_content_path_invalid")
    bundle, _, raw, _ = read_release(safe_local(dest, lock["manifest_path"]))
    require(sha256_bytes(raw) == sha, "lock_bundle_hash_mismatch")
    for field in ("world_id", "content_version", "source_model_sha256"):
        require(lock.get(field) == bundle.get(field), f"lock_{field}_mismatch")
    return lock, bundle


def check_equipment_workshops(bundle: dict) -> None:
    """Verify that every offered three-level item can reach exactly one actual workbench."""
    data = bundle["data"]
    commerce = data["commerce"]
    owners = commerce.get("equipment_upgrade_owners")
    if "equipment_upgrade_owners" not in commerce and "equipment_upgrade_rule" not in commerce:
        version = re.fullmatch(r"world-room-model-(\d+)", bundle["content_version"])
        if not version or int(version.group(1)) < 38:
            return
    upgradeable = {item["id"] for item in data["equipment"] if item["max_level"] == 3}
    require(isinstance(owners, dict) and set(owners) == upgradeable, "equipment_workshop_coverage_invalid")
    benches = commerce.get("equipment_upgrade_rooms")
    require(isinstance(benches, list) and all(isinstance(room, str) for room in benches)
            and len(set(benches)) == len(benches), "equipment_workshop_rooms_invalid")
    npcs = {npc["id"]: npc for npc in data["npcs"]}
    served = set()
    for item, owner in owners.items():
        npc = npcs.get(owner) if isinstance(owner, str) else None
        require(npc is not None and "equipment_upgrade" in npc.get("services", [])
                and npc["room"] in benches, f"equipment_workshop_owner_invalid:{item}")
        served.add(npc["room"])
    require(served == set(benches), "equipment_workshop_rooms_invalid")


def check_bindings(bundle: dict, bindings_path: Path) -> None:
    if not bindings_path.exists():
        return
    bindings = metadata(bindings_path.read_bytes())
    require(bindings.get("format") == "clock-world-runtime-bindings" and bindings.get("schema_version") == 1,
            "bindings_format_unsupported")
    require(bindings.get("world_id") == bundle["world_id"], "bindings_world_mismatch")
    sections = {"rooms": "rooms", "npcs": "npcs", "enemy_species": "enemy_species",
                "equipment_effects": "equipment", "event_triggers": "events"}
    encounters = {row["id"]: row for row in bundle["data"]["encounters"]}
    for section, table in sections.items():
        rows = bindings.get(section)
        require(isinstance(rows, dict), f"bindings_{section}_object_required")
        indexed = {row["id"]: row for row in bundle["data"][table]}
        for identifier, row in rows.items():
            require(identifier in indexed and isinstance(row, dict), f"binding_unknown_id:{section}:{identifier}")
            if section == "rooms":
                resource = row.get("document_path", "")
                require(isinstance(resource, str) and resource.startswith(("res://rooms/", "res://tests/")), "room_binding_path_invalid")
                relative = safe_relative_path(resource[6:])
                require(relative.endswith(".json"), "room_binding_document_required")
                path = safe_local(ROOT / "production", relative)
                require(path.is_file(), f"room_binding_missing:{identifier}")
                document = load_json_bytes(path.read_bytes())
                require(document.get("schema") == 3 and document.get("room_id") == identifier,
                        f"room_binding_identity_mismatch:{identifier}")
                status = row.get("status")
                require(status in ("authored", "placeholder", "integration_test"), "room_binding_status_required")
                require(document.get("reception", False) is (status == "placeholder"), "room_reception_status_mismatch")
                if status in ("authored", "placeholder"):
                    directory = "rooms/world/receivers" if status == "placeholder" else "rooms/world"
                    require(relative == f"{directory}/{identifier}.json", "room_binding_path_invalid")
                    check_room_construction(document, indexed[identifier], status, rows, encounters)
                check_room_content_links(document, bundle, bindings)
                if status == "authored":
                    check_map_coin_chests(document, bundle["data"]["coin_caches"])


def check_room_construction(document: dict, room: dict, status: str, bindings: dict, encounters: dict) -> None:
    """Only the installed rooms constrain a release's new construction data."""
    rid = room["id"]
    authoring = room.get("authoring")
    construction = authoring.get("construction") if isinstance(authoring, dict) else None
    require(isinstance(construction, dict), f"room_construction_required:{rid}")
    scale = construction.get("scale")
    decision = authoring.get("construction_scale")
    require(isinstance(scale, dict) and isinstance(decision, dict)
            and scale.get("isotropic") is True and decision.get("isotropic") is True
            and all(type(row.get(axis)) in (int, float) for row in (scale, decision) for axis in ("x", "y"))
            and scale["x"] > 0
            and scale["x"] == scale.get("y") == decision.get("x") == decision.get("y"),
            f"room_construction_scale_invalid:{rid}")
    bounds = construction.get("bounds_world")
    playable = document.get("bounds")
    mismatch = f"room_construction_bounds_mismatch:{rid}"
    require(world_rectangle(bounds) and world_rectangle(playable), mismatch)
    compact = playable != bounds
    if compact:
        sites = document.get("sites", {})
        require(status == "authored" and isinstance(sites, dict) and any(
            encounter.get("room") == rid and encounter.get("kind") in ("main_boss", "optional_boss")
            and isinstance(sites.get(key), dict)
            and isinstance(sites[key].get("arena"), dict) and sites[key]["arena"].get("whole_room") is True
            and isinstance(sites[key].get("boss"), dict) and sites[key]["boss"].get("bounds") == playable
            for key, encounter in encounters.items()), mismatch)
        require(all(bounds[i] <= playable[i] and playable[i] + playable[i+2] <= bounds[i] + bounds[i+2]
                    for i in (0, 1)), mismatch)
    doors = construction.get("doors")
    exits = document.get("exits", {})
    require(isinstance(doors, list) and isinstance(exits, dict), f"room_construction_doors_invalid:{rid}")
    openings = {d["id"]: d for d in doors if isinstance(d, dict) and d.get("kind") == "physical" and "id" in d}
    if status == "authored":
        require(openings.keys() <= exits.keys(), f"room_construction_door_missing:{rid}")
    else:
        expected = {key for key, door in openings.items()
                    if bindings.get(door.get("other_room"), {}).get("status") == "authored"}
        require(exits.keys() == expected and expected, f"room_reception_exits_mismatch:{rid}")
    for key, gate in exits.items():
        if key not in openings and isinstance(gate, dict) and "span" not in gate:
            continue  # Interior transitions are site interactions.
        label = f"room_construction_opening_mismatch:{rid}/{key}"
        opening = openings.get(key, {})
        endpoints = opening.get("opening_world")
        require(opening.get("axis") in ("h", "v") and isinstance(endpoints, list) and len(endpoints) == 2,
                label)
        require(isinstance(gate, dict) and all(isinstance(pair, list) and len(pair) == 2
                and all(type(value) in (int, float) for value in pair)
                for pair in [*endpoints, gate.get("point"), gate.get("span")]), label)
        along = 0 if opening["axis"] == "h" else 1
        normal = 1 - along
        plane = endpoints[0][normal]
        start, stop = endpoints[0][along], endpoints[1][along]
        if compact:
            width = stop - start
            require(endpoints[1][normal] == plane and 0 < width <= playable[along+2]
                    and bounds[along] <= start < stop <= bounds[along] + bounds[along+2], label)
            require(plane in (bounds[normal], bounds[normal] + bounds[normal+2]), label)
            side = -1 if plane == bounds[normal] else 1
            direction = [0, 0]
            direction[normal] = side
            require(gate.get("direction") == direction, label)
            plane = playable[normal] if side < 0 else playable[normal] + playable[normal+2]
            # Match the runtime projection: shift the complete surveyed segment
            # by the minimum distance necessary to put it on the same edge.
            start = max(playable[along], min(start, playable[along] + playable[along+2] - width))
            stop = start + width
            require(start <= gate["point"][along] <= stop, label)
        require(abs(gate["point"][normal] - plane) <= .01
                and abs(gate["span"][0] - start) <= .01 and abs(gate["span"][1] - stop) <= .01, label)


def check_map_coin_chests(document: dict, caches: list[dict]) -> None:
    """Every fixed map income in a completed room has one playable chest."""
    room = document["room_id"]
    expected = {cache["id"] for cache in caches if cache["room"] == room}
    placed = set()
    for entity in document["entities"].values():
        if entity.get("definition_id") != "interaction.coin_chest":
            continue
        cache = entity.get("properties", {}).get("cache_id")
        if not cache:  # The room can also have an explicitly authored extra chest.
            continue
        require(isinstance(cache, str) and cache in expected, f"coin_chest_wrong_room:{room}:{cache}")
        require(cache not in placed and cache not in document.get("sites", {}), f"coin_chest_duplicate:{room}:{cache}")
        placed.add(cache)
    missing = sorted(expected - placed)
    require(not missing, f"coin_chest_missing:{room}:{','.join(missing)}")


def world_coordinates(value, length):
    return isinstance(value, list) and len(value) == length and all(
        type(n) in (float, int) and abs(n) <= 1_000_000 for n in value
    )


def world_rectangle(value):
    return world_coordinates(value, 4) and value[2] > 0 and value[3] > 0


def check_encounter_arena(arena, entities, used):
    trigger = arena.get("trigger") if isinstance(arena, dict) else None
    require(world_rectangle(trigger), "encounter_arena_trigger_required")
    warning = arena.get("warning_seconds", 1.0)
    require(type(warning) in (float, int) and 0 < warning <= 1_000_000, "encounter_arena_warning_invalid")
    panels = []
    for field in ("entry_gate", "exit_gate"):
        gate = arena.get(field)
        entity = entities.get(gate, {}) if isinstance(gate, str) else {}
        props = entity.get("properties", {})
        mode = props.get("gate_mode", "signal")
        require(entity.get("definition_id") == "gate.masonry" and gate not in used
                and props.get("state_scope") == "attempt" and mode in ("signal", "portcullis"),
                f"encounter_arena_gate_invalid:{gate}")
        reach = props.get("tether_reach", 0)
        require(type(reach) in (int, float) and 0 <= reach <= 1_000_000, f"invalid_tether_reach:{gate}")
        if mode == "portcullis":
            panel = props.get("bounds")
            require(world_rectangle(panel) and 12 <= panel[2] <= 64 and panel[3] >= 56,
                    f"encounter_arena_gate_bounds:{gate}")
            panels.append(panel)
        else:
            require(reach == 0, f"tether_requires_portcullis:{gate}")
        for other in entities.values():
            properties = other.get("properties", {})
            require(properties.get("result_target_id") != gate and not any(
                isinstance(link, dict) and link.get("target") == gate for link in properties.get("links", [])
            ), f"encounter_arena_gate_has_driver:{gate}")
        used.add(gate)
    require(len(panels) != 1, "encounter_arena_gate_pair_mismatch")
    if panels:
        west, east = sorted(panels, key=lambda p: p[0])
        require(trigger[0] >= west[0] + west[2] + 24 and trigger[0] + trigger[2] <= east[0] - 24,
                "encounter_arena_trigger_at_gate")


def project_view_size():
    settings = (ROOT / "production/project.godot").read_text(encoding="utf-8")
    dimensions = dict(re.findall(r"^window/size/viewport_(width|height)=(\d+)$", settings, re.M))
    require(dimensions.keys() == {"width", "height"}, "native_boss_viewport_size_required")
    return (int(dimensions["width"]), int(dimensions["height"]))


def check_native_boss(key, site, encounter, document):
    boss = site["boss"]
    factories = {"bellstrider": "bellstrider", "windkeeper": "windkeeper_storm"}
    require(isinstance(boss, dict) and isinstance(boss.get("id"), str) and boss["id"] in factories
            and world_coordinates(boss.get("at"), 2) and world_rectangle(boss.get("bounds")),
            f"invalid_native_boss:{key}")
    expected = encounter.get("appearance_contract", {}).get("main_game_binding", {}).get("factory_key")
    require(factories[boss["id"]] == expected, f"native_boss_contract_mismatch:{key}")
    x, y, width, height = boss["bounds"]
    px, py = boss["at"]
    left, top, room_width, room_height = document["bounds"]
    require(left <= x <= px < x + width <= left + room_width
            and top <= y <= py < y + height <= top + room_height,
            f"native_boss_outside_room:{key}")
    require("arena" in site and "waves" not in site and "victory_only" not in site,
            f"native_boss_requires_exclusive_arena:{key}")
    require(site["arena"].get("whole_room") is True and boss["bounds"] == document["bounds"],
            f"native_boss_whole_room_mismatch:{key}")
    camera = document.get("camera", {})
    require(isinstance(camera, dict), f"native_boss_frame_required:{key}")
    zoom = camera.get("zoom")
    require(type(zoom) in (int, float) and zoom > 0
            and all(abs(length * zoom - px) < .01 for length, px in zip((width, height), project_view_size())),
            f"native_boss_one_screen_required:{key}")
    zones = camera.get("zones")
    require(isinstance(zones, list) and all(isinstance(zone, dict) and zone.get("display") == boss["bounds"]
            and zone.get("zoom", zoom) == zoom for zone in zones), f"native_boss_frame_mismatch:{key}")
    fights = [zone for zone in zones if zone.get("encounter") == key]
    require(len(fights) == 1 and fights[0].get("profile", camera.get("profile")) == "fixed_arena",
            f"native_boss_frame_required:{key}")
    panels = [document["entities"][site["arena"][field]]["properties"].get("bounds")
              for field in ("entry_gate", "exit_gate")]
    require(all(world_rectangle(panel) for panel in panels), f"native_boss_gates_off_rim:{key}")
    west, east = sorted(panels)
    require(west[0] + west[2] == x and east[0] == x + width
            and all(panel[1] + panel[3] == y + height for panel in panels), f"native_boss_gates_off_rim:{key}")


NONCOMBATANTS = ("enemy.chime_target", "enemy.shell_beetle")


def check_room_content_links(document: dict, bundle: dict, bindings: dict) -> None:
    """Keep installed room references valid when switching the content lock.

    Authored entities select registered profiles directly. Planning groups,
    suggested counts and room membership impose no restrictions here.
    """
    refs = document.get("content_bindings", {})
    require(isinstance(refs, dict) and set(refs) <= {"enemy_instances"},
            "room_content_bindings_invalid")
    links = refs.get("enemy_instances", {})
    entities = document.get("entities")
    species_bindings = bindings.get("enemy_species")
    require(isinstance(links, dict) and isinstance(entities, dict), "room_enemy_bindings_invalid")
    require(isinstance(species_bindings, dict), "bindings_enemy_species_object_required")
    profiles = {row["id"]: row for row in bundle["data"]["enemy_drop_profiles"]}
    species_ids = {row["id"] for row in bundle["data"]["enemy_species"]}
    for instance_id, link in links.items():
        require(isinstance(link, dict) and set(link) == {"species_id", "drop_profile_id"},
                f"room_enemy_binding_invalid:{instance_id}")
        species_id, profile_id = link["species_id"], link["drop_profile_id"]
        require(isinstance(species_id, str) and species_id in species_ids,
                f"room_enemy_species_unknown:{instance_id}")
        require(isinstance(profile_id, str) and profile_id in profiles,
                f"room_enemy_drop_profile_unknown:{instance_id}")
        require(profiles[profile_id]["species_id"] == species_id,
                f"room_enemy_drop_species_mismatch:{instance_id}")
        entity = entities.get(instance_id)
        if isinstance(entity, dict) and entity.get("definition_id") in NONCOMBATANTS:
            raise ContractError(f"noncombatant_drop_not_allowed:{instance_id}")
        mapped = species_bindings.get(species_id)
        require(isinstance(entity, dict) and isinstance(mapped, dict)
                and isinstance(entity.get("definition_id"), str)
                and entity["definition_id"].startswith("enemy.")
                and entity["definition_id"] == mapped.get("definition_id"),
                f"room_enemy_definition_mismatch:{instance_id}")
    encounters = {row["id"]: row for row in bundle["data"]["encounters"]}
    assigned = set()
    exclusive = set()
    gates = set()
    sites = document.get("sites", {})
    require(isinstance(sites, dict), "room_sites_invalid")
    for key, site in sites.items():
        if key not in encounters and not (isinstance(site, dict) and "waves" in site) and not key.startswith("enc_"):
            continue
        encounter = encounters.get(key, {})
        require(encounter.get("room") == document["room_id"] and isinstance(site, dict),
                f"encounter_room_mismatch:{key}")
        require(world_coordinates(site.get("at"), 2), f"invalid_encounter_site:{key}")
        require("start_at" not in site or world_coordinates(site["start_at"], 2), f"invalid_encounter_start:{key}")
        if "arena" in site:
            check_encounter_arena(site["arena"], entities, gates)
        if "boss" in site:
            check_native_boss(key, site, encounter, document)
            continue
        waves = site.get("waves")
        require(isinstance(waves, list) and waves, f"encounter_waves_required:{key}")
        members = set()
        for wave in waves:
            require(isinstance(wave, list) and wave, f"encounter_empty_wave:{key}")
            for member in wave:
                require(isinstance(member, str) and member not in assigned, f"encounter_member_invalid:{key}")
                entity = entities.get(member)
                require(isinstance(entity, dict) and str(entity.get("definition_id", "")).startswith("enemy.")
                        and entity["definition_id"] not in NONCOMBATANTS, f"encounter_enemy_required:{member}")
                assigned.add(member)
                members.add(member)
        purse = site.get("victory_only", [])
        require(isinstance(purse, list), f"encounter_purse_invalid:{key}")
        if encounter.get("payout_contract", {}).get("disable_legacy_death_drop"):
            purse = [*purse, *members]
        for member in purse:
            require(isinstance(member, str) and member in members and member not in links,
                    f"encounter_purse_member_invalid:{member}")
            exclusive.add(member)

    for instance_id, entity in entities.items():
        require(isinstance(entity, dict), f"room_entity_invalid:{instance_id}")
        if entity.get("definition_id") in NONCOMBATANTS:
            continue
        if str(entity.get("definition_id", "")).startswith("enemy."):
            require(instance_id in links or instance_id in exclusive, f"room_enemy_unbound:{instance_id}")


def make_lock(manifest: dict, source: str) -> dict:
    sha = manifest["bundle"]["sha256"]
    return {"format": "clock-world-content-lock", "schema_version": 1,
            "world_id": manifest["world_id"], "content_version": manifest["content_version"],
            "source_model_sha256": manifest["source_model_sha256"], "bundle_sha256": sha,
            "manifest_path": f"releases/{sha}/manifest.json", "content_path": f"releases/{sha}/content.json",
            "source_manifest": source}


def atomic_write(path: Path, raw: bytes) -> None:
    fd, temporary = tempfile.mkstemp(prefix=".write-", dir=path.parent)
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(raw)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def import_release(bundle: dict, manifest_raw: bytes, raw: bytes, source: str,
                   dest: Path, dry_run: bool = False, rollback: bool = False) -> dict:
    dest = dest.resolve()
    manifest = metadata(manifest_raw)
    bundle = validate_manifest(manifest, raw)
    check_equipment_workshops(bundle)
    check_bindings(bundle, dest / "bindings.json")
    current = installed(dest)
    sha = manifest["bundle"]["sha256"]
    if current is not None and current[0]["bundle_sha256"] != sha and not rollback:
        validate_upgrade(current[1], bundle, current[0]["bundle_sha256"])
    result = {"ok": True, "changed": current is None or current[0]["bundle_sha256"] != sha,
              "check_only": dry_run, "world_id": bundle["world_id"], "content_version": bundle["content_version"],
              "bundle_sha256": sha, "counts": manifest["counts"],
              "required_bindings": len(bundle["required_bindings"])}
    if dry_run or not result["changed"]:
        return result
    dest.mkdir(parents=True, exist_ok=True)
    lease_path = dest / ".import.lock"
    try:
        lease = os.open(lease_path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    except FileExistsError as error:
        raise ContractError("import_already_running") from error
    stage = None
    try:
        os.close(lease)
        # Re-read after taking the lease so simultaneous imports cannot overwrite
        # a newer pointer based on a stale comparison.
        locked_current = installed(dest)
        require((locked_current or ({},))[0].get("bundle_sha256") == (current or ({},))[0].get("bundle_sha256"),
                "current_content_changed_retry")
        releases = dest / "releases"
        releases.mkdir(exist_ok=True)
        release = releases / sha
        if release.exists():
            _, existing_manifest, existing_raw, _ = read_release(release / "manifest.json")
            require(existing_manifest == manifest_raw and existing_raw == raw, "immutable_release_conflict")
        else:
            stage = Path(tempfile.mkdtemp(prefix=".import-", dir=releases))
            atomic_write(stage / "content.json", raw)
            atomic_write(stage / "manifest.json", manifest_raw)
            os.replace(stage, release)
            stage = None
        atomic_write(dest / "current.lock.json", canonical_bytes(make_lock(manifest, source)))
    finally:
        if stage is not None:
            shutil.rmtree(stage)
        lease_path.unlink(missing_ok=True)
    return result


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    inputs = parser.add_mutually_exclusive_group()
    inputs.add_argument("--manifest", help="Immutable HTTPS manifest URL from the configured Site")
    inputs.add_argument("--package", type=Path, help="Local manifest.json from a downloaded release")
    inputs.add_argument("--rollback", help="SHA256 of an already imported release")
    parser.add_argument("--check", action="store_true", help="Validate and show the proposed update without writing")
    parser.add_argument("--expect-sha", help="Reject a discovered release unless it has this SHA256")
    parser.add_argument("--dest", type=Path, default=DEFAULT_DEST, help=argparse.SUPPRESS)
    args = parser.parse_args(argv)
    try:
        if args.rollback:
            require(bool(SHA.fullmatch(args.rollback)), "rollback_hash_invalid")
            bundle, manifest_raw, raw, source = read_release(args.dest / "releases" / args.rollback / "manifest.json")
            source = "installed-release"
        elif args.package:
            bundle, manifest_raw, raw, source = read_release(args.package)
        else:
            bundle, manifest_raw, raw, source = read_remote(args.manifest)
        if args.expect_sha:
            require(sha256_bytes(raw) == args.expect_sha, "requested_content_hash_mismatch")
        result = import_release(bundle, manifest_raw, raw, source, args.dest, args.check, bool(args.rollback))
        print(json.dumps(result, ensure_ascii=False, indent=2))
        return 0
    except (ContractError, OSError, KeyError, TypeError, ValueError) as error:
        print(json.dumps({"ok": False, "error": str(error)}, ensure_ascii=False), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())

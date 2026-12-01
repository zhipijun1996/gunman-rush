class_name FixedWorldState
extends RefCounted
## One committed world revision. Scene instances never own permanent receipts.
signal committed(revision: int)
signal grants_committed(revision: int, awards: Array[Dictionary])
var storage: WorldSaveService
var content: FixedWorldProvider
var revision := 0
var error := ""
var capture_live: Callable

func candidate() -> Dictionary:
	var result := value.duplicate(true)
	if capture_live.is_valid(): capture_live.call(result)
	return result
var value: Dictionary = {}
var maximum_attack_rank: int = -1

func fresh(max_hp: float, armed := true) -> Dictionary:
	return {"services":WorldServices.empty_ledger(),"gear_ids":{"carried":[],"delivered":[]},"story_hosts":{},"mechanisms":{},"flags":["gun"] if armed else [],"receipts":{},"inventory":{},"cycle":1,"enemies":{},
		"hp":max_hp,"combat_energy":0.0,"rest":{"room":str(content.data.start_room),"entry":"","point":content.data.start_point.duplicate()},
		"room":str(content.data.start_room),"entry":"","explored":[],"content_version":content.data.content_version}

func restore() -> bool:
	return restore_profile(storage.load_profile())

func restore_profile(loaded: Dictionary, catalog: WorldContentCatalog = null) -> bool:
	if not loaded.get("accepted",false):
		error = storage.status
		return false
	if loaded.payload.is_empty():
		error = "no_world_save"
		return false
	var candidate: Dictionary = loaded.payload.duplicate(true)
	if candidate.has("services") and candidate.services is Dictionary:
		candidate.services = WorldServices.normalize(candidate.services)
	if not valid(candidate):
		storage.blocked = true
		error = "invalid_world_payload"
		return false
	# Stable facts survive compatible content revisions; unavailable positions return
	# to an implemented registered rest, then the campaign start. Never overwrite on read.
	if content.room(str(candidate.rest.room)).is_empty() and (catalog==null or not catalog.lookup("rooms",str(candidate.rest.room)).ok):
		candidate.rest = fresh(float(candidate.hp)).rest
	if content.room(str(candidate.room)).is_empty() or not valid_entry(str(candidate.room),str(candidate.entry)):
		var rest: Dictionary = candidate.rest
		candidate.room = rest.room if not content.room(str(rest.room)).is_empty() else str(content.data.start_room)
		candidate.entry = ""
	candidate.content_version = content.data.content_version
	if not candidate.has("services"): candidate.services=WorldServices.empty_ledger()
	if not candidate.has("combat_energy"): candidate.combat_energy=0.0
	if not candidate.has("gear_ids"):
		candidate.gear_ids={"carried":[],"delivered":[]}
		for action: Dictionary in content.data.actions:
			if action.get("type")=="time_gear" and candidate.receipts.has(action.id): candidate.gear_ids.carried.append(str(action.reward_id))
		var count:=int(candidate.inventory.get("delivered_gears",0))
		while count>0 and not candidate.gear_ids.carried.is_empty():
			candidate.gear_ids.delivered.append(candidate.gear_ids.carried.pop_front());count-=1
	if not candidate.has("story_hosts"): candidate.story_hosts={}
	if not candidate.has("mechanisms"):candidate.mechanisms={}
	value = candidate
	revision = int(loaded.revision)
	return true

func valid(candidate: Dictionary) -> bool:
	if not candidate.get("inventory") is Dictionary: return false
	for id: Variant in candidate.inventory:
		var quantity: Variant=candidate.inventory[id]
		if not id is String or not (quantity is int or quantity is float) or not is_finite(quantity) or quantity<0 or floorf(quantity)!=quantity: return false
	if candidate.has("mechanisms"):
		if not candidate.mechanisms is Dictionary:return false
		for id: Variant in candidate.mechanisms:
			var row: Variant=candidate.mechanisms[id]
			if not id is String or not row is Dictionary:return false
			if not WorldElementCatalog.state_error(row).is_empty(): return false
	if candidate.has("story_hosts"):
		if not candidate.story_hosts is Dictionary: return false
		for key: Variant in candidate.story_hosts:
			if not key is String or not candidate.story_hosts[key] is String: return false
	if candidate.has("gear_ids"):
		if not candidate.gear_ids is Dictionary: return false
		var seen: Dictionary={}
		for field: String in ["carried","delivered"]:
			if not candidate.gear_ids.get(field) is Array: return false
			for id: Variant in candidate.gear_ids[field]:
				if not id is String or seen.has(id): return false
				seen[id]=true
		if candidate.gear_ids.carried.size()!=int(candidate.get("inventory",{}).get("time_gear",0)):return false
		if candidate.gear_ids.delivered.size()!=int(candidate.get("inventory",{}).get("delivered_gears",0)):return false
	if candidate.has("combat_energy"):
		if not (candidate.combat_energy is int or candidate.combat_energy is float) or not is_finite(candidate.combat_energy) or candidate.combat_energy<0: return false
	if candidate.has("services") and (not candidate.services is Dictionary or not WorldServices.valid_ledger(WorldServices.normalize(candidate.services))): return false
	for key: String in ["flags","explored"]:
		if not candidate.get(key) is Array: return false
	if maximum_attack_rank>=0:
		if int(candidate.inventory.get("attack_rank",0))>maximum_attack_rank: return false
		if "skill_tier_2" in candidate.flags and "skill_tier_1" not in candidate.flags: return false
	for key: String in ["receipts","inventory","enemies","rest"]:
		if not candidate.get(key) is Dictionary: return false
	if candidate.has("services"):
		var gear := WorldServices.normalize(candidate.services)
		if not EquipmentCatalog.legal_loadout(gear.owned,gear.equipped,EquipmentCatalog.capacity(candidate.inventory)): return false
	if not candidate.get("room") is String or not candidate.get("entry") is String: return false
	if candidate.rest.has("entry") and not candidate.rest.entry is String: return false
	if not candidate.rest.get("room") is String or not candidate.rest.get("point") is Array or candidate.rest.point.size()!=2: return false
	for v: Variant in candidate.rest.point:
		if not (v is float or v is int) or not is_finite(v): return false
	if not (candidate.get("hp") is float or candidate.get("hp") is int) or not is_finite(candidate.hp) or candidate.hp<=0: return false
	if not (candidate.get("cycle") is float or candidate.get("cycle") is int) or candidate.cycle<1 or floorf(candidate.cycle)!=candidate.cycle: return false
	for key: String in ["flags","explored"]:
		for item: Variant in candidate[key]:
			if not item is String: return false
	for id: Variant in candidate.receipts:
		var receipt: Variant = candidate.receipts[id]
		if not id is String or not receipt is Dictionary or receipt.get("source")!=id: return false
		if not receipt.get("source_hash") is String or receipt.source_hash.length()!=64: return false
		if not (receipt.get("revision") is float or receipt.get("revision") is int) or receipt.revision<1: return false
	return valid_enemy_snapshots(candidate.enemies)

static func valid_enemy_snapshots(enemies: Variant) -> bool:
	if not enemies is Dictionary: return false
	for id: Variant in enemies:
		var enemy: Variant = enemies[id]
		if not id is String or not enemy is Dictionary: return false
		if enemy.has("corpse") and not EnemyFeedback01Remains.valid_presentation_snapshot(enemy.corpse): return false
		if not (enemy.get("health") is float or enemy.get("health") is int) or not is_finite(enemy.health) or enemy.health<0: return false
		for key: String in ["position","home","locked_direction","attack_goal","attack_origin"]:
			if not enemy.get(key) is Array or enemy[key].size()!=2: return false
			for coordinate: Variant in enemy[key]:
				if not (coordinate is float or coordinate is int) or not is_finite(coordinate): return false
		for key: String in ["state_time","cooldown","serial","direction"]:
			if not (enemy.get(key) is float or enemy.get(key) is int) or not is_finite(enemy[key]): return false
		if not enemy.get("state") is String: return false
	return true

func valid_entry(room_id: String, door_id: String) -> bool:
	if door_id.is_empty(): return true
	var room := content.room(room_id)
	if room.get("exits", {}).has(door_id): return true
	for door: Dictionary in room.get("doors",[]):
		if door.id == door_id: return true
	return false

## Shared completion point for collections, purchases and grants authored as world actions.
## Payment, receipts and rights commit together. No presentation data enters the save.
func commit_grants(candidate: Dictionary, expected_revision: int, descriptions: Array=[]) -> bool:
	var before:=value
	if not commit(candidate,expected_revision): return false
	var added:=WorldGrantResult.resolve(before,candidate,descriptions)
	if not added.is_empty(): grants_committed.emit(expected_revision+1,added)
	return true

func commit(candidate: Dictionary, expected_revision: int) -> bool:
	if expected_revision != revision or not valid(candidate):
		error = "invalid_or_stale_revision"
		return false
	if not storage.commit(candidate,revision+1):
		error = storage.status
		return false
	value = candidate.duplicate(true)
	revision += 1
	error = ""
	committed.emit(revision)
	return true

func has(flag: String) -> bool:
	return flag in value.get("flags",[])

func holds(requirements: Array) -> bool:
	if requirements.is_empty(): return true
	for clause: Array in requirements:
		var accepted := true
		for flag: String in clause:
			if ">=" in flag:
				var parts:=flag.split(">=")
				if int(value.inventory.get(parts[0],0))<int(parts[1]): accepted=false
			elif flag.begins_with("equipped:"):
				if flag.trim_prefix("equipped:") not in value.services.equipped: accepted = false
			elif not has(flag): accepted = false
		if accepted: return true
	return false

func action_candidate(id: String, room_id: String, section_id: String="main") -> Dictionary:
	var action := content.action(id)
	if action.is_empty() or room_id not in action.get("service_rooms",[action.room_id]) or action.get("section_id","main") != section_id or not holds(action.get("requires",[])):
		error = "action_not_eligible"
		return {}
	var source_hash := MetaSaveService.canonical_json(action).sha256_text()
	if value.receipts.has(id) and not bool(action.get("repeat",false)):
		if value.receipts[id].source_hash != source_hash:
			error = "receipt_source_conflict"
			return {}
		return value.duplicate(true)
	var candidate := candidate()
	for item: String in action.get("consumes",{}):
		var required:=int(action.consumes[item])
		if required<0 or int(candidate.inventory.get(item,0))<required:
			error="missing_inventory";return {}
		candidate.inventory[item]-=required
	for item: String in action.get("inventory_grants",{}):
		candidate.inventory[item]=int(candidate.inventory.get(item,0))+int(action.inventory_grants[item])
	for flag: String in action.get("removes",[]): candidate.flags.erase(flag)
	for flag: String in action.get("grants",[]):
		if flag not in candidate.flags: candidate.flags.append(flag)
	if action.get("type")=="time_gear":
		if not candidate.has("gear_ids"):candidate.gear_ids={"carried":[],"delivered":[]}
		candidate.gear_ids.carried.append(str(action.reward_id))
	var transfer: Dictionary=action.get("inventory_transfer",{})
	if not transfer.is_empty():
		var from_id:=str(transfer.from);var to_id:=str(transfer.to)
		var amount:=int(candidate.inventory.get(from_id,0)) if str(transfer.quantity)=="all" else int(transfer.quantity)
		if amount<=0 or amount>int(candidate.inventory.get(from_id,0)):error="missing_inventory";return {}
		candidate.inventory[from_id]=int(candidate.inventory.get(from_id,0))-amount
		candidate.inventory[to_id]=int(candidate.inventory.get(to_id,0))+amount
		if from_id=="time_gear":
			if not candidate.has("gear_ids") or candidate.gear_ids.carried.size()!=amount:error="gear_identity_mismatch";return {}
			candidate.gear_ids.delivered.append_array(candidate.gear_ids.carried)
			candidate.gear_ids.carried=[]
	var receipt_id:=id+":revision:"+str(revision+1) if bool(action.get("repeat",false)) else id
	candidate.receipts[receipt_id] = {"source":receipt_id,"action":id,"source_hash":source_hash,"revision":revision+1}
	return candidate

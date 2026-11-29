extends RefCounted
## Read an original-profile envelope without writing to its primary or backup.
## A first v34 checkpoint writes only to that release's independent slot.
const BUNDLE := "ad2ba0d8fbf3d6b6f91b011b331cd54047226cb06bedf79673659e11b68ec3fb"
const OLD_ROAD_RECEIVER := "a42956f6a3cfb785d4bc95cc3dd36b8e5c26d5d65dc2c7c208f634e42b2f571b"

static func read_compatible(path: String, web: bool, profile: String) -> Dictionary:
	var legacy := WorldSaveService.new()
	legacy.save_kind = "playable_world"
	legacy.key_prefix = "gunman_rush.rebuild.world.v29."
	legacy.configure(path,web,profile)
	var saved := legacy.load_profile()
	if not saved.accepted or saved.payload.is_empty(): return {}
	var old: Dictionary = saved.payload
	if saved.get("envelope_content","")!=old.get("content_version","") or not FixedWorldState.new().valid(old): return {}
	var catalog := WorldContentCatalog.new()
	if not catalog.load_locked().ok or catalog.content_version!="world-room-model-34": return {}
	if not catalog.load_bindings("res://config/imported_world/bindings.json").ok: return {}
	var binding := catalog.room_document(old.room)
	if not binding.ok: return {}
	var document := WorldRoomDocument.read(binding.path)
	var inherited := old.duplicate(true)
	if old.room=="P04":
		# The old receiver is now a full room. Resume through its real old door;
		# local entity state from that receiver has no current counterpart.
		if old.content_version!=OLD_ROAD_RECEIVER or not document.get("exits",{}).has("d003"): return {}
		inherited.entry = "d003"
		inherited.enemies = {}
		inherited.mechanisms = {}
	elif old.content_version!=WorldRoomDocument.save_identity(document,BUNDLE): return {}
	if inherited.has("visited_states"): inherited.visited_states.erase("P04")
	if inherited.rest.room=="P04":
		var road := catalog.room_document("P04")
		if not road.ok: return {}
		var gate: Dictionary = WorldRoomDocument.read(road.path).get("exits",{}).get("d003",{})
		if not WorldRoomValidation.vector(gate.get("spawn")): return {}
		inherited.rest = {"room":"P04","entry":"d003","point":gate.spawn.duplicate()}
	inherited.content_version = WorldRoomDocument.save_identity(document,catalog.bundle_sha256)
	return {"accepted":true,"payload":inherited,"revision":saved.revision,"envelope_content":inherited.content_version}

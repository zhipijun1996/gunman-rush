extends RefCounted
## Old slots are read in release order. Opening a migrated checkpoint never
## overwrites its original file, backup, or browser key.
const RoomRevisions := preload("world_room_save_revisions.gd")
static func read_compatible(folder: String, web: bool, profile: String, reset_signature: String) -> Dictionary:
	for release: int in RoomRevisions.RELEASES:
		var legacy := WorldSaveService.new()
		legacy.save_kind = "playable_world"
		legacy.payload_validator = func(payload: Dictionary) -> bool: return payload=={"new_game":true} or FixedWorldState.new().valid(payload)
		legacy.key_prefix = "gunman_rush.rebuild.world.v%d." % release
		legacy.configure(folder.path_join("playable_world_v%d.json" % release), web, profile)
		var saved := legacy.load_profile()
		if not saved.accepted: return saved
		if saved.payload.is_empty(): continue
		if saved.payload == {"new_game":true} and saved.get("envelope_content")==reset_signature:
			return {"accepted":true,"payload":{},"revision":0}
		var old: Dictionary = saved.payload
		if saved.get("envelope_content") != old.get("content_version"):
			return {"accepted":false,"reason":"invalid_world_payload"}
		var catalog := WorldContentCatalog.new()
		if not catalog.load_locked().ok or catalog.bundle_sha256!=RoomRevisions.TARGET_BUNDLE or not catalog.load_bindings("res://config/imported_world/bindings.json").ok:
			return {"accepted":false,"reason":"incompatible_world_catalog"}
		return RoomRevisions.migrate(saved,release,catalog)
	return {"accepted":true,"payload":{},"revision":0}

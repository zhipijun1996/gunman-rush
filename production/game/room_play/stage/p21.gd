extends RefCounted
## Only the unsaved direct start uses this visit. Transfers, recovery and
## saves all go through OrdinaryRoomSession with the actual incoming state.
class Trial extends OrdinaryRoomSession:
	func _fresh_state(doc: Dictionary, entry: String) -> Dictionary:
		var fresh := super._fresh_state(doc,entry)
		fresh.flags.append_array(["town_arrival","heart_inspected"])
		return fresh

static func build(doc: Dictionary) -> Dictionary:
	if doc.get("schema") != 3 or not doc.get("sites",{}).has("enc_P21"):
		return {"error":"invalid_yard_source"}
	doc.erase("scenery")
	return doc

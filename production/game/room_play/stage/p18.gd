extends RefCounted
const Yard = preload("p21.gd")

class Trial extends Yard.Trial:
	func _fresh_state(doc: Dictionary, entry: String) -> Dictionary:
		var fresh := super._fresh_state(doc,entry)
		# A direct trial can reach the workbench but has no earned purse.
		fresh.flags.append("encounter_P21_clear")
		return fresh

static func build(doc: Dictionary) -> Dictionary:
	if doc.get("schema") != 3 or not doc.get("sites",{}).has("intro_active_skill"):
		return {"error":"invalid_workshop_source"}
	doc.erase("scenery")
	return doc

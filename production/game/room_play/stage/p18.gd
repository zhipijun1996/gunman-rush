extends RefCounted
const Yard = preload("p21.gd")
const Hopper = preload("p11_hopper.gd")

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

static func attach(session: OrdinaryRoomSession) -> void:
	# Clear the overhanging rail at x499, even during a full-height jump.
	var actor := Hopper.attach(session,"hopper_workshop",Vector2(518,562),138,0,Sparring.new())
	actor.damageable.grants_combat_energy = false

class Sparring extends Hopper.Reaction:
	signal deflected(at: Vector2, side: float)

	func touching(_center: Vector2, _previous: Vector2, _point: Vector2, _half: Vector2) -> bool:
		# This landing is also the way past the workbench after the boss.
		return false

	func receive(context: Dictionary) -> bool:
		if context.get("tide_wave",false) and context.get("source_faction") == &"player":
			return _active() and forward_hit.call(context)
		var count := blocked_hits.size()
		var accepted := super.receive(context)
		if blocked_hits.size() > count:
			deflected.emit(context.get("hit_point",actor.motor.global_position),locked_direction.x)
		return accepted

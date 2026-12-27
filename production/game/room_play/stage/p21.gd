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

const IDS := ["door_receiving_sill","service_balcony","west_inspection","east_inspection"]
const SHORT_WIDTH := 96.0

# Mounted by the stage host for direct visits, transfers and restored saves.
# The campaign keeps the shared resources and its original four fixed decks.
static func attach(session: OrdinaryRoomSession) -> void:
	var rig := YardRig.new()
	rig.name = "YardRig"
	rig.fight = session.encounters[0]
	rig.room = session.room
	for id: String in IDS:
		var index := session.room.platform_index(id)
		var rect := session.room.platforms[index]
		for body in session.room.get_children():
			if body is StaticBody2D and body.get_meta(&"world_ground",Rect2()) == rect:
				rig.decks.append(body)
				rig.open.append(rect)
				if rig.decks.size() > 2:
					var grate := InspectionGrate.new()
					grate.hide()
					body.add_child(grate)
				break
		# The trial draws every deck from its active collision rectangle.
		session.room.platform_appearances[id] = "scenery"
		if index not in session.room.illustrated_platform_indices:
			session.room.illustrated_platform_indices.append(index)
	session.room.queue_redraw()
	if rig.fight.boss:
		var boss := rig.fight.boss.encounter as BellstriderEncounter
		var config := boss.definition.duplicate() as BellstriderDefinition
		config.health_definition = config.health_definition.duplicate()
		config.health_definition.max_health = 200
		config.health_definition.initial_current = 200
		config.observe_seconds = .14
		config.exposed_seconds = .54
		config.camping_seconds = 1.2
		config.lob_flight_seconds = .92
		config.lob_lower_flight_seconds = 1.03
		config.lob_gravity = 1950
		config.lob_impact_radius = 52
		config.lob_followup_seconds = .14
		config.return_roll_chance = .8
		boss.definition = config
		boss.health.configure(config.health_definition)
		boss.pressure_high_ground = true
	rig.process_physics_priority = 10
	session.add_child(rig)

# The ordinary bullet filter excludes the original one-way body for all
# factions. Physical copper bells still sweep the same surface as the player.
class InspectionGrate extends ProjectileGrate:
	func _ready() -> void:
		body = get_parent() as StaticBody2D

class YardRig extends Node:
	var room: FixedWorldRoom
	var fight: WorldRoomEncounter
	var decks: Array[StaticBody2D] = []
	var open: Array[Rect2] = []
	var folded := false

	func _physics_process(_delta: float) -> void:
		var battle := fight.arena.sealed and not fight.arena.cleared
		if battle == folded: return
		folded = battle
		for i in decks.size():
			var body := decks[i]
			if i < 2:
				body.collision_layer = 0 if battle else 1
				continue
			var rect := open[i]
			if battle:
				if i == 2: rect.position.x = rect.end.x - SHORT_WIDTH
				rect.size.x = SHORT_WIDTH
			var slab := body.get_node("CollisionShape2D").shape as RectangleShape2D
			slab.size = rect.size
			body.position = rect.get_center()
			body.set_meta(&"world_ground",rect)
			room.platforms[room.platform_index(IDS[i])] = rect
		get_parent().get_node("PlayGeometry").queue_redraw()

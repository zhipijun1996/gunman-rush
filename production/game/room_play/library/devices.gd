extends RefCounted
## Convert compact placements to the same registered schema-3 rows used by
## ordinary rooms. The standard codec constructs and validates them off-tree.
const Updraft = preload("../views/updraft.gd")
const SUPPORTED := [
	"hazard.periodic_emitter", "zone.environment", "hazard.spikes", "hazard.gear", "hazard.retracting_spikes",
	"traversal.launcher", "traversal.rising_bubble", "platform.windchime_dandelion",
	"platform.shot_rail", "surface.motion", "switch.pressure", "terrain.push_crate",
	"hazard.explosive_container", "zone.projectile_drag", "interaction.sound_lure", "gate.masonry"
]

static func document(source: Dictionary, region: String) -> Dictionary:
	var rows := {}
	for placement: Dictionary in source.get("devices",[]):
		var uid: String = placement.uid
		var definition: String = placement.get("id","")
		var options: Dictionary
		var at := Vector2.ZERO
		if definition == "shot_shutter":
			definition = "terrain.breakable"
			options = {"state_scope":"attempt", "accepted_attacks":["shot"], "bounds":placement.bounds}
		else:
			if definition not in SUPPORTED: return {"error":"unsupported device " + definition}
			for field in placement:
				if field not in ["uid","id","x","y","params"]: return {"error":"unknown device field " + str(field)}
			if not WorldRoomValidation.vector([placement.get("x",0),placement.get("y",0)]) or not placement.get("params",{}) is Dictionary:
				return {"error":"invalid device placement " + uid}
			at = Vector2(placement.get("x",0),placement.get("y",0))
			options = placement.get("params",{})
		var instance := WorldElementCatalog.instantiate_definition(definition, uid, at, region)
		if instance.has("error"): return instance
		var row: Dictionary = instance.entities[uid]
		row.order = rows.size()
		var properties: Dictionary = row.properties
		if definition == "zone.environment": properties.mode = "wind"
		if definition == "gate.masonry": properties.state_scope = "attempt"
		for key in options:
			if key in ["w","h"] and properties.has("bounds") and not options.has("bounds"):
				properties.bounds[2 if key == "w" else 3] = options[key]
			elif key in ["id","element_id"] or not properties.has(key):
				return {"error":uid + " unknown property " + str(key)}
			else:
				properties[key] = options[key]
		if properties.get("state_scope","attempt") != "attempt": return {"error":"unsupported permanent device"}
		rows[uid] = row
	if rows.is_empty(): return {}
	var root := {"definition_id":"room.standard","definition_version":1,
		"properties":{"region_id":region,"terrain_material":region}}
	var doc := {"room_id":source.id,"schema":WorldRoomDocument.SCHEMA,"root":root,"entities":rows}
	var error := WorldRoomDocument.value_error(doc)
	if not error: error = WorldElementCatalog.document_error(doc)
	return {"error":error} if error else doc

static func install(session: OrdinaryRoomSession, doc: Dictionary, nodes: Dictionary) -> String:
	if doc.is_empty(): return ""
	var built := WorldRoomDocument.instantiate(doc)
	if built.has("error"): return built.error
	# The live host already has terrain, camera and actors. Only move the
	# resolved components, before any of their _ready callbacks can run.
	var staging: FixedWorldRoom = built.room
	var room := session.room
	for key in ["mechanism_control_order","editor_element_rows"]:
		room.set_meta(key, staging.get_meta(key))
	room.terrain_material = staging.terrain_material
	room.spike_strips = staging.spike_strips
	room.environment_zones = staging.environment_zones
	if not room.spike_strips.is_empty()\
		or staging.get_children().any(func(node): return node is WorldRetractingSpikes):
		if not room.has_node("TerrainComposer"):
			var composer := TerrainComposer.new()
			composer.name = "TerrainComposer"
			room.add_child(composer)
	for node in staging.get_children():
		var uid: String = node.get_meta("editor_entity_id")
		node.owner = null
		staging.remove_child(node)
		room.add_child(node)
		nodes[uid] = node
	staging.free()
	for strip: Dictionary in room.spike_strips:
		var id := StringName(room.room_id + ":spikes:" + strip.id)
		var emitter := DemoContactEmitter.environment_rect(FixedWorldProvider.rect(strip.bounds),session.policy,session.controller,id,true)
		room.add_child(emitter)
		nodes[strip.id] = emitter
	if not room.spike_strips.is_empty():
		var art := WorldSpikeArt.new()
		art.setup(room)
		room.add_child(art)
	var paint_wind: bool = room.room_id == "P05" and room.get_meta("capture",false)
	for zone: Dictionary in room.environment_zones:
		var fixture: WorldEnvironmentZone = Updraft.Field.new() if paint_wind else WorldEnvironmentZone.new()
		fixture.services = session.services
		fixture.controller = session.controller
		fixture.policy = session.policy
		fixture.lifetime = session.lifetime
		fixture.z_index = -1
		for key in zone:
			if key != "id": fixture.set(key,WorldRoomDocument.decode(fixture.get(key),zone[key]))
		room.add_child(fixture)
		if room.get_meta("capture",false) and fixture.mode == "wind" and fixture.wind_pattern == "directional" and fixture.wind_direction == Vector2.UP:
			fixture.add_child(Updraft.new())
		nodes[zone.id] = fixture
	return ""

static func observe(room: FixedWorldRoom, nodes: Dictionary) -> Dictionary:
	var out := {}
	for uid in nodes:
		var node: Node = nodes[uid]
		if node is BreakableTerrain: continue # The opening reports this in screen.
		var info: Dictionary = node.element_state() if node.has_method("element_state") else {}
		if node is WorldCarrierSurface:
			info.merge({"x":node.position.x, "y":node.position.y, "loaded":node.carries_player()})
			if node is WorldShotRail:
				info.merge({"hits":node.hit_packets.size(), "flash":node.flash_left})
		elif node is WorldPushCrate:
			info.merge({"x":node.body.global_position.x, "y":node.body.global_position.y, "grounded":node.grounded, "fall_speed":node.fall_speed})
		elif node is WorldRetractingSpikes:
			info.extension = node.extension()
		elif node is WorldSoundLure:
			info.hits = node.packets.size()
			info.investigating = {}
			for key in room.enemies:
				var actor: EnemyActor = room.enemies[key]
				if actor.investigation_owner == node:
					info.investigating[key] = {"goal_x":actor.investigation_goal.x,"left":actor.investigation_left}
		elif node is ProjectileDrag:
			info.rounds = []
			for faction in ["player","enemy"]:
				for shot in room.get_tree().get_nodes_in_group("ordinary_flight_" + faction):
					if room.is_ancestor_of(shot) and not shot.is_queued_for_deletion():
						info.rounds.append({"faction":faction,"x":shot.global_position.x,"y":shot.global_position.y})
		if not info.is_empty(): out[uid] = info.duplicate(true)
	return out

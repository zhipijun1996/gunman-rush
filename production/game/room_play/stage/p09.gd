extends RefCounted
## Room-play variant only. The imported three openings and latch stay in place.

static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P09" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_approach_source"}
	if not base.get("sites",{}).has("d008") or not base.get("exits",{}).has("d011"):
		return {"error":"missing_approach_connection"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.erase("content_bindings")
	# The seam hop checks the actual grounded centre to within four pixels.
	doc.exits.d011.spawn = [412,1444]
	# Align both sill centres with the paired rooms to avoid mapping feet into rock.
	doc.exits.d008.point = [0,354]
	doc.exits.d008.spawn = [84,354]
	doc.sites.d008.at = [92,354]
	doc.exits.d220.point = [1900,756]
	doc.exits.d220.spawn = [1816,756]
	doc.camera = {"zoom":1.6,"zones":[{"id":"approach","trigger":doc.bounds,"display":doc.bounds}]}
	var rows := {}
	# Surveyed exterior, excluding the three channels and the native d008 lintel.
	_rock(rows,"roof",[[1250,0],[1900,0],[1900,575],[1725,575],[1725,350],
		[1711.426,307.617],[1695.703,267.9685],[1677.832,231.0545],[1657.8125,196.875],
		[1635.6445,165.4295],[1611.328,136.719],[1584.8635,110.742],[1556.25,87.5],
		[1525.4885,66.992],[1492.578,49.2185],[1457.5195,34.1795],[1420.3125,21.875],
		[1380.957,12.3045],[1339.453,5.469],[1295.801,1.367]])
	_rock(rows,"west_wall",[[0,550],[150,550],[150,1500],[0,1500]])
	_rock(rows,"bank",[[550,1200],[1550,1200],[1550,925],[1900,925],[1900,1500],[550,1500]])
	_rock(rows,"threshold",[[0,372],[150,372],[150,550],[0,550]])
	_rock(rows,"step",[[1340,1144],[1550,1144],[1550,1200],[1340,1200]])
	_rock(rows,"east_bank",[[1550,774],[1900,774],[1900,925],[1550,925]])
	_deck(rows,"south_sill",[344,1462,206,12])
	_deck(rows,"low_lip",[150,1328,146,14])
	_deck(rows,"high_lip",[400,1200,150,14])
	_deck(rows,"tea",[150,566,134,12])
	_deck(rows,"eave",[150,372,150,14])
	_deck(rows,"quay",[1450,774,100,16])
	_deck(rows,"west_bridge",[620,584,180,18])
	_deck(rows,"east_bridge",[1000,584,190,18])
	rows.plate = {"id":"plate","definition_id":"switch.pressure","definition_version":1,
		"properties":{"position":[900,593],"plate_size":[200,18],"accepted_load":"player"}}
	# Driver targets are board centres, six pixels below the tread.
	var wheel := WorldElementCatalog.instantiate_definition("assembly.windchime_windmill","wheel",
		Vector2(892,606),doc.root.properties.region_id,{"radius":480,"period":16,
		"angle_offsets_deg":[0,45,90,135,180,225,270,315],"initial_angle_deg":0,
		"direction":"clockwise","initial_running":true,"platform_size":[168,12]})
	if wheel.has("error"): return wheel
	wheel.entities.erase("wheel/bell")
	for part: Dictionary in wheel.entities.values():
		if part.definition_id == "platform.moving": part.properties.one_way = true
	rows.merge(wheel.entities)
	doc.entities = rows
	return doc

static func _rock(rows: Dictionary, id: String, points: Array) -> void:
	rows[id] = {"id":id,"definition_id":"terrain.polygon","definition_version":1,
		"properties":{"points":points,"material":"ground"}}

static func _deck(rows: Dictionary, id: String, rect: Array) -> void:
	rows[id] = {"id":id,"definition_id":"platform.timber","definition_version":1,
		"properties":{"rect":rect,"one_way":true,"illustrated":true,"appearance":"scenery"}}

static func attach(s: OrdinaryRoomSession) -> void:
	var feed := Feed.new()
	feed.name = "Feed"
	feed.plate = s.room.element_runtime.nodes["plate"]
	feed.bale.name = "Bale"
	feed.bale.position = feed.STOPS.back() + Vector2.UP*17
	feed.bale.collision_layer = 0
	feed.bale.collision_mask = 0
	feed.bale.add_child(WorldHazardGeometry.rectangle_shape(Vector2(150,14),true))
	feed.bale.add_to_group("one_way_platform")
	s.room.add_child(feed.bale)
	# Read the accepted signal after the plate's load check in this same step.
	feed.process_physics_priority = feed.plate.process_physics_priority + 1
	s.add_child(feed)

class Feed extends Node:
	signal sent
	signal landed
	signal delivered

	const STOPS := [Vector2(892,482),Vector2(1210,611),Vector2(1506,737),Vector2(1506,986),Vector2(1447,986)]
	const TIMES := [0.0,.38,.74,.98,1.14]
	var elapsed := -1.0
	var center: Vector2 = STOPS[0]
	var arrived := false
	var plate: WorldPressurePlate
	var bale := StaticBody2D.new()

	func _physics_process(delta: float) -> void:
		if elapsed < 0:
			if plate.committed_outputs().occupied:
				elapsed = 0.0
				sent.emit()
			return
		var previous := elapsed
		elapsed = minf(elapsed+delta,TIMES.back())
		for i in range(1,TIMES.size()):
			if elapsed <= TIMES[i]:
				center = STOPS[i-1].lerp(STOPS[i],inverse_lerp(TIMES[i-1],TIMES[i],elapsed))
				break
		if previous < TIMES[2] and elapsed >= TIMES[2]: landed.emit()
		if elapsed >= TIMES.back():
			arrived = true
			bale.collision_layer = 1
			set_physics_process(false)
			delivered.emit()

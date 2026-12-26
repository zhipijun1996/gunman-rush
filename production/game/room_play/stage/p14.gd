extends RefCounted
## The two ends retain the imported door spans, sills and spawn centres.
## The flat patrols start off-centre, so their homes differ from their spawns.
const GRUBS := {
	"grass_grub":{"point":[702,546],"left":631,"right":752},
	"bank_grub":{"point":[283,527],"left":244,"right":314},
}

static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P14" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_freight_source"}
	for exit_id in ["d018","d221"]:
		if not base.get("exits",{}).has(exit_id): return {"error":"missing_freight_exit"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.camera = {"zoom":1.6,"zones":[{"id":"freight","trigger":doc.bounds,"display":doc.bounds}]}
	var rows := {}
	_rock(rows,"quay",[[-40,543],[424,543],[424,614],[520,614],[520,562],
		[870,562],[870,626],[970,626],[970,518],[1540,518],[1540,990],[-40,990]])
	_rock(rows,"west_post",[[-40,0],[0,0],[0,325],[-40,325]])
	_rock(rows,"east_post",[[1500,0],[1540,0],[1540,325],[1500,325]])
	var bindings := {}
	for id: String in GRUBS:
		rows[id] = {"id":id,"definition_id":"enemy.patrol","definition_version":1,
			"properties":{"point":GRUBS[id].point.duplicate()}}
		bindings[id] = {"species_id":"species.2411e8295a35","drop_profile_id":"drop.2411e8295a35.t0"}
	doc.entities = rows
	doc.content_bindings = {"enemy_instances":bindings}
	return doc

static func _rock(rows: Dictionary, id: String, points: Array) -> void:
	rows[id] = {"id":id,"definition_id":"terrain.polygon","definition_version":1,
		"properties":{"points":points,"material":"ground"}}

static func attach(session: OrdinaryRoomSession) -> void:
	for id: String in GRUBS:
		var actor: EnemyActor = session.room.enemies[id]
		var route: Dictionary = GRUBS[id]
		var facing := actor.brain.direction
		actor.definition.patrol_half_width = (route.right-route.left)*0.5
		actor.brain.configure(actor.definition,(route.right+route.left)*0.5)
		actor.brain.direction = facing

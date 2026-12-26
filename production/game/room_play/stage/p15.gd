extends RefCounted
## The return route keeps both native spawns. Living patrols are the only
## coin sources in this stage variant.
const GRUBS := {
	"turf_grub":{"point":[985,254],"left":950,"right":1020},
	"cap_grub":{"point":[1850,428],"left":1815,"right":1880},
	"hollow_grub":{"point":[240,570],"left":195,"right":289},
}

static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P15" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_canopy_source"}
	for exit_id in ["d019","d225"]:
		if not base.get("exits",{}).has(exit_id): return {"error":"missing_canopy_exit"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.camera = {"zoom":1.6,"zones":[{"id":"canopy","trigger":doc.bounds,"display":doc.bounds}]}
	var rows := {}
	# Fill only beyond the surveyed ceiling, leaving both vertical slots open.
	_rock(rows,"roof",[[900,-35],[1990,-35],[1990,550],[1950,550],[1947.949,501.5625],
		[1941.797,456.25],[1931.543,414.0625],[1917.1875,375],[1898.7305,339.0625],
		[1876.172,306.25],[1849.5115,276.5625],[1818.75,250],[1783.8865,226.5625],
		[1744.922,206.25],[1701.8555,189.0625],[1654.6875,175],[1603.418,164.0625],
		[1548.047,156.25],[1488.574,151.5625],[1425,150],[900,150]])
	_rock(rows,"west_wall",[[-40,-35],[500,-35],[500,200],[439.453,200.9765],
		[382.8125,203.906],[330.078,208.789],[281.25,215.625],[236.328,224.414],
		[195.3125,235.156],[158.203,247.8515],[125,262.5],[95.703,279.1015],
		[70.3125,297.656],[48.828,318.164],[31.25,340.625],[17.578,365.039],
		[7.8125,391.406],[1.953,419.7265],[0,450],[-40,450]])
	_rock(rows,"west_base",[[-40,825],[675,825],[675,1030],[-40,1030]])
	_rock(rows,"east_wall",[[1025,825],[1990,825],[1990,1030],[1025,1030]])
	_rock(rows,"west_shoulder",[[500,-35],[640,-35],[640,20],[500,20]])
	_rock(rows,"east_shoulder",[[750,-35],[900,-35],[900,18],[750,18]])
	_rock(rows,"upper_lip",[[500,78],[730,78],[730,123],[661,146],[500,146]])
	_rock(rows,"turf",[[0,450],[110,300],[276,221],[500,200],[500,270],[1190,270],[1190,330],
		[1120,352],[1024,365],[938,413],[767,450],[504,444],[378,430],[244,445],
		[138,481],[82,563],[82,708],[0,708]])
	_rock(rows,"wide_cap",[[1340,345],[1600,345],[1626,381],[1548,405],[1466,412],[1384,399],[1315,377]])
	_rock(rows,"east_cap",[[1715,444],[1925,444],[1925,490],[1814,504],[1692,473]])
	_rock(rows,"east_edge",[[1925,440],[1990,440],[1990,825],[1925,825]])
	_rock(rows,"rock",[[1025,668],[1176,668],[1176,577],[1250,577],[1250,458],[1310,458],[1310,546],
		[1950,546],[1950,825],[1025,825]])
	_rock(rows,"west_cap",[[154,586],[350,586],[372,617],[263,642],[131,612]])
	_rock(rows,"small_cap",[[519,644],[634,644],[652,673],[589,691],[498,670]])
	_rock(rows,"west_bank",[[0,706],[497,706],[497,738],[675,738],[675,825],[0,825]])
	_rock(rows,"west_lip",[[675,786],[877,786],[877,827],[756,849],[675,849]])
	_rock(rows,"east_lip",[[880,928],[1025,928],[1025,1030],[880,1030]])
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
	var framing := CanopyFraming.new()
	framing.session = session
	framing.process_physics_priority = 1200
	session.add_child(framing)

class CanopyFraming extends Node:
	## Let the player see the first wet step before leaving the turf.
	## Keep the native dead zone, easing, head clearance and door limits.
	var session: OrdinaryRoomSession

	func _physics_process(_delta: float) -> void:
		if not session.camera.is_current(): return
		var p := session.player.position
		var approach := smoothstep(870,1100,p.x)*(1.0-smoothstep(1340,1540,p.x))
		var zone := session.camera.zones.zone("canopy")
		zone.anchor = [0,725+42*approach]
		zone.follow_range = [-1,500]

extends RefCounted
## Stage-only fork. The session retains the three original enemy identities
## and drop profiles. The horizontal ranges govern patrol, not a charge.
const ROUTES := {
	"turning_scout":{"point":[1290,429],"left":1250,"right":1340},
	"deep_grub":{"point":[942,1272],"left":903,"right":971},
	"grass_grub":{"point":[475,1466],"left":402,"right":534},
}

static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P13" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_basket_source"}
	for edge: String in ["d017","d018","d019"]:
		if not base.get("exits",{}).has(edge): return {"error":"missing_basket_exit"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.camera = {"zoom":1.6,"zones":[{"id":"basket","trigger":doc.bounds,"display":doc.bounds}]}
	var rows := {}
	# Follow the locked P13 outline above both openings and behind the shaft.
	_rock(rows,"roof",[[-40,-40],[1790,-40],[1790,225],[1400,225],[1400,0],[750,0],
		[689.16,2.1485],[631.6405,8.594],[577.4415,19.336],[526.5625,34.375],
		[479.004,53.711],[434.7655,77.344],[393.8475,105.2735],[356.25,137.5],
		[321.9725,174.0235],[291.0155,214.844],[263.379,259.961],[239.0625,309.375],
		[218.0665,363.086],[200.3905,421.0935],[186.035,483.3985],[175,550],[-40,550]])
	_rock(rows,"west_wall",[[-40,950],[275,950],[275,1700],[650,1700],[650,2190],[-40,2190]])
	_rock(rows,"east_wall",[[1150,625],[1790,625],[1790,2190],[1150,2190]])
	_rock(rows,"west_bank",[[-40,768],[430,768],[430,750],[648,750],[648,811],[574,811],[491,805],
		[388,823],[275,903],[275,950],[-40,950]])
	_rock(rows,"east_bank",[[768,744],[982,744],[982,633],[1090,633],[1090,536],[1200,536],[1200,443],
		[1790,443],[1790,625],[1150,625],[1150,928],[1080,854],[960,811],[768,803]])
	_rock(rows,"basket",[[485,893],[927,893],[927,1104],[882,1140],[532,1140],[485,1104]])
	_rock(rows,"west_step",[[275,1090],[400,1090],[400,1136],[275,1190]])
	_rock(rows,"east_step",[[1010,1090],[1150,1090],[1150,1180],[1010,1136]])
	_rock(rows,"west_lip",[[275,1288],[655,1288],[655,1339],[425,1370],[275,1422]])
	_rock(rows,"east_lip",[[835,1288],[1150,1288],[1150,1396],[835,1342]])
	_rock(rows,"lawn",[[275,1482],[929,1482],[929,1530],[754,1570],[650,1700],[275,1700]])
	_rock(rows,"shaft_east",[[890,1674],[1150,1674],[1150,1780],[890,1732]])
	_rock(rows,"shaft_west",[[650,1868],[838,1868],[838,1920],[650,1980]])
	_rock(rows,"east_sill",[[900,2060],[1150,2060],[1150,2190],[900,2190]])
	_rock(rows,"west_sill",[[650,2090],[790,2090],[790,2190],[650,2190]])
	for id: String in ROUTES:
		if not doc.entities.has(id): return {"error":"missing_basket_enemy:"+id}
		rows[id] = doc.entities[id]
		rows[id].properties.point = ROUTES[id].point.duplicate()
	doc.entities = rows
	return doc

static func _rock(rows: Dictionary, id: String, points: Array) -> void:
	rows[id] = {"id":id,"definition_id":"terrain.polygon","definition_version":1,
		"properties":{"points":points,"material":"ground"}}

static func attach(session: OrdinaryRoomSession) -> void:
	for id: String in ROUTES:
		var actor: EnemyActor = session.room.enemies[id]
		var route: Dictionary = ROUTES[id]
		var facing := actor.brain.direction
		actor.definition.patrol_half_width = (route.right-route.left)*0.5
		actor.brain.configure(actor.definition,(route.right+route.left)*0.5)
		actor.brain.direction = facing
	var framing := BasketFraming.new()
	framing.session = session
	framing.process_physics_priority = 1200
	session.add_child(framing)

class BasketFraming extends Node:
	## Ease the upper limit of vertical follow down as the fork comes into
	## reach. The ordinary camera still owns damping, look and body margins.
	var session: OrdinaryRoomSession

	func _physics_process(_delta: float) -> void:
		if not session.camera.is_current(): return
		var p := session.player.position
		var approach := smoothstep(300,580,p.x)*(1.0-smoothstep(920,1260,p.x))
		var top := lerpf(225,730,approach)
		top = minf(top,p.y+124)
		var zone := session.camera.zones.zone("basket")
		zone.anchor = [0,top+1000]
		zone.follow_range = [-1,1000]

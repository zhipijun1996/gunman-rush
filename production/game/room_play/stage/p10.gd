extends Node
## Stage-only placement. The ordinary room owns collision, traversal, damage,
## receipts and the single counterweight drive. This visit adds its brake.
const REWARD := "wr_P12_primary"
const PRIZE := Vector2(69,1936)
const UPPER := Vector2(581,826)
const LOWER := Vector2(897,2190)
const HEAD := WorldGearObstacle.RADIUS
const STROKE := 190.0
const LOAD_DELAY := .18
const OUTLINE := [
	[0,2775],[0,700],[2.604,608.1595],[10.4165,524.3055],[23.4375,448.4375],[41.6665,380.5555],
	[65.104,320.6595],[93.75,268.75],[127.604,224.8265],[166.6665,188.889],[210.9375,160.9375],
	[260.4165,140.972],[315.104,128.993],[375,125],[375,0],[725,0],[725,125],[796.875,128.993],
	[862.5,140.972],[921.875,160.9375],[975,188.889],[1021.875,224.8265],[1062.5,268.75],
	[1096.875,320.6595],[1125,380.5555],[1146.875,448.4375],[1162.5,524.3055],[1171.875,608.1595],
	[1175,700],[1175,1800],[1400,1800],[1400,2200],[1175,2200],[1175,3000],[450,3000],[450,2775]]
const LAND := {
	"prize_bank":[[0,1980],[130,1980],[130,2013],[35,2100],[0,2100]],
	"east_bank":[[770,2018],[1400,2018],[1400,2200],[1175,2200],[1175,2345],[1070,2345],[1070,2190],[830,2190],[770,2145]],
	"pier":[[385,2200],[505,2200],[505,2318],[575,2345],[725,2345],[725,2430],[684,2510],[441,2510],[305,2460],[305,2340],[385,2320]],
	"west_step":[[0,2400],[173,2400],[173,2430],[65,2500],[0,2500]],
	"low_step":[[173,2530],[288,2530],[288,2560],[246,2582],[173,2582]],
	"tunnel":[[0,2660],[787,2660],[787,2748],[675,2815],[675,3000],[450,3000],[450,2775],[0,2775]],
	"sill":[[1025,2945],[1175,2945],[1175,3000],[1025,3000]],
	"west_shoulder":[[0,1320],[310,1320],[310,1440],[558,1440],[558,1485],[403,1500],[0,1500]],
	"west_eave":[[0,1500],[66,1500],[66,1670],[153,1670],[153,1780],[0,1780]],
	"east_eave":[[1175,1163],[1025,1163],[1025,1620],[954,1620],[954,1800],[1175,1800]],
	"east_shoulder":[[620,1110],[852,1110],[852,990],[1175,990],[1175,1163],[1017,1163],[944,1250],[790,1250],[750,1188],[684,1188],[620,1150]],
	"island":[[645,675],[848,675],[848,719],[744,769],[664,769],[645,748]],
	"ledge":[[411,553],[540,553],[540,583],[472,612],[411,612]],
	"arch":[[153,317],[306,317],[306,362],[214,406],[119,406],[81,372]],
	"neck":[[361,188],[545,188],[545,226],[503,250],[396,250],[361,219]],
	"spur":[[278,2330],[385,2330],[385,2395],[278,2358]]
}
const SHELVES := [[885,2800,290,12],[803,2945,222,12]]
const HOOKS := [[745,1814],[628,1595],[388,1130],[946,790],[355,357]]
const THORNS := [
	[[0,1780,153,36],"down"],[[153,1670,36,110],"right"],
	[[66,1632,87,38],"up"],[[66,1500,33,170],"right"],
	[[954,1800,221,35],"down"],[[917,1620,37,180],"left"],
	[[954,1585,71,35],"up"],[[986,1260,39,360],"left"]]

class Visit extends OrdinaryRoomSession:
	var trial := {}
	func _fresh_state(doc: Dictionary, entry: String) -> Dictionary:
		var fresh := super._fresh_state(doc,entry)
		if doc.exits.has(entry): fresh.rest.point = doc.exits[entry].spawn.duplicate()
		for flag: String in trial:
			if trial[flag]: fresh.flags.append(flag)
		return fresh

static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P10" or base.get("schema") != 3 or not base.get("sites",{}).has(REWARD):
		return {"error":"invalid_mill_source"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.camera = {"zoom":1.6}
	doc.exits.d014.spawn = [850,2927]
	doc.exits.d595.spawn = [490,170]
	doc.sites[REWARD] = {"at":[PRIZE.x,PRIZE.y],"illustrated":true}
	var rows := {}
	for id: String in LAND: _rock(rows,id,LAND[id])
	_rock(rows,"west_vault",OUTLINE.slice(1,15)+[[0,0]])
	_rock(rows,"east_vault",OUTLINE.slice(15,30)+[[1400,1800],[1400,0]])
	_rock(rows,"east_wall",OUTLINE.slice(31,34)+[[1400,3000]])
	_rock(rows,"west_wall",OUTLINE.slice(34)+[[0,2775],[0,3000]])
	for i: int in SHELVES.size():
		_add(rows,"shelf_"+str(i),"platform.timber",{"rect":SHELVES[i],"one_way":true,"illustrated":true,"appearance":"scenery"})
	for i: int in HOOKS.size():
		_add(rows,"ring_"+str(i+1),"traversal.hook",{"position":HOOKS[i],"hang_enabled":true,"material_family":"clockwork"})
	for i: int in THORNS.size():
		_add(rows,"briar_"+str(i),"hazard.spikes",{"bounds":THORNS[i][0],"facing":THORNS[i][1]})
	_hammer(rows,"upper_hammer",UPPER,250,45,.5,"P10_crown",12)
	_hammer(rows,"lower_hammer",LOWER,253,29,0,"P10_main",-14)
	# At full stroke 40 units separate the west top and the fixed spur.
	# The drop exception clears once the actor's head passes the thin deck.
	var pair := WorldElementCatalog.instantiate_definition("assembly.counterweight_pair","balance",
		Vector2(0,0),doc.root.properties.region_id,{"section_id":"P10_main","rest_progress":0,
		"driver_offset":[445,1980],"upper_offsets":{"A":[640,2101],"B":[251,2101]},
		"stroke":{"A":STROKE,"B":STROKE},"loaded_rate":1.0/1.4,
		"platform_sizes":{"A":[200,2],"B":[200,2]}})
	if pair.has("error"): return pair
	for item: Dictionary in pair.entities.values():
		if item.definition_id == "platform.moving": item.properties.one_way = true
	rows.merge(pair.entities)
	doc.entities = rows
	return doc

static func _add(rows: Dictionary,id: String,kind: String,props: Dictionary) -> void:
	rows[id] = {"id":id,"definition_id":kind,"definition_version":1,"properties":props}

static func _rock(rows: Dictionary,id: String,points: Array) -> void:
	_add(rows,id,"terrain.polygon",{"points":points,"material":"ground"})

static func _hammer(rows: Dictionary,id: String,pivot: Vector2,length: float,angle: float,dwell: float,section: String,start: float) -> void:
	var period := 3.0
	var phase := asin(start/angle)/TAU*period/(period+2*dwell)
	_add(rows,id,"hazard.gear",{"position":[pivot.x,pivot.y],"path_mode":"arc","arc_radius":length,
		"arc_angles_deg":[90-angle,90+angle],"period":period,"phase":fposmod(phase,1),
		"endpoint_dwell":dwell,"section_id":section})

var session: OrdinaryRoomSession
var drive: WorldCounterweight
var rider := 0
var pressed := 0.0
var d: float:
	get: return drive.carriers[0].position.y - drive.upper[0].y
var upper: Vector2:
	get: return session.room.element_runtime.nodes.upper_hammer.hazard.wheel.global_position
var lower: Vector2:
	get: return session.room.element_runtime.nodes.lower_hammer.hazard.wheel.global_position
var claimed: bool:
	get: return session.state.value.receipts.has(REWARD)

static func attach(visit: OrdinaryRoomSession) -> void:
	var rig := new()
	rig.name = "P10Rig"
	rig.session = visit
	rig.drive = visit.room.element_runtime.nodes["balance/drive"]
	rig.drive.set_physics_process(false)
	rig.process_physics_priority = 150
	visit.add_child(rig)

func _physics_process(delta: float) -> void:
	# Sample after movement so a jump or intentional drop already released it.
	var load := 1 if drive.carriers[0].carries_player() else (-1 if drive.carriers[1].carries_player() else 0)
	if load != rider:
		pressed = 0
		rider = load
	if rider == 0: return
	var step := delta*drive.equipment_time_scale
	pressed += step
	if pressed <= LOAD_DELAY: return
	var next := clampf(drive.progress+rider*drive.loaded_rate*minf(step,pressed-LOAD_DELAY),0,1)
	if next == drive.progress: return
	drive.blocked = not drive.apply_targets(drive.targets_at(next))
	if not drive.blocked:
		drive.progress = next
		drive.motion_clock += step

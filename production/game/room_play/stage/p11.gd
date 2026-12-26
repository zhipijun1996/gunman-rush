extends RefCounted
## Stage-only ordinary document. The landing probe and the visit share these
## fixed surfaces. The hoppers live for exactly one visit.
const Hopper = preload("p11_hopper.gd")
const Coin = preload("p11_coin.gd")
const Land = preload("p11_land.gd")
const LAWN := [[16,518],[395,582],[500,529],[624,424],[886,538],[944,486],
	[1092,549],[1200,610],[1280,830],[1456,900],[1536,782],[1720,974],
	[1926,744],[2056,610],[2145,720],[2210,660],[2610,775],[2670,716],
	[2985,824],[3050,768]]
const LEAVES := {
	"gate_leaf":[444,469,124,8],"west_frond":[1001,363,165,8],
	"west_leaf":[1280,718,88,8],"east_leaf":[1832,862,94,8],"east_frond":[2220,491,165,8]
}
# Locked local outline, including both quarter sweeps above the grass.
const ROOF := [[0,300],[375,300],[416.3085,263.672],[458.9845,229.6875],
	[503.0275,198.047],[548.4375,168.75],[595.215,141.797],[643.3595,117.1875],
	[692.871,94.922],[743.75,75],[795.996,57.422],[849.6095,42.1875],
	[904.59,29.297],[960.9375,18.75],[1018.6525,10.547],[1077.7345,4.6875],
	[1138.1835,1.172],[1200,0],[1800,0],[1800,200],[2600,200],
	[2645.996,201.367],[2690.2345,205.4685],[2732.715,212.3045],[2773.4375,221.875],
	[2812.4025,234.1795],[2849.6095,249.219],[2885.0585,266.992],[2918.75,287.5],
	[2950.6835,310.742],[2980.8595,336.7185],[3009.2775,365.4295],[3035.9375,396.875],
	[3060.84,431.0545],[3083.9845,467.969],[3105.371,507.617],[3125,550],[3400,550]]

static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P11" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_meadow_source"}
	var chest: Dictionary = base.get("entities",{}).get("lee_coins",{})
	if chest.get("definition_id") != "interaction.coin_chest" or chest.get("properties",{}).get("cache_id") != "scatter22_P11" or chest.properties.get("amount") != 0:
		return {"error":"invalid_meadow_cache"}
	var gates: Dictionary = base.get("exits",{})
	if not _gate(gates,"d012",Vector2(48,500)) or not _gate(gates,"d013",Vector2(3352,750)):
		return {"error":"invalid_meadow_gates"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.camera = {"zoom":1.4,"offset":[0,-34]}
	var rows := {"lee_coins":doc.entities.lee_coins}
	rows.lee_coins.properties.position = [1896,946]
	var bank := []
	for step: Array in LAWN:
		if bank: bank.append([step[0],bank.back()[1]])
		bank.append(step)
	bank.append_array([[3384,768],[3384,950],[2400,950],[2400,1175],[750,1175],[750,900],[16,900]])
	_ground(rows,"meadow",bank)
	_ground(rows,"west_sky",ROOF.slice(0,18)+[[0,0]])
	_ground(rows,"east_sky",ROOF.slice(18)+[[3400,0]])
	_shelf(rows,"west_seam",[-16,518,32,8])
	_shelf(rows,"east_seam",[3384,768,32,8])
	for id: String in LEAVES: _shelf(rows,id,LEAVES[id])
	_spikes(rows,"west_thorns",[1456,876,80,24])
	_spikes(rows,"east_thorns",[1720,950,64,24])
	# Approach from either bank, including a running jump across the lip.
	_anchor(rows,"west_rim",[1216,0,60,610],[1240,592])
	_anchor(rows,"east_rim",[2060,200,69,410],[2100,592])
	doc.entities = rows
	return doc

static func _spikes(rows: Dictionary, id: String, bounds: Array) -> void:
	rows[id] = {"id":id,"definition_id":"hazard.spikes","definition_version":1,
		"properties":{"bounds":bounds,"facing":"up"}}

static func _anchor(rows: Dictionary, id: String, bounds: Array, point: Array) -> void:
	rows[id] = {"id":id,"definition_id":"recovery.anchor","definition_version":1,
		"properties":{"bounds":bounds,"point":point,"section":"main"}}

static func _ground(rows: Dictionary, id: String, points: Array) -> void:
	rows[id] = {"id":id,"definition_id":"terrain.polygon","definition_version":1,
		"properties":{"points":points,"material":"ground"}}

static func _shelf(rows: Dictionary, id: String, rect: Array) -> void:
	rows[id] = {"id":id,"definition_id":"platform.timber","definition_version":1,
		"properties":{"rect":rect,"one_way":true,"illustrated":true,"appearance":"scenery"}}

static func attach(session: OrdinaryRoomSession, art_selected: Signal) -> Node2D:
	var shelf_rects := []
	for box: Array in LEAVES.values(): shelf_rects.append(FixedWorldProvider.rect(box))
	for node in session.room.get_children():
		if not node is StaticBody2D or not node.is_in_group(&"one_way_platform"): continue
		if node.get_meta(&"world_ground",Rect2()) in shelf_rects:
			var leaf := LeafGrate.new()
			leaf.hide()
			node.add_child(leaf)
		else:
			# The last 16 px of each door sill allow arrival from below.
			# They are not a drop target over the room boundary.
			node.remove_from_group(&"one_way_platform")
	var study := Land.install(session,LEAVES)
	Hopper.attach(session,"hopper_east",Vector2(2959,716),224)
	Hopper.attach(session,"hopper_field",Vector2(2418,660),224)
	Hopper.attach(session,"hopper_crown",Vector2(646,424),224,150)
	Hopper.attach(session,"hopper_west_leaf",Vector2(1320,830),178,24)
	Hopper.attach(session,"hopper_west_pit",Vector2(1416,830),206,24)
	Hopper.attach(session,"hopper_west_core",Vector2(1580,782),202,28)
	Hopper.attach(session,"hopper_east_core",Vector2(1674,782),264,28)
	Hopper.attach(session,"hopper_east_leaf",Vector2(1868,974),186,48)
	Hopper.attach(session,"hopper_east_step",Vector2(1986,744),206,42)
	for actor: EnemyActor in session.room.enemies.values():
		var reaction := actor.attack_behavior as Hopper.Reaction
		art_selected.connect(reaction.pose.use_dawn)
	# The finished stones read the live marker positions and selected lights.
	# Suppress only the native stamps, and restore their exact tint on F6.
	for marker: RoomWaymarker in session.room.recovery_markers.values():
		var tint := marker.self_modulate
		art_selected.connect(func(enabled: bool):
			marker.self_modulate = Color(tint,0.0) if enabled else tint)
	Coin.install(session)
	return study

static func _gate(gates: Dictionary, id: String, at: Vector2) -> bool:
	var spawn: Variant = gates.get(id,{}).get("spawn")
	return WorldRoomValidation.vector(spawn) and FixedWorldProvider.point(spawn) == at

# Reuse the ordinary projectile filter on the very same one-way bodies.
class LeafGrate extends ProjectileGrate:
	func _ready() -> void:
		body = get_parent() as StaticBody2D

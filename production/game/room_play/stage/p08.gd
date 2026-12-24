extends RefCounted
## Ordinary P08 street variant. Keep the campaign's doors, interiors and ledger.
const SITES := {
	"read_sign_p08":[125,850], "tp_P08":[230,850],
	"town_arrival":[800,850], "npc20_town":[891,850],
	"npc37_town_trader":[1740,850], "npc37_town_apprentice":[2380,850],
	"npc.freight_worker":[1420,1128], "npc37_town_archivist":[1730,1128]
}

static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P08" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_town_source"}
	var doc := base.duplicate(true)
	for id: String in SITES:
		if not doc.get("sites",{}).has(id): return {"error":"missing_town_site:"+id}
		doc.sites[id].at = SITES[id].duplicate()
	for id: String in ["west_station","mira_shop"]:
		if not doc.get("buildings",{}).has(id): return {"error":"missing_town_building:"+id}
	doc.buildings.west_station.at = [345,850]
	doc.buildings.west_station.street_reach = 40
	doc.buildings.mira_shop.at = [1260,850]
	doc.scenery = {"illustrated_rest_station":true}
	doc.zone_areas = {
		"P08_station":[0,530,700,540], "P08_market":[700,0,1475,985],
		"P08_workshop":[2175,530,675,620], "P08_courtyard":[700,985,1475,765]
	}
	var street := {}
	for id: String in ["observation_lift","north_left_cheek","north_right_cheek","north_receiving_gallery",
			"lookout_arrival_bridge","station_rest","cellar_turn_east","cellar_lower_flight","barrel_turn",
			"cool_room_turn","bottom_cellar_steps","cellar_receiving_sill"]:
		if not doc.get("entities",{}).has(id): return {"error":"missing_town_entity:"+id}
		street[id] = doc.entities[id]
	street.station_rest.properties.position = [620,1022]
	street.observation_lift.properties.initial_running = false
	_ground(street,"west_street",[[-40,868],[260,868],[260,1040],[830,1040],[830,1095],
		[900,1095],[900,1782],[-40,1782]])
	_deck(street,"bread_bridge",[260,868,410,16])
	_deck(street,"stairhead",[670,868,130,12],true)
	_deck(street,"bell_street",[800,868,1210,16])
	_flight(street,"market_outer_flight",[828,1040],[-154,-172])
	_deck(street,"stair_foot",[830,1040,42,10],true)
	_ground(street,"workshop_street",[[1120,1146],[2010,1146],[2010,868],[2890,868],
		[2890,1782],[1120,1782]])
	_deck(street,"courtyard_turn",[900,1146,220,12],true)
	_flight(street,"cellar_turn_west",[1086,1285],[-169,-139])
	doc.entities = street
	return doc

static func _add(rows: Dictionary, id: String, definition: String, properties: Dictionary) -> void:
	rows[id] = {"id":id,"definition_id":definition,"definition_version":1,"properties":properties}

static func _ground(rows: Dictionary, id: String, points: Array) -> void:
	_add(rows,id,"terrain.polygon",{"points":points,"material":"ground"})

static func _deck(rows: Dictionary, id: String, rect: Array, grate := false) -> void:
	_add(rows,id,"platform.timber" if grate else "platform.beam",
		{"rect":rect,"one_way":grate,"illustrated":true,"appearance":"scenery"})

static func _flight(rows: Dictionary, id: String, start: Array, rise: Array) -> void:
	_add(rows,id,"platform.stairs",{"position":start,"rise_to":rise,"walk_under":true})

static func attach(session: OrdinaryRoomSession) -> void:
	if not session.interior_id.is_empty(): return
	var shutter := StaticBody2D.new()
	shutter.name = "CourtyardShutter"
	var deck := FixedWorldProvider.rect(session.active_document.entities.courtyard_turn.properties.rect)
	shutter.position = deck.get_center()
	shutter.collision_mask = 0
	var collision := CollisionShape2D.new()
	var panel := RectangleShape2D.new()
	panel.size = deck.size
	collision.shape = panel
	shutter.add_child(collision)
	session.add_child(shutter)
	session.state.committed.connect(_refresh.bind(session,shutter))
	_refresh(session.state.revision,session,shutter)

static func _refresh(_revision: int, session: OrdinaryRoomSession, shutter: StaticBody2D) -> void:
	var progress := session.state.value
	var rights := session.content_catalog
	var lift := session.room.element_runtime.nodes.observation_lift as WorldMovingPlatform
	lift.initial_running = rights.passage_access("P08","d016",progress.flags,progress.services.equipped).matches
	lift.set_motion_running(lift.initial_running)
	shutter.collision_layer = 0 if rights.passage_access("P08","d400",progress.flags,progress.services.equipped).matches else 1

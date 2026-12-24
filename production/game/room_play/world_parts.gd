extends Node
## Shared encounter/device assembly in an ordinary session. The world owns
## receipts, resource transactions and character control across visits.
const Components = preload("library/setup.gd")
const Opening = preload("library/world_opening.gd")
const CROWN := "wr_P12_revisit_D"
const GEARS := {
	"P03":{"source":"wr_TG02","requires":["W"]},
	"P04":{"source":"wr_TG01","requires":[]}
}
# Lowest locked profile per bound motor. Chimes have no combat entitlement.
const PROFILES := {
	"sentry":"drop.7aa003bee373.t0", "charger":"drop.57fe007fea69.t0",
	"diver":"drop.1203cf9f0fa5.t1", "ground_fan_sentry":"drop.6438c1441a4e.t1",
	"fan_sentry":"drop.d44f4f270319.t1"
}

var session: OrdinaryRoomSession
var parts := Components.new()
var chest: WorldCoinChest
var discovery := ""
var gear_source := ""
var tick := -1

static func prepare(doc: Dictionary, data: Dictionary, catalog: WorldContentCatalog) -> String:
	var resolved := {}
	var issue := Components.validate(data, resolved)
	if issue: return issue
	doc.entities.merge(resolved.get("entities",{}))
	var bindings := {}
	for row: Dictionary in data.get("enemies",[]):
		var base: String = row.id.trim_prefix("plains_")
		var entity := WorldElementCatalog.instantiate_definition("enemy."+base,row.uid,Vector2(row.x,row.y),"windchime_plains")
		if entity.has("error"): return entity.error
		var actor: Dictionary = entity.entities[row.uid]
		actor.order = doc.entities.size()
		if row.has("max_health"): actor.properties.max_health = row.max_health
		doc.entities[row.uid] = actor
		if base == "chime_target": continue
		if not PROFILES.has(base): return "unbound enemy: " + row.uid
		var profile := catalog.enemy_drop_profile(PROFILES[base])
		if not profile.ok: return profile.error
		bindings[row.uid] = {"species_id":profile.species_id,"drop_profile_id":profile.profile_id}
	doc.content_bindings = {"enemy_instances":bindings}
	if data.has("gun"):
		doc.sites[PlainsOpening.SITE] = {"at":data.gun}
		doc.actions.append({"id":PlainsOpening.WAKE,"room_id":data.id,"grants":["p01_awake"]})
		doc.actions.append({"id":PlainsOpening.TAKE,"room_id":data.id,"requires":[["p01_awake"]],"grants":["gun"]})
	if data.has("discover"):
		var id: String = data.discovery_event
		var event := catalog.lookup("events",id)
		if not event.ok or event.row.room != data.id: return "invalid discovery: " + id
		doc.sites[id] = {"at":data.entrance[data.discovery_entry],"passage_rect":data.discover}
		doc.actions.append({"id":id,"room_id":data.id,"type":"discovery","grants":[id]})
	if data.has("coins"):
		var id: String = "scatter22_" + data.id
		var cache := catalog.lookup("coin_caches",id)
		if not cache.ok or cache.row.room != data.id or not cache.row.one_time or cache.row.amount != data.coin_amount:
			return "invalid coin source: " + id
		doc.sites[id] = {"at":[data.coins[0],data.coins[1]-18]}
	if data.has("reward"):
		var reward := catalog.lookup("rewards",CROWN)
		if not reward.ok or reward.row.room != data.id or reward.row.requires != ["W","D"] or reward.row.reward_kind != "equipment":
			return "invalid crown source"
		if not WorldRoomValidation.vector(data.reward) or not FixedWorldProvider.rect(doc.bounds).has_point(FixedWorldProvider.point(data.reward)):
			return "invalid crown site"
		doc.sites[CROWN] = {"at":data.reward}
	if data.has("gear"):
		if not GEARS.has(data.id): return "unbound gear: " + data.id
		var id: String = GEARS[data.id].source
		var reward := catalog.lookup("rewards",id)
		if not reward.ok or reward.row.room != data.id or reward.row.formal_item_id != id.trim_prefix("wr_") or reward.row.requires != GEARS[data.id].requires:
			return "invalid gear source: " + id
		doc.sites[id] = {"at":[data.gear[0],data.gear[1]-18]}
	return ""

static func snapshot(s: OrdinaryRoomSession) -> Dictionary:
	var result := s.room.snapshot()
	for uid: String in result:
		var actor: EnemyActor = s.room.enemies[uid]
		if actor.attack_behavior is Components.Encounters.Dive:
			result[uid].flight = actor.attack_behavior.flight_snapshot()
	return result

func install(s: OrdinaryRoomSession, data: Dictionary, entry: String) -> void:
	session = s
	s.add_child(self)
	process_physics_priority = -600
	s.controller.router.set_meta(&"world_up_interaction",true)
	s.room.set_meta("tick_found",-1)
	s.room.set_meta("left_open",false)
	parts.session = s
	parts.data = data
	parts.document = Components.Devices.document(data,s.room.region_id)
	var issue := parts.install(s.state.value.enemies,s._activate)
	if issue: push_error(issue)
	if data.has("shortcut"):
		parts.west = Components.ForestGate.new()
		s.room.add_child(parts.west)
		parts.west.install_closed(s)
	if data.has("gun") and not s.state.has("gun"):
		s.opening = Opening.new()
		s.opening.install(s,FixedWorldProvider.point(data.gun))
	if data.has("discover"): _discover(data,entry)
	if data.has("gear"):
		gear_source = GEARS[data.id].source
		var gear := Gear.new()
		s.room.add_child(gear)
		gear.setup(s,gear_source)
	s.state.committed.connect(_refresh)
	_refresh(s.state.revision)

func bind_rewards() -> void:
	if not parts.data.has("coins"): return
	# The ordinary host creates the one catalog-backed scatter. Only the
	# interaction stays visible through the room's own pickup artwork.
	chest = session.room.physical_action("scatter22_" + parts.data.id) as WorldCoinChest
	chest.radius = 35
	chest.hide()
	chest.set_process(false)
	_refresh(session.state.revision)

func _discover(data: Dictionary, entry: String) -> void:
	discovery = data.discovery_event
	# Replace the bridge's circular approach with the authored rectangle set.
	session.passage_discoveries = session.passage_discoveries.filter(func(site): return site.id != discovery)
	var event: Dictionary = session.content_catalog.lookup("events",discovery).row
	var zones: Array = [data.discover] + data.get("other_discover",[])
	for zone: Array in zones:
		session.passage_discoveries.append({"id":discovery,"event":event,"passage":FixedWorldProvider.rect(zone),
			"points":PackedVector2Array(),"radius":0})
	if entry == data.discovery_entry:
		session._observe_passages()

func _refresh(_revision: int) -> void:
	var state := session.state
	var room := session.room
	var known := not discovery.is_empty() and state.has(discovery)
	if known and not room.get_meta("discovered",false):
		room.set_meta("tick_found",tick if tick>=0 else -100)
	room.set_meta("discovered",known)
	room.set_meta("W",state.has("W"))
	room.set_meta("coins",chest.amount if chest and chest.opened() else 0)
	room.set_meta("gear",int(state.value.receipts.has(gear_source)))
	if gear_source: room.set_meta("gear_available",gear_available(room.room_id,state.has("W")))

static func gear_available(room_id: String, wall_climb: bool) -> bool:
	return GEARS.has(room_id) and (GEARS[room_id].requires.is_empty() or wall_climb)

func _physics_process(_delta: float) -> void:
	tick += 1
	session.room.set_meta("tick",tick)

# Reuse the catalog claim and grant transaction without legacy scenery.
class Gear extends WorldRoomDressing:
	var source: String

	func setup(s: OrdinaryRoomSession, id: String) -> void:
		host = s
		catalog = s.content_catalog
		source = id
		offers[id] = catalog.lookup("rewards",id).row
		points[id] = FixedWorldProvider.point(s.active_document.sites[id].at)
		label = Label.new()
		add_child(label)
		set_physics_process(false)
		host.controller.interact_requested.connect(interact)

	func in_reach(id: String) -> bool:
		return super(id) and host.player.grounded_contact() and host.player.position.distance_to(points[id]) <= 35

	func interact() -> void:
		claim(source,host.state.revision)

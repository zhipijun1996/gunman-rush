extends WorldGameHost
## One locked catalog and one world ledger for the playable rooms. A named
## slot opts into isolated native/Web persistence. Replays use RoomMemory.
const Geometry = preload("geometry.gd")
const Source = preload("source.gd")
const Visit = preload("session.gd")
const Town = preload("p08.gd")
const TownView = preload("../views/p08.gd")
const Approach = preload("p09.gd")
const ApproachView = preload("../views/p09.gd")
const QuayView = preload("../views/p09_view.gd")
const TreasureView = preload("../views/treasure_view.gd")
const WorldView = preload("../views/world_view.gd")
const CrestView = preload("../views/p22.gd")
const Mill = preload("p10.gd")
const MillView = preload("p10_view.gd")
const Herd = preload("p11.gd")
const Well = preload("p16.gd")
const Niche = preload("p17.gd")
const Yard = preload("p21.gd")
const YardView = preload("../views/p21_view.gd")
const Workshop = preload("p18.gd")
const WorkshopView = preload("../views/p18_view.gd")
const TIDE_VIEWS := {"P21":preload("../views/p21.gd"),"P18":preload("../views/p18.gd")}
const RETURN_ROOMS := {"P13":preload("p13.gd"),"P14":preload("p14.gd"),"P15":preload("p15.gd")}
const RETURN_VIEWS := {"P13":preload("../views/p13.gd"),"P14":preload("../views/p14.gd"),"P15":preload("../views/p15.gd")}
const ENTRIES := {"P06":"d005","P07":"d006","P08":"d007","P09":"d220","P10":"d012","P11":"d013","P13":"d018","P14":"d018","P15":"d019","P16":"d009","P17":"d010","P20":"d331","P21":"d400","P18":"d401","P22":"d595"}
# Existing campaign reception areas, with no bespoke plains assembly.
const RECEIVERS := {"Z01":"d246"}
signal boundary(edge: String)
var start_room := "P01"
var start_edge := ""
var slot := ""
var geometry := false
var plane: Geometry
var tide_view: Node2D
var return_view: Node2D
var mill_view: MillView
var grapple := false
var recoil_guard := false
var town_view: TownView
var approach_view: ApproachView
var treasure_view: TreasureView
var world_view: WorldView
var town_return := false
var scripted := false
var events := []
var tick := -1
var wall_climb := false
var double_jump := false
var boundary_edge := ""
var nocache := false

# F5 can restart a return visit without manufacturing reverse-edge flags
# or writing a trial to disk. Load the committed state just like a slot.
class Retry extends OrdinaryRoomSession.RoomMemory:
	var saved: Dictionary

	func load_profile() -> Dictionary:
		return saved

func retry_memory() -> Retry:
	if not slot.is_empty() or not active.state.storage is OrdinaryRoomSession.RoomMemory: return null
	var progress := active.state.value
	# Keep the same ledger on the P03 side of d017, including any TG02 claim.
	var homecoming: bool = RETURN_ROOMS.has(progress.room) or (progress.room == "P03" and progress.entry == "d017")
	# Keep the optional victory and the separate spring claim after leaving.
	var crest: bool = progress.room == "P10" or "P22" in progress.explored
	if not crest and not homecoming and not TIDE_VIEWS.has(progress.room) and progress.room != "P09" and progress.entry != "d400":
		if progress.room != "P08" or not active.state.has("town_east_wicket_open"): return null
	var memory := Retry.new()
	memory.saved = {"accepted":true,"payload":active.state.value.duplicate(true),"revision":active.state.revision}
	return memory

class Profile extends PlayableWorldSave:
	func configure_plains(id: String) -> void:
		configure_world("user://plains_m13_%s.json"%id,OS.has_feature("web"),id)
		key_prefix = "gunman_rush.plains.m13."
		save_kind = "plains_m13"

	func make_envelope(payload: Dictionary, revision: int) -> Dictionary:
		# Physics ages can round to integral values on disk. Sign the same
		# representation that the ordinary native/Web decoder will read.
		return super.make_envelope(JSON.parse_string(JSON.stringify(payload)),revision)

func has_room(id: String) -> bool:
	return (ENTRIES.has(id) or RECEIVERS.has(id) or Source.EDGES.has(id)) and super.has_room(id)

func read_destination(id: String) -> Dictionary:
	if not has_room(id): return {"error":"outside_plains:"+id}
	if RETURN_ROOMS.has(id):
		var base := super.read_destination(id)
		return base if base.has("error") else RETURN_ROOMS[id].build(base)
	if id == "P21":
		var base := super.read_destination(id)
		return base if base.has("error") else Yard.build(base)
	if id == "P18":
		var base := super.read_destination(id)
		return base if base.has("error") else Workshop.build(base)
	if id == "P10":
		var base := super.read_destination(id)
		return base if base.has("error") else Mill.build(base)
	if id == "P11":
		var base := super.read_destination(id)
		return base if base.has("error") else Herd.build(base)
	if id == "P17":
		var base := super.read_destination(id)
		return base if base.has("error") else Niche.build(base)
	if id == "P20":
		var base := super.read_destination(id)
		return base if base.has("error") else preload("p20.gd").build(base)
	if id == "P16":
		var base := super.read_destination(id)
		return base if base.has("error") else Well.build(base)
	if id == "P09":
		var base := super.read_destination(id)
		return base if base.has("error") else Approach.build(base)
	if id == "P08":
		var base := super.read_destination(id)
		return base if base.has("error") else Town.build(base)
	if not Source.EDGES.has(id): return super.read_destination(id)
	return Source.read(id,catalog)

# Match OrdinaryRoomSession.open. A shop, sign or arbitrary site is never
# an arrival, even if its coordinates happen to stand on a safe floor.
func _known_entry(doc: Dictionary, entry: String) -> bool:
	if entry.is_empty() or doc.exits.has(entry): return true
	if WorldBuildingRooms.entries(doc).has(entry): return true
	if not WorldRoomValidation.vector(doc.get("sites",{}).get(entry,{}).get("at")): return false
	for link: Dictionary in catalog.connections(doc.room_id).get("rows",[]):
		if link.connection_type == "interior" and link.id == entry: return true
	for station: Dictionary in catalog.object("transport").value.stations:
		if station.room == doc.room_id and station.id == entry: return true
	return false

func _guarded_entry(id: String, edge: String) -> bool:
	if id == "P22" or (id == "P10" and edge == "d595"): return true
	return RETURN_ROOMS.has(id) or id == "P09" or (id == "P08" and edge in ["d400","d008"])

func _check_saved_rooms(progress: Dictionary) -> String:
	# Reject stale active and cached layouts before any P01 wake, discovery
	# or defeated enemy can write a newer revision over the old profile.
	var visits: Variant = progress.get("visited_states",{})
	if not visits is Dictionary or not has_room(progress.rest.room): return "invalid_world_payload"
	var current := read_destination(progress.room)
	if current.has("error"): return current.error
	if progress.content_version != WorldRoomDocument.save_identity(current,catalog.bundle_sha256):
		return "room_content_save_version_mismatch"
	if not _known_entry(current,progress.entry):
		return "room_entry_unknown"
	if progress.rest.room == "P22" and not catalog.passage_access("P22","d595",progress.flags,progress.services.equipped).matches:
		return "passage_requirements_unmet"
	# A loaded reverse entry must have earned its actual door, too.
	if TIDE_VIEWS.has(progress.room) or _guarded_entry(progress.room,progress.entry):
		var edge: String = progress.entry if progress.entry else ENTRIES[progress.room]
		if not catalog.passage_access(progress.room,edge,progress.flags,progress.services.equipped).matches:
			return "passage_requirements_unmet"
	for id in visits:
		if not id is String or not visits[id] is Dictionary: return "invalid_world_payload"
		var visit: Dictionary = visits[id]
		if id == progress.room and visit == {"refresh_on_leave":true}: continue
		var doc := current if id == progress.room else read_destination(id)
		if doc.has("error"): return doc.error
		if visit.get("content_version") != WorldRoomDocument.save_identity(doc,catalog.bundle_sha256):
			return "room_content_save_version_mismatch"
		if not FixedWorldState.valid_enemy_snapshots(visit.get("enemies",{})) or not visit.get("mechanisms",{}) is Dictionary:
			return "invalid_world_payload"
	return ""

# The city reward is outside the trial. Only an explicit, unsaved start
# can simulate it. Direct entry and the new ledger use the same flags.
func _return_flags() -> Array:
	return ["W"] if active == null and storage == null and slot.is_empty() and wall_climb else []

func _mill_trial() -> Dictionary:
	if active != null or storage != null or not slot.is_empty(): return {}
	return {"H":grapple,"W":wall_climb,"D":double_jump,"Q":recoil_guard}

class CrestVisit extends Mill.Visit:
	func _stage_station_transaction(candidate: Dictionary, kind: String, id: String) -> void:
		# Before the first departure there is only a rest marker, no room
		# snapshot to refresh. A second rest must leave the same bare marker
		# for the ordinary save and same-room respawn checks.
		var visits: Dictionary = candidate.get("visited_states",{})
		if kind == "rest" and visits.get("P22") == {"refresh_on_leave":true}:
			visits.erase("P22")
		super._stage_station_transaction(candidate,kind,id)

class ReturnVisit extends OrdinaryRoomSession:
	var trial_flags: Array
	func _fresh_state(doc: Dictionary, entry: String) -> Dictionary:
		var fresh := super._fresh_state(doc,entry)
		if doc.exits.has(entry): fresh.rest.point = doc.exits[entry].spawn.duplicate()
		fresh.flags.append_array(trial_flags)
		return fresh

func startup_destination() -> Dictionary:
	if not slot.is_empty():
		if not slot.is_valid_identifier() or slot.length()>48: return {"ok":false,"error":"invalid_profile_id"}
		var profile := Profile.new()
		profile.configure_plains(slot)
		storage = profile
	if storage != null:
		var saved := storage.load_profile()
		if not saved.accepted: return {"ok":false,"error":saved.reason}
		if not saved.payload.is_empty():
			var error := _check_saved_rooms(saved.payload)
			if error: return {"ok":false,"error":error}
			start_edge = ""
			return {"ok":true,"room":saved.payload.room}
	var doc := read_destination(start_room)
	if doc.has("error"): return {"ok":false,"error":doc.error}
	if doc.has("play"): start_edge = Source.entry(doc,start_edge)
	elif start_edge.is_empty(): start_edge = ENTRIES.get(start_room,RECEIVERS.get(start_room))
	# No release, latch or workshop award is granted on a fresh start.
	var flags := _return_flags() if RETURN_ROOMS.has(start_room) else []
	if start_room in ["P10","P22"] and _mill_trial().get("H",false): flags.append("H")
	if _guarded_entry(start_room,start_edge) and not catalog.passage_access(start_room,start_edge,flags).matches:
		return {"ok":false,"error":"passage_requirements_unmet"}
	if TIDE_VIEWS.has(start_room) and (storage != null or start_edge != ENTRIES[start_room]):
		return {"ok":false,"error":"passage_requirements_unmet"}
	return {"ok":true,"room":start_room}

func make_session(doc: Dictionary) -> OrdinaryRoomSession:
	if active == null and slot.is_empty() and storage == null:
		if doc.room_id == "P21": return Yard.Trial.new()
		if doc.room_id == "P18": return Workshop.Trial.new()
	if RETURN_ROOMS.has(doc.room_id):
		var session := ReturnVisit.new()
		session.trial_flags = _return_flags()
		return session
	if doc.room_id in ["P10","P22"]:
		var mill := CrestVisit.new() if doc.room_id == "P22" else Mill.Visit.new()
		mill.trial = _mill_trial()
		return mill
	if not doc.has("play"): return super.make_session(doc)
	var visit := Visit.new()
	visit.options = {"world":true,"visible":true,"nocache":nocache,"W":wall_climb,"D":double_jump,
		"view":"geometry" if geometry else ""}
	return visit

func build_landing_collision(doc: Dictionary, probe: SubViewport) -> String:
	if not doc.has("play"): return super.build_landing_collision(doc,probe)
	probe.add_child(Source.terrain(doc))
	return ""

func enter_room(id: String, edge: String, prepared: Dictionary = {}, received := Vector2.INF, respawning := false) -> void:
	if not active: edge = start_edge
	# A same-town doorway creates a visit snapshot too. Count a homecoming
	# only when crossing back from another room in this running stage.
	var returning: bool = id == "P08" and not respawning and active != null and active.room.room_id != id and active.state.value.get("visited_states",{}).has(id)
	super.enter_room(id,edge,prepared,received,respawning)
	if last_error: return
	active.controller.shoot_ability.behavior().tide_wave_enabled = true
	tide_view = null
	return_view = null
	plane = null
	mill_view = null
	town_view = null
	approach_view = null
	treasure_view = null
	world_view = null
	if id == "P08":
		town_return = town_return or returning
		active.set_meta(&"town_return",town_return)
		Town.attach(active)
		town_view = TownView.new()
		town_view.name = "TownView"
		active.add_child(town_view)
		town_view.attach(active)
	if RETURN_ROOMS.has(id):
		RETURN_ROOMS[id].attach(active)
	elif id == "P09":
		Approach.attach(active)
	elif id in ["P10","P11"]:
		world_view = WorldView.new()
		var study: Node2D
		if id == "P10":
			Mill.attach(active)
			mill_view = MillView.new()
			mill_view.name = "MillView"
			active.add_child(mill_view)
			mill_view.attach(active,world_view.art_selected)
			study = mill_view
		else:
			study = Herd.attach(active,world_view.art_selected)
		world_view.attach(active,study,{"world":true,"visible":true,"nocache":nocache,
			"view":"geometry" if geometry else ""})
	elif id == "P16":
		Well.attach(active)
	elif id == "P17":
		Niche.attach(active)
	elif id == "P21":
		Yard.attach(active)
	elif id == "P18":
		Workshop.attach(active)
	if TreasureView.STUDIES.has(id):
		treasure_view = TreasureView.new()
		treasure_view.name = "TreasureView"
		active.add_child(treasure_view)
		treasure_view.attach(active)
	elif not active_doc.has("play") and not world_view:
		plane = Geometry.new()
		plane.attach(active)
		if id == "P22":
			for piece: CanvasItem in plane.scenery: plane.scenery[piece] = false
			world_view = CrestView.new()
			world_view.attach(active,plane,{"world":true,"visible":true,"nocache":nocache,
				"view":"geometry" if geometry else ""})
		elif RETURN_VIEWS.has(id):
			for piece: CanvasItem in plane.scenery: plane.scenery[piece] = false
			return_view = RETURN_VIEWS[id].new()
			return_view.name = "ReturnView"
			return_view.z_index = -11
			active.add_child(return_view)
			return_view.attach(active)
			if WorldView.FINISHED.has(id):
				var options := {"world":true,"visible":true,"nocache":nocache,
					"view":"geometry" if geometry else ""}
				if id == "P14":
					var state := active.state.value
					options.freight_open = catalog.passage_access(id,"d221",state.flags,state.services.equipped).matches
				world_view = WorldView.new()
				world_view.attach(active,return_view,options)
		elif id == "P09":
			for piece: CanvasItem in plane.scenery: plane.scenery[piece] = false
			approach_view = ApproachView.new()
			approach_view.name = "ApproachView"
			approach_view.z_index = -11
			active.add_child(approach_view)
			approach_view.attach(active)
			world_view = QuayView.new()
			world_view.attach(active,approach_view,{"world":true,"visible":true,"nocache":nocache,
				"view":"geometry" if geometry else ""})
		elif TIDE_VIEWS.has(id):
			# Both Tide rooms still run their approved dynamic studies for F6.
			for piece: CanvasItem in plane.scenery: plane.scenery[piece] = false
			tide_view = TIDE_VIEWS[id].new()
			tide_view.z_index = -11
			active.add_child(tide_view)
			tide_view.attach(active)
			world_view = YardView.new() if id == "P21" else WorkshopView.new()
			world_view.attach(active,tide_view,{"world":true,"visible":true,"nocache":nocache,
				"view":"geometry" if geometry else ""})
	select(geometry)
	if scripted:
		for adapter in ["KeyboardMouseAdapter","GamepadAdapter"]:
			active.player.get_node(adapter).process_mode = Node.PROCESS_MODE_DISABLED
		active.controller.jump_ability.jumped.connect(func(): events.append("jump"))
		active.controller.landed.connect(func(): events.append("land"))
		active.controller.shoot_ability.shot_fired.connect(func(_a,_b): events.append("shot"))
		active.controller.actor_resources.health.changed.connect(func(_a): events.append("hp"))
		if id == "P18":
			var bell: EnemyActor = active.room.enemies.test_bell
			bell.damageable.damaged.connect(func(hit: Dictionary):
				if hit.get("source_faction") == &"player":
					events.append("bell_skill" if hit.get("skill_attack",false) else "bell_shot"))

func select(value: bool) -> void:
	geometry = value
	if return_view and not world_view: return_view.select(value)
	if treasure_view: treasure_view.select(value)
	if world_view: world_view.select(value)
	if town_view: town_view.select(value)
	# A colour study paints its own surfaces. P22 uses the plane itself.
	if plane: plane.select(value and not town_view and (not world_view or world_view.study == plane))
	elif active_doc.has("play"): Visit.Views.select(active.room,value)

func map_crossing(source_gate: Dictionary, receiving: Dictionary, current: Vector2) -> Vector2:
	var mapped := super.map_crossing(source_gate,receiving,current)
	# Fast recoil may overlap the receiving grate or reach the next ledge
	# at the first sampled position. Start the hop on the seam itself. Keep
	# every lateral pixel and the incoming speed for the ordinary solver.
	if active.room.room_id in ["P05","P17","P18","P20"] and source_gate.direction[1] < 0:
		mapped.y = receiving.point[1]
	# d011 is wider than P18's one-way roof sill (399..517). Receive
	# off-axis falls inside its supported span, allowing half a body + 1.
	if active.room.room_id == "P09" and source_gate == active_doc.exits.d011:
		mapped.x = clampf(mapped.x,412,504)
	# P06's two masonry cheeks leave x1139..1286 clear at d014. Preserve
	# offsets inside the shaft and allow for the body and its safety margin.
	if source_gate == active_doc.exits.get("d014") and active.room.room_id == "P10":
		mapped.x = clampf(mapped.x,1152,1273)
	# The authored d595 spans x375..725, but only x502..598 is open in
	# the court floor. Keep half a body plus a pixel off each rim. On
	# descent keep the same offset about the mill's safe landing at x490.
	if source_gate == active_doc.exits.get("d595"):
		mapped.x = clampf(mapped.x,515,585)
		if active.room.room_id == "P22":
			mapped.x += receiving.spawn[0] - receiving.point[0]
	# d016's registered spans include solid shoulders. Keep the lateral
	# offset from the clear shaft centre (P08 960..1040, P12 920..1040).
	# Only the outermost approaches from the wider well need narrowing.
	if source_gate == active_doc.exits.get("d016"):
		if active.room.room_id == "P08":
			mapped.x = current.x - 20
		elif active.room.room_id == "P12":
			mapped.x = clampf(current.x + 20,973,1027)
	return mapped

func land_after_crossing(direction: Vector2, incoming: Vector2, target: Vector2) -> bool:
	if active.room.room_id == "P19" and active.state.value.entry == "d331" and direction.y<0:
		# From the left shaft wall aim at the near end of the receiving
		# grate (166 + half-body + 1). A longer hop would catch y=982.
		var near_end := 179.0
		var start := active.player.position.x
		if start < near_end:
			target.x = near_end
			incoming.y = maxf(incoming.y,-active.player.tuning.max_normal_fall_speed)
	return await super.land_after_crossing(direction,incoming,target)


func steer_descent() -> bool:
	if active.room.room_id == "P10" and active.state.value.entry == "d595": return true
	# At both wells the opening overhangs a one-way shelf. Steer toward
	# the receiving apron to keep an off-centre fall on the upper floor.
	if active.room.room_id == "P08" and active.state.value.entry == "d016": return true
	return active.room.room_id == "P05" and active.state.value.entry == "d005"

func transfer(edge: String, destination: String) -> void:
	if crossing or active.acquisition.active: return
	# A refused passage keeps the ordinary rollback and input lock.
	if not has_room(destination):
		# Use ordinary rollback to each usable shoulder at unfinished exits.
		if edge == "d010" or request_new_game.is_valid():
			await super.transfer(edge,destination)
			if last_error == "passage_destination_missing":
				notice.text = "已到试玩边界。可原路返回。"
			return
		var state := active.state.value
		if catalog.passage_access(active.room.room_id,edge,state.flags,state.services.equipped).matches:
			boundary.emit(edge)
			return
	if edge == "d221" and active.room.room_id == "P14":
		await super.transfer(edge,destination)
		if last_error == "passage_requirements_unmet":
			notice.text = "穿过货闸需要爬墙能力。"
		return
	super.transfer(edge,destination)

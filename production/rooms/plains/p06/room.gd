extends Node2D
## 双铃渡. The enclosing session owns traversal, currency, life and storage.
# View layers refer to fixed structural roles. Reordering the document in
# the editor must never change which hull supports a belfry or the tower.
const HULLS := [
	"crown_post", "east_post", "latch_landing", "west_shore", "east_shore",
	"west_arch", "well_pier", "east_belfry", "west_roof", "east_roof",
	"tower", "bridge_abutment"
]
const REUNION := "P06/reunion"
const GIFT_AMOUNT := 5
var session: OrdinaryRoomSession
var actor: PlayerController
var player: PlayerMotor
var camera: WorldCamera
var layout: Dictionary
var latch: Rect2
var latch_open := false
var hooks: Array[GrappleAnchor] = []
var tick := 0
var port := 1
var atlas := false
var mechanism := preload("mechanism.gd").new()
var ferry := preload("ferry.gd").new()
var hazard := preload("hazard.gd").new()
var _bar: StaticBody2D

func attach(s: OrdinaryRoomSession) -> void:
	s.touch_controls.hide_heal_at_full = true
	session = s
	actor = s.controller
	player = s.player
	camera = s.camera
	port = {"d005":1, "d006":2, "d014":3, "d224":4}.get(s.state.value.entry,1)
	process_physics_priority = 200
	layout = s.active_document.ferry_crossing.duplicate(true)
	layout.poly = []
	var entities: Dictionary = s.active_document.entities
	for id: String in HULLS:
		layout.poly.append(entities[id].properties.points)
	layout.oneway = [entities.landing_grate.properties.rect]
	for entity: Dictionary in entities.values():
		if entity.definition_id == "platform.timber" and entity.id != "landing_grate":
			layout.oneway.append(entity.properties.rect)
	s.room.get_node("TerrainComposer").hide()
	var ring: GrappleAnchor = s.room.element_runtime.nodes.latch_ring
	hooks.append(ring)
	ring.hide()
	latch = FixedWorldProvider.rect(layout.latch)
	_bar = add_box(latch)
	player.collision_mask |= TraversalMechanism.SHOT_ONLY_LAYER
	# Arriving from the forest must let the player walk away from the ring.
	latch_open = port == 4
	_bar.collision_layer = 0 if latch_open else TraversalMechanism.SHOT_ONLY_LAYER
	actor.traversal.hook_contact.connect(_pull_latch)
	for child: Node in [mechanism, hazard, ferry]:
		add_child(child)
		child.setup(self)
	for side: String in mechanism.bells:
		if _remembered("bell_" + side): mechanism.bells[side].state = mechanism.DOCKED
	mechanism.reset()
	ferry.saved = _remembered("reunion")
	ferry.reset(false)
	if _remembered("beetle"):
		hazard.phase = hazard.REST
		hazard.reset(false)
	preload("visual/view.gd").new().attach(self)

func _pull_latch(_at: Vector2) -> void:
	if actor.traversal.hook_target != hooks[0]: return
	latch_open = true
	_bar.collision_layer = 0

func _remembered(id: String) -> bool:
	return session.state.value.story_hosts.get("P06/" + id) == "done"

func gift_pending() -> bool:
	return not session.state.value.receipts.has("income:" + REUNION)

func remember(id: String) -> bool:
	if _remembered(id) and (id != "reunion" or not gift_pending()): return true
	if not session.lifetime.active or not actor.active or actor.has_pending_damage(): return false
	var state := session.state
	var next := state.candidate()
	next.story_hosts["P06/" + id] = "done"
	if id == "reunion":
		next = session.services.earned_candidate(next, REUNION, GIFT_AMOUNT)
	return state.commit(next,state.revision)

func _physics_process(delta: float) -> void:
	if not session.lifetime.active or not actor.active: return
	hazard.advance(delta)
	mechanism.advance(delta)
	ferry.advance(delta)
	tick += 1

func add_box(rect: Rect2, one_way := false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var box := RectangleShape2D.new()
	box.size = rect.size
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	shape.shape = box
	shape.one_way_collision = one_way
	if one_way: body.add_to_group(&"one_way_platform")
	body.add_child(shape)
	add_child(body)
	return body

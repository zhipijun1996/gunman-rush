extends Node2D
## Local to this room. The player motor owns contact, jump and drop-through.
signal departed
signal reunited
signal gift_granted(amount: int)

const BOARD := 0.25
const RISE := 3.0
const RECALL := 2.2
const APPROACH := 80.0
const FLIGHT := 1.4
const WINDUP := 0.36
# The mother faces the landing. Keep the full arc and rebounds on the nest,
# even if the player has already dropped through to the road below.
const FAN: Array[Vector2] = [
	Vector2(-122,-190), Vector2(-80,-236), Vector2(-39,-267),
	Vector2(4,-247), Vector2(52,-205)
]

var room
var phase := "bound"
var age := 0.0
var riding := false
var saved := false
var deck: Rect2
var nest: Rect2
var _carrier: WorldCarrierSurface
var _landing: StaticBody2D
var _bottom: float
var _top: float
var _return_from: float
var _aboard := 0.0
var _away := 0.0
var _approach_ride := false
var _retry_in := 0.0
var offer_age := -1.0

func _rect(spec: Array) -> Rect2:
	return Rect2(spec[0], spec[1], spec[2], spec[3])

func setup(host) -> void:
	room = host
	var spec: Dictionary = room.layout.ferry
	nest = _rect(spec.nest)
	_landing = room.add_box(nest, true)
	deck = _rect(spec.deck)
	_bottom = deck.position.y
	_top = spec.top

func _new_carrier() -> void:
	# A pending AnimatableBody transform can still publish after a port change.
	# Discard that body with its pending step, never the rider or their input.
	if _carrier: _carrier.free()
	_carrier = WorldCarrierSurface.new()
	_carrier.platform_size = deck.size
	_carrier.one_way = true
	_carrier.position = deck.get_center()
	_carrier.controller = room.actor
	_carrier.hide()
	add_child(_carrier)

func _enter(next: String) -> void:
	phase = next
	age = 0.0
	_aboard = 0.0
	_away = 0.0
	match phase:
		"bound", "ready":
			_carrier.shape_node.disabled = phase == "bound"
			_approach_ride = false
		"rising":
			departed.emit()
		"returning":
			_return_from = deck.position.y

func _released() -> bool:
	var m = room.mechanism
	return m.bells.L.state == m.DOCKED and m.bells.R.state == m.DOCKED

func reset(fresh: bool) -> void:
	if fresh: saved = false
	_retry_in = 0.0
	offer_age = -1.0
	riding = false
	deck.position.y = _bottom
	if not _carrier or phase not in ["bound", "ready"]: _new_carrier()
	_enter("ready" if _released() else "bound")

func _on_nest() -> bool:
	var player: PlayerMotor = room.player
	if not player.grounded_contact(): return false
	for i in player.get_slide_collision_count():
		var hit := player.get_slide_collision(i)
		if hit.get_collider() == _landing and hit.get_normal().y < -0.7:
			return true
	return false

func _move(from: float, to: float, duration: float) -> void:
	# Animate only the platform. Godot publishes the new pose next physics tick.
	var y := lerpf(from,to,smoothstep(0.0,duration,age))
	_carrier.position = Vector2(deck.get_center().x,y + deck.size.y*0.5)

func beak() -> Vector2:
	return nest.position + Vector2(152,-49)

func gift_drops() -> Array[Dictionary]:
	var safe := Vector2(nest.get_center().x,nest.position.y-18)
	return WorldCoinDrops.create_units(room.REUNION,FAN.size(),beak(),safe,room.session.room.room_id,FAN)

func _settle() -> void:
	var grant: bool = room.gift_pending()
	if not room.remember("reunion"):
		_retry_in = 0.5
		return
	offer_age = -1.0
	if not saved:
		saved = true
		_enter("home")
		reunited.emit()
	if grant:
		var loot: WorldCoinDrops = room.session.room.loot
		loot.sync()
		loot.play_scatter(beak())
		gift_granted.emit(FAN.size())

func advance(dt: float) -> void:
	age += dt
	_retry_in = maxf(0.0, _retry_in - dt)
	# Legacy rescues start the same offer on nest contact. Once the offer
	# starts, a failed save retries even if the player walks away.
	if offer_age < 0.0:
		if (phase == "joining" and age >= FLIGHT) or (saved and room.gift_pending() and _on_nest()):
			offer_age = 0.0
	else:
		offer_age += dt
		if offer_age >= WINDUP and _retry_in == 0.0: _settle()
	deck.position.y = _carrier.position.y - deck.size.y*0.5
	riding = phase != "bound" and _carrier.carries_player()
	_aboard = _aboard + dt if riding else 0.0
	_away = 0.0 if riding else _away + dt
	match phase:
		"bound":
			if _released(): _enter("ready")
		"ready":
			if _aboard >= BOARD: _enter("rising")
		"rising":
			# Give a jump during final braking the same credit as one at rest.
			if riding and deck.position.y <= _top + APPROACH: _approach_ride = true
			if _away >= 0.95:
				_enter("returning")
			elif deck.position.y <= _top:
				_enter("high")
			else:
				_move(_bottom,_top,RISE)
		"high":
			if riding: _approach_ride = true
			if not saved and _approach_ride and _on_nest():
				_enter("joining")
			elif _away >= 1.75:
				_enter("returning")
		"home":
			if age >= 0.7 and not riding: _enter("returning")
		"returning":
			if deck.position.y >= _bottom:
				_enter("ready")
			else:
				_move(_return_from,_bottom,RECALL)

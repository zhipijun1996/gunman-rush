extends Node
## One physical coordinate frame across a connected set of outdoor projections.
## Only exact shared plane pairs are admitted. Never infer coordinates for a
## door, a compact arena, a reload, or an unregistered destination.
var origins := {}
var edges := {}
var host: WorldGameHost
var center := Vector2.ZERO
var subject := Vector2.ZERO
var settled := false
var facing := 1.0
var phase := 0.0
var lead := 0.0
var displacement := Vector2.ZERO
var previous_room := ""
var enabled := true

func connect_rooms(a: Dictionary, edge: String, b: Dictionary) -> bool:
	var first: Dictionary = a.exits.get(edge,{})
	var second: Dictionary = b.exits.get(edge,{})
	if first.is_empty() or second.is_empty() or first.has("interaction") or second.has("interaction"):
		return false
	if not origins.has(a.room_id) or edges.has(edge): return false
	var normal := FixedWorldProvider.point(first.direction)
	if normal != -FixedWorldProvider.point(second.direction): return false
	var shift := FixedWorldProvider.point(first.point) - FixedWorldProvider.point(second.point)
	var axis := 1 if normal.x != 0 else 0
	for i in 2:
		if not is_equal_approx(first.span[i],second.span[i] + shift[axis]): return false
	var offset: Vector2 = origins[a.room_id] + shift
	if origins.has(b.room_id) and origins[b.room_id] != offset: return false
	origins[b.room_id] = offset
	edges[edge] = [a.room_id,b.room_id]
	return true

func covers(from: String, edge: String, to: String) -> bool:
	return enabled and settled and from != to and from in edges.get(edge,[]) and to in edges[edge]

func _ready() -> void:
	process_physics_priority = 1350

func _physics_process(dt: float) -> void:
	if not enabled or host.active == null: return
	var session := host.active
	var id: String = session.room.room_id
	if not origins.has(id) or not session.interior_id.is_empty():
		settled = false
		return
	var next: Vector2 = session.player.position + origins[id]
	var reset := not settled or (id != previous_room and not host.crossing) or next.distance_to(subject) > 128.0
	previous_room = id
	displacement = Vector2.ZERO if reset else next - subject
	subject = next
	if absf(displacement.x) > .06:
		facing = signf(displacement.x)
		phase = fmod(phase + absf(displacement.x) * TAU/56.0,TAU)
	if reset:
		center = subject + Vector2(0,-48)
		lead = 0
		settled = true
		return
	# Timestep-invariant follow, no render-loop rounding or reset at the join.
	var moving := absf(displacement.x) > .1
	lead = lerpf(lead, facing*64 if moving else 0.0, 1.0-exp(-dt*5.0))
	var goal := subject + Vector2(lead,-48)
	center.x = move_toward(center.x,lerpf(center.x,goal.x,1-exp(-dt*8)),dt*375)
	# During long drops, show the landing before the feet reach the edge.
	# Use displacement in the shared frame so a room swap cannot fake a fall.
	var falling := smoothstep(160.0,720.0,displacement.y / dt)
	var error := goal.y + 56.0*falling - center.y
	var dead := 26.0 if not session.player.is_on_floor() else 0.0
	var follow := 1.0-exp(-dt*(6.0+1.6*falling))
	center.y += clampf((error-clampf(error,-dead,dead))*follow, -dt*550,dt*820)

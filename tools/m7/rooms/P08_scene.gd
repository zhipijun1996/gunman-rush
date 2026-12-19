extends Node2D

const NORTH := 72.0
const STREET := 868.0
const SOUTH := 1677.0
const GOLD := Color("ffcd72")
const STEEL := Color("7290a1")
const ROCK := Color("344451")
var s: OrdinaryRoomSession
var deck: WorldCarrierSurface
var sills: Array[StaticBody2D]
var walls: Array[StaticBody2D]
var target := STREET
var speed := 0.0
var release := 0.0
var nudge := 0.0
var away := false

func install(session: OrdinaryRoomSession) -> void:
	s = session
	z_index = -3
	process_physics_priority = -110
	for body in s.room.get_children():
		if body is StaticBody2D and body.has_meta(&"world_ground"):
			var r: Rect2 = body.get_meta(&"world_ground")
			if r.size == Vector2(350,10) and r.position.y in [NORTH,SOUTH]:
				sills.append(body)
	var entry: String = s.state.value.entry
	if entry == "d016": target = NORTH
	if entry == "d400": target = SOUTH
	if target == SOUTH: release = 1.0
	deck = WorldCarrierSurface.new()
	deck.controller = s.controller
	deck.platform_size = Vector2(348,18)
	deck.position = Vector2(1000,target+9)
	add_child(deck)
	for x: float in [817.0,1183.0]:
		var wall := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(16,1920)
		shape.shape = rect
		wall.position = Vector2(x,875)
		wall.add_child(shape)
		add_child(wall)
		walls.append(wall)
	_set_rails(target != STREET)
	_update_sills(target)
	s.controller.interact_requested.connect(_use)

func _set_rails(enabled: bool) -> void:
	away = enabled
	for wall in walls: wall.collision_layer = 1 if enabled else 0

func _update_sills(y: float) -> void:
	# The fixed receiving tread folds out of the way as the deck takes its place.
	for sill in sills:
		sill.collision_layer = 0 if absf(sill.position.y-5-y)<38 else 1
	var drop := y == SOUTH and target == SOUTH
	if drop != deck.one_way:
		deck.one_way = drop
		deck.shape_node.one_way_collision = drop
		if drop: deck.add_to_group("one_way_platform")
		else: deck.remove_from_group("one_way_platform")

func _use() -> void:
	if not s.controller.active or not deck.carries_player(): return
	var x := s.player.position.x
	var y := deck.position.y-9
	if y != target or x < 858 or x > 1142: return
	if y == STREET:
		if not s.state.has("town_arrival"):
			nudge = 1
			return
		if x > 1000 and s.state.has("heart_inspected"):
			if release < 1: return
			target = SOUTH
		else:
			target = NORTH
	else:
		target = STREET
	_set_rails(true)
	_update_sills(y)

func _physics_process(dt: float) -> void:
	var y := deck.position.y-9
	nudge = maxf(0,nudge-dt)
	if target != y:
		var remaining := absf(target-y)
		speed = minf(minf(speed+dt*780,385),sqrt(2*760*remaining))
		var step := move_toward(y,target,maxf(1,speed*dt))
		deck.position = Vector2(1000,step+9)
		_update_sills(step)
	elif away and y == STREET:
		speed = 0
		_set_rails(false)
	elif y == STREET and absf(s.player.position.x-1000)<340 and s.state.has("town_arrival") and s.state.has("heart_inspected"):
		release = move_toward(release,1,dt*1.45)
	queue_redraw()

func _arrow(p: Vector2, up: bool, color: Color) -> void:
	var d := Vector2.UP * (1 if up else -1)
	draw_line(p-13*d,p+13*d,color,4)
	draw_polyline(PackedVector2Array([p+2*d-Vector2(10,0),p+13*d,p+2*d+Vector2(10,0)]),color,4)

func _draw() -> void:
	for x: float in [833.0,1167.0]:
		draw_line(Vector2(x,0),Vector2(x,1750),GOLD if away else STEEL,4)
	for direction: int in [-1,1]:
		var p := Vector2(1000 + (3+release*182)*direction,890)
		var half := PackedVector2Array([p,p+Vector2(171*direction,0),p+Vector2(171*direction,60),p+Vector2(92*direction,140),p+Vector2(0,171)])
		draw_colored_polygon(half, ROCK)
		draw_polyline(half,STEEL,3)
		draw_line(p,p+Vector2(0,171),GOLD,4)
	if not s.state.has("town_east_wicket_open"):
		draw_line(Vector2(1216,887),Vector2(2780,887),GOLD,4)
		draw_rect(Rect2(1211,876,15,22),GOLD)
		draw_rect(Rect2(2768,650,24,218),GOLD,false,4)
	var at := Vector2(1000,deck.position.y-9)
	draw_line(at-Vector2(174,0),at+Vector2(174,0),GOLD,4)
	if away:
		if at.y == SOUTH:
			draw_dashed_line(at-Vector2(174,0),at+Vector2(174,0),Color("74d5ee"),6,10)
			_arrow(at+Vector2(0,40),false,GOLD)
		if at.y == NORTH:
			_arrow(at+Vector2(0,-28),true,GOLD)
		_arrow(at+Vector2(-78,-52),target < at.y or at.y==SOUTH,GOLD)
		return
	var active := s.state.has("town_arrival")
	var handle := at+Vector2(-75 if release >= 1 else 0,-65)
	_arrow(handle,true,GOLD if active else STEEL)
	if release >= 1:
		var down := at+Vector2(75,-65)
		_arrow(down,false,GOLD)
		if absf(s.player.position.x-1000) <= 142:
			var right := s.player.position.x > 1000
			draw_circle(down if right else handle,23,GOLD,false,3)
			var start := at if right else at-Vector2(142,0)
			draw_line(start, start+Vector2(142,0), GOLD, 7)
	if not active:
		draw_line(handle+Vector2(-17,14),handle+Vector2(17,-14),GOLD,4)
		if nudge>0:
			var point := Vector2(733,830)
			draw_line(handle,point,GOLD,2)
			draw_circle(point,17+6*nudge,GOLD,false,4)

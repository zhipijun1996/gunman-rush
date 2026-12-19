extends Node2D
## A background runner, on a separate plane from the playable deck. Only the
## cracked partition under the western overhang ever possesses a collider.
const PARTITION := Rect2(438,1614,42,274)
const WEST := 457.0
const EAST := 1516.0
const FUR := Color("c47d4e")
const YOUNG := Color("ffd688")
const EYE := Color("223243")
var session: OrdinaryRoomSession
var wall: StaticBody2D
var memory: Dictionary
var x := 1270.0
var heading := -1.0
var alert := 0.0
var windup := 0.0
var running := false
var impact := 0.0
var stride := 0.0
var cub := Vector2(1620,1454)
var perched := false
var shout := Vector2.ZERO
var ring := 0.0

func install(s: OrdinaryRoomSession) -> void:
	session = s
	z_index = -2
	# Per-playthrough host memory. Never inject flags into the campaign.
	var storage := session.state.storage
	if not storage.has_meta(&"p12_den"):
		storage.set_meta(&"p12_den",{"west":false,"east":false})
	memory = storage.get_meta(&"p12_den")
	perched = memory.east
	if not memory.west:
		wall = StaticBody2D.new()
		wall.position = PARTITION.get_center()
		var box := CollisionShape2D.new()
		box.shape = RectangleShape2D.new()
		box.shape.size = PARTITION.size
		wall.add_child(box)
		add_child(wall)
	s.controller.shoot_ability.shot_fired.connect(_heard)

func _heard(_aim: Vector2, _serial: int) -> void:
	var p := session.player.position
	if p.y < 1230 or p.y > 1780: return
	shout = p
	ring = 0.35
	if running or windup > 0 or impact > 0: return
	heading = -1.0 if p.x < x else 1.0
	alert = 1.45
	# The last ascent shot is still below the deck. A shot from the eastern
	# forecourt, on the other hand, carries unobstructed around the lip.
	if p.y > 1558 and p.x < 1712: return
	windup = 0.48

func _physics_process(delta: float) -> void:
	alert = maxf(alert-delta,0)
	impact = maxf(impact-delta,0)
	ring = maxf(ring-delta,0)
	if windup > 0:
		windup = maxf(windup-delta,0)
		running = windup == 0
	if running:
		x += heading*delta*395
		stride += delta*21
		if x <= WEST or x >= EAST:
			x = clampf(x,WEST,EAST)
			running = false
			impact = 0.39
			if x == WEST:
				if not memory.west:
					memory.west = true
					wall.queue_free()
			else:
				memory.east = true
	if memory.east:
		var back := Vector2(x-heading*16,1474)
		if perched: cub = back
		else:
			cub = cub.move_toward(back,delta*530)
			perched = cub.is_equal_approx(back)
	queue_redraw()

func _draw() -> void:
	if not memory.west:
		draw_rect(PARTITION,Color("59616a"))
		draw_rect(PARTITION,FUR,false,3)
		draw_polyline(PackedVector2Array([Vector2(444,1614),Vector2(467,1694),Vector2(449,1750),Vector2(463,1785),Vector2(443,1888)]),EYE,5)
	if not memory.east: draw_rect(Rect2(1596,1474,50,14),FUR)
	if ring>0: draw_arc(shout,12+270*(0.35-ring),0,TAU,36,Color(YOUNG,ring*2),3)
	if impact>0:
		for i in 2:
			draw_arc(Vector2(x+heading*62,1510),9+(0.4-impact)*125+i*14,0,TAU,24,Color(YOUNG,impact*2.4),4)
	var lift := 13.0 if alert>0 else 0.0
	if running: lift = 5*absf(sin(stride))
	if windup>0: lift = -10
	if impact>0: lift = -6
	var torso := Vector2(x,1529-lift)
	draw_rect(Rect2(torso-Vector2(49,34),Vector2(98,60)),FUR)
	for side: int in [-1,1]:
		var foot := x+side*(34+(sin(stride)*12 if running else 0.0))
		draw_line(Vector2(foot,torso.y+10),Vector2(foot,1565),FUR,15)
	var head := torso+Vector2(heading*44,-3-lift)
	draw_circle(head,24,FUR)
	draw_circle(head+Vector2(heading*9,-5),5,EYE)
	draw_line(head+Vector2(-heading*11,-16),head+Vector2(-heading*19,-26-lift),YOUNG,7)
	if alert>0 and not running:
		for i in 2:
			draw_arc(head,41+i*12,-0.6 if heading>0 else PI-0.6,0.6 if heading>0 else PI+0.6,12,YOUNG,3)
	draw_rect(Rect2(cub-Vector2(18,13),Vector2(36,26)),YOUNG)
	draw_circle(cub+Vector2(-12,-7),11,YOUNG)
	draw_circle(cub+Vector2(-14,-8),3,EYE)

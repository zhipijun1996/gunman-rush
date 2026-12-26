extends Node
## Local framing for WorldCamera. Keep its damping, visibility constraint,
## door planes, manual look and acquisition effects throughout the climb.
var session: OrdinaryRoomSession
var rig: Node
var resting := 0.0
var at_east_bank := false
var crossing := false

func attach(visit: OrdinaryRoomSession, mechanism: Node) -> void:
	session = visit
	rig = mechanism
	process_physics_priority = 1200
	# Keep a strip of solid wall in frame even with the player against it.
	session.camera.zones.zone("main").display = [-48,0,1448,3000]
	_frame(0.0)
	session.camera.reset_view()

func _physics_process(delta: float) -> void:
	if session.camera.is_current(): _frame(delta)

func _frame(delta: float) -> void:
	var player := session.player
	var feet := player.position+Vector2(0,18)
	var grounded := player.grounded_contact()
	if grounded or feet.y < 1780 or feet.y > 2040:
		at_east_bank = feet.x >= 767 and absf(feet.y-2018)<3
	if grounded or feet.y < 810 or feet.y > 1325:
		crossing = false
	var pulling := session.controller.traversal.state in [&"hook_pull",&"hook_hang"]
	if pulling:
		at_east_bank = false
		if feet.x < 490 and feet.y < 1330 and feet.y > 1070:
			crossing = true
	# A quick jump to the pier always keeps both boards in view. Waiting
	# on the sunken east board reveals the path beyond its right edge.
	resting = resting+delta if rig.rider == 1 and rig.d >= 189 else 0.0
	var corner := _corner(feet,player.velocity.y)
	if pulling and feet.y >= 1500 and feet.x > 425:
		# While hanging, leave both the next hook and the landing in frame.
		corner = Vector2(195,clampf(feet.y-410,1240,1462))
	var zone := session.camera.zones.zone("main")
	# Slightly widen around the pulleys, just enough to clear the HUD
	# above the west reward and keep the lower fork on screen.
	var lift := smoothstep(1760,1860,corner.y)*(1-smoothstep(1870,2080,corner.y))
	zone.zoom = lerpf(1.6,1.48,lift)
	zone.anchor = [corner.x+400,corner.y+225]
	zone.follow_range = [0,0]

func _corner(p: Vector2, vy: float) -> Vector2:
	var x := p.x
	var y := p.y
	if y < 1520:
		if crossing: return Vector2(130,808)
		# Show the destination shoulder before committing to a hook jump.
		var top := clampf(y-330,0,920)
		var right := smoothstep(540,876,x)
		var west := lerpf(-38,130,smoothstep(640,1060,y))
		top = lerpf(top,585,smoothstep(780,964,y)*(1-smoothstep(990,1160,y))*right)
		top += 140*smoothstep(1300,1450,y)
		return Vector2(lerpf(west,375,right),top)
	if y < 1900 and x > 425 and not at_east_bank:
		return Vector2(195,clampf(y-330,1060,1382))
	if y > 2398:
		var tunnel := smoothstep(318,735,x)
		var exit_pan := smoothstep(2410,2650,y)
		return Vector2(lerpf(-40,393,tunnel),lerpf(2250,lerpf(2360,2550,tunnel),exit_pan))
	var pair := Vector2(lerpf(-22,0,smoothstep(412,636,x)),1866)
	var bank := Vector2(clampf(x-406,390,600),1720+21*smoothstep(815,1180,x))
	if x >= 805 and y <= 2024: return bank
	if at_east_bank:
		if x >= 766 and absf(y-2018)<3: return bank
		var fall := smoothstep(1860,1960,y) if vy >= 0 else 0.0
		return Vector2(lerpf(0,390,smoothstep(672,806,x)),lerpf(1720,1866,fall))
	pair.y = minf(pair.y,y-130)
	if x < 245:
		var west := smoothstep(1880,2050,y)
		pair.y = minf(pair.y,lerpf(1700,1866,west))
		pair.x = lerpf(-42,pair.x,west)
	var low := smoothstep(2290,2344,y)
	if x < 430:
		# Pan before the player leaves the low board. Without this
		# anticipation the first return step appears only after the fall.
		var lip := (1-smoothstep(135,235,x))*smoothstep(2190,2285,y)
		var down := maxf(lip*.69,smoothstep(2290,2398,y))
		pair.y = lerpf(pair.y,2250,down)
		return pair
	if y <= 2024:
		return pair.lerp(bank,smoothstep(695,805,x))
	var descend := maxf(low,smoothstep(.32,.85,resting))
	if y > 2110+rig.d and rig.rider == 0 and vy > 0 and x > 510:
		descend = maxf(descend,smoothstep(2100+rig.d,2240+rig.d*.5,y))
	return pair.lerp(Vector2(393,2140),descend*smoothstep(430,568,x))

extends Node2D
## P09 colour study. Observe the live assembly, including the retracting gate.
const Feed = preload("../stage/p09.gd").Feed
const Gate = preload("res://rooms/world/world_shortcut_gate.gd")
const INK := Color("193444")
const IRON := Color("365761")
const GOLD := Color("ffd26d")
const HOT := Color("fff4b3")
const COPPER := Color("cd703a")
const COGS := [Vector2(1530,515),Vector2(1658,604),Vector2(1772,658),Vector2(1864,688)]
const RADII := [85,72,54,43]
const Sound = preload("p09_sound.gd")
var drive: WorldOrbitDrive
var feed: Feed
var latch: Gate
var player: PlayerMotor
var rocks := {}
var planks := {}
var landed_at := -1.0
var delivered_at := -1.0

func attach(s: OrdinaryRoomSession) -> void:
	var land := preload("p09_land.gd").new()
	land.show_behind_parent = true
	add_child(land)
	player = s.player
	drive = s.room.element_runtime.nodes["wheel/drive"]
	latch = s.room.get_node("Latch_d008")
	feed = s.get_node("Feed")
	var foley := Sound.new()
	foley.name = "MillSound"
	add_child(foley)
	foley.setup(drive,feed,player)
	feed.landed.connect(func(): landed_at = drive.motion_clock)
	feed.delivered.connect(func(): delivered_at = drive.motion_clock)
	for item: Dictionary in s.active_document.entities.values():
		if item.definition_id == "terrain.polygon":
			var outline := PackedVector2Array()
			for p: Array in item.properties.points: outline.append(FixedWorldProvider.point(p))
			rocks[item.id] = outline
		elif item.definition_id == "platform.timber":
			planks[item.id] = FixedWorldProvider.rect(item.properties.rect)
	# Both views replace the native outlines. Leave the live bodies, the
	# arch pose, and the original interaction prompt in the same visit.
	latch.arch.hide()
	for part: Node2D in drive.carriers + [drive,feed.plate]:
		part.self_modulate.a = 0
	queue_redraw()

func _process(_delta: float) -> void:
	if visible: queue_redraw()

func _notification(what: int) -> void:
	# A pause can land after the wheel moved but before _process ran.
	if what == NOTIFICATION_PAUSED and drive and visible: queue_redraw()

func _draw() -> void:
	var t := drive.motion_clock
	_smoke(t)
	_city(t)
	_wheel()
	_ears(t)
	_bracing()
	draw_rect(Rect2(1479,940,71,101),IRON)
	for x in range(1484,1550,9): draw_rect(Rect2(x,947,5,88),INK)
	_belt()
	_scatter(Feed.STOPS[2],landed_at,1.0)
	_scatter(Feed.STOPS[4],delivered_at,.45)
	_town(t)
	_field(t)
	_banks()
	_decks()
	_transfer()
	for board in drive.carriers: _board(board.position,board.platform_size)

func _poly(coords: Array, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2): points.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(points,tint)

func _brass(p: Vector2, r: float) -> void:
	draw_circle(p,r,INK,true,-1,true)
	draw_circle(p,r*.69,COPPER,true,-1,true)
	draw_circle(p,r*.48,GOLD,true,-1,true)
	draw_circle(p-Vector2.ONE*r*.15,r*.22,HOT)

func _city(t: float) -> void:
	for i in COGS.size():
		var at: Vector2 = COGS[i]
		var r: float = RADII[i]
		var stamp := t-Sound.DROP-Sound.PULSE*i
		var pulse := 1.0-smoothstep(.04,.44,fposmod(stamp,2.0)) if stamp>=0 else 0.0
		var rim := Color("607f7d").lerp(Color("de8840"),pulse)
		var light := Color("f9ce7b").lerp(Color("fff7c7"),pulse)
		var start := t*(1 if i%2 else -1)*56.0/r
		draw_circle(at,r*.73,Color("fff1c449"))
		if pulse>0: draw_circle(at,r*1.22,Color(Color("ffcb57"),pulse*.31))
		draw_arc(at,r*.8,0,TAU,84,rim,r*.22,true)
		draw_arc(at,r*.7,0,TAU,84,light,2,true)
		var teeth := roundi(r*.21)
		for j in teeth:
			var n := Vector2.from_angle(start+TAU*j/teeth)
			draw_line(at+n*r*.87,at+n*r,rim,16)
			draw_line(at+n*(r-3),at+n*r,light,15)
		for j in 6:
			draw_line(at,at+Vector2.from_angle(start+TAU*j/6)*r*.76,rim,r*.11)
		draw_circle(at,r*.28,rim)
		draw_circle(at,r*.16,light)
		draw_circle(at,r*.09,rim)
		for j in 3:
			var p := at+Vector2.from_angle(start+j*TAU/3)*r*.81
			draw_circle(p,3,light,true,-1,true)
	_poly([1458,368,1520,398,1586,350,1550,431,1521,451],Color("986347"))
	draw_polyline([Vector2(1458,368),Vector2(1520,398),Vector2(1586,350)],COPPER,9,true)
	draw_polyline([Vector2(1458,365),Vector2(1520,395),Vector2(1586,347)],GOLD,3,true)

func _wheel() -> void:
	var ctr := drive.position+Vector2(0,17)
	var radius := drive.radius
	var rim := Color("94896eaa")
	for x in [580,835,955,1205]:
		draw_line(ctr,Vector2(x,1200),Color("69848173"),19,true)
		draw_line(ctr,Vector2(x+8,1200),Color("fff4c590"),3,true)
	for board in drive.carriers:
		var axis := (board.position-drive.position).normalized()
		var p := ctr+axis*radius
		var fan := PackedVector2Array([ctr+axis*95])
		for i in 13:
			fan.append(ctr+axis.rotated(.035+i*.042)*(radius-33))
		fan.append(ctr+axis.rotated(.45)*144)
		draw_colored_polygon(fan,Color("f5cf819c"))
		draw_polyline(fan.slice(0,-1),Color("ffefb7ac"),3,true)
		draw_line(ctr,p,rim,10,true)
		draw_line(p,ctr+axis.rotated(PI*.25)*radius,rim,2,true)
	draw_arc(ctr,radius,0,TAU,240,rim,13,true)
	draw_arc(ctr,radius-22,0,TAU,240,rim,3,true)
	draw_circle(ctr,76,Color("828675"))
	draw_circle(ctr,65,Color("d0ad71"))
	draw_circle(ctr,53,Color("768379"))

func _belt() -> void:
	var track := PackedVector2Array(Feed.STOPS.slice(0,4))
	for p in track.size(): track[p] += Vector2(0,25)
	draw_polyline(track,Color("97795791"),14,true)
	for i in range(1,3):
		draw_dashed_line(track[i-1],track[i],Color("ffde8bba"),5,16)
	var at := feed.center
	var box := Rect2(at-Vector2(75,24),Vector2(150,48))
	var lean := smoothstep(-.01,.15,feed.elapsed)*.31
	draw_set_transform(Vector2(892,510),lean)
	draw_line(Vector2(-63,-9),Vector2(0,8),Color("866452"),8,true)
	draw_line(Vector2(63,-9),Vector2(0,8),Color("866452"),8,true)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(892,515),Vector2(892,584),Color("897c68"),12)
	draw_set_transform(at,.14*sin(feed.elapsed*9) if feed.elapsed>0 and not feed.arrived else 0.0)
	_poly([-74,-14,-59,-22,-38,-19,14,-24,58,-18,76,-23,69,11,75,23,23,21,-24,24,-75,19],Color("ad5c2f"))
	for i in 8:
		var y := i*5-18
		var x := 65+(i*7)%15
		var line := PackedVector2Array([Vector2(-x,y*1.47),Vector2(-43,y),Vector2(0,y*1.19),Vector2(45,y),Vector2(70,y*1.19+2)])
		draw_polyline(line,Color("eca540") if i%2 else GOLD,4,true)
		draw_line(line[-1],line[-1]+Vector2(10,-i%4),HOT,2,true)
	for x in [-44,44]:
		draw_rect(Rect2(x-5,-22,10,44),Color("82422f"))
		draw_rect(Rect2(x-3,-19,2,38),Color("cc8651"))
		draw_circle(Vector2(x,3),7,Color("82422f"))
		draw_circle(Vector2(x,3),3,GOLD)
	draw_set_transform(Vector2.ZERO)
	if feed.arrived:
		draw_rect(Rect2(box.position,Vector2(150,6)),INK)
		draw_rect(Rect2(box.position,Vector2(150,2)),HOT)

func _town(t: float) -> void:
	_poly([43,236,115,173,211,242,211,372,43,372],Color("c68b5f"))
	_poly([43,259,115,186,210,244,210,278,124,234],Color("965543"))
	draw_rect(Rect2(153,125,29,89),Color("855345"))
	draw_rect(Rect2(149,121,37,11),Color("a24934"))
	for i in 12:
		var f := fposmod(t*.31+i/12.0,1)
		draw_circle(Vector2(166+64*f*f+7*sin(t+6*f),120-f*92),7+12*f,Color(Color("fff2d8"),.55*(1-f)))
	for x in [66,140,204]:
		draw_rect(Rect2(x,236,8,136),Color("7a4335"))
	draw_rect(Rect2(60,260,150,9),Color("8f4737"))
	draw_rect(Rect2(59,349,151,6),Color("8f4737"))
	draw_rect(Rect2(53,274,78,74),Color("e7ad72"))
	for i in 5:
		draw_line(Vector2(58,277+14*i),Vector2(129,277+14*i),Color("bd7756"),2)
	draw_line(Vector2(56,287),Vector2(118,346),Color("bc7049"),6,true)
	draw_circle(Vector2(184,318),57,Color("ffda662e"))
	draw_rect(Rect2(158,330,46,15),GOLD)
	_poly([34,237,115,161,230,246,213,249,115,187,50,251],Color("ab4631"))
	draw_rect(Rect2(157,285,50,61),Color("774036"))
	draw_rect(Rect2(162,290,40,51),HOT)
	draw_line(Vector2(182,289),Vector2(182,346),Color("984631"),4)
	draw_line(Vector2(160,316),Vector2(206,316),Color("984631"),4)
	draw_rect(Rect2(150,387,12,179),Color("834f38"))
	_poly([163,410,212,416,159,480],Color("975735"))
	_poly([150,389,217,389,271,419,150,419],Color("ba5836"))
	for p: Vector2 in [Vector2(240,341),Vector2(242,464)]:
		draw_line(p-Vector2(0,48),p+Vector2(0,27),Color("955133"),4)
		draw_line(p-Vector2(0,48),p-Vector2(43,48),Color("955133"),5)
		var glow := .7+.13*sin(t*4)+.1*cos(t*9)
		for r in [29,44,60]: draw_circle(p,r,Color(Color("ffcd5c"),.20*glow))
		draw_circle(p,29,Color("ffe889a6"))
		draw_rect(Rect2(p-Vector2(12,19),Vector2(24,38)),Color("a33626"))
		draw_rect(Rect2(p-Vector2(9,14),Vector2(18,28)),HOT)
		for y in [-15,13]: draw_rect(Rect2(p+Vector2(-13,y),Vector2(26,3)),COPPER)
		draw_rect(Rect2(p+Vector2(-2,23),Vector2(4,10)),Color("af4930"))
	draw_rect(Rect2(154,526,54,8),Color("704739"))
	for x in [166,198]: draw_rect(Rect2(x,534,6,32),Color("704739"))
	draw_rect(Rect2(171,511,20,15),Color("744432"))
	draw_rect(Rect2(173,513,16,10),Color("fffada"))
	for i in 6:
		var age := fposmod(t*.8+i*.16,1.0)
		draw_circle(Vector2(181+7*sin(age*7),508-age*37),4,Color(Color.WHITE,1-age))
	_gate()

func _gate() -> void:
	var panel := latch.wall.get_child(0) as CollisionShape2D
	var box := panel.global_transform*panel.shape.get_rect()
	var lintel := latch.lintel.get_child(0) as CollisionShape2D
	var frame := lintel.global_transform*lintel.shape.get_rect()
	draw_rect(frame,INK)
	for i in 5:
		var y := 5+i*46
		draw_rect(Rect2(7,y,39,40),IRON)
		draw_line(Vector2(11,y+5),Vector2(43,y+36),INK,6,true)
		draw_line(Vector2(11,y+2),Vector2(43,y+33),COPPER,2,true)
	_brass(Vector2(28,217),18)
	draw_rect(Rect2(0,frame.end.y,frame.size.x,116),HOT)
	if latch.wall.collision_layer:
		draw_rect(box,IRON)
		for i in 5: draw_rect(Rect2(i*11,box.position.y,4,box.size.y),INK)
		draw_rect(Rect2(0,box.end.y-15,box.size.x,15),INK)
		draw_rect(Rect2(0,frame.end.y-latch.arch.lift,frame.size.x,latch.arch.lift),INK)
	draw_rect(Rect2(0,frame.end.y-12,frame.size.x+8,12),COPPER)
	var grip := latch.latch+Vector2(-10,12)*latch.arch.lever
	draw_line(Vector2(frame.end.x,365),grip,INK,10,true)
	draw_circle(grip,13,HOT)
	draw_circle(grip,10,Color("d63121"))
	draw_circle(grip-Vector2(2,3),4,Color("ff9165"))

func _field(t: float) -> void:
	for x in range(413,1334,6):
		var root := Vector2(x,1200)
		var h := (42-31*smoothstep(560,1230,x))*(.68+.32*sin(x*7))
		var bend := 1.0-smoothstep(16,58,root.distance_to(player.position))
		var tip := root+Vector2(h*(.67+.24*sin(x*.037-4*t)+bend*.5),-h*(1-bend*.82))
		draw_colored_polygon([root-Vector2(8,0),tip,root+Vector2(5,0)],Color("508462"))
		draw_line(tip,tip+Vector2(7,-3),GOLD,3.5,true)

func _banks() -> void:
	for key in rocks: draw_colored_polygon(rocks[key],INK)
	_cliffs()
	_quay()
	for key in ["bank","step","east_bank","threshold"]:
		var line: PackedVector2Array = rocks[key]
		var a := line[0]
		var b := line[1]
		draw_line(a+Vector2(0,11),b+Vector2(0,11),Color("63845e") if key=="bank" else IRON,13)
		draw_line(a+Vector2(0,2),b+Vector2(0,2),GOLD,3)

func _decks() -> void:
	for key in planks:
		var area: Rect2 = planks[key]
		draw_rect(area,INK)
		draw_rect(area.grow(-4),Color("68a06c") if key in ["low_lip","high_lip","south_sill"] else IRON)
		draw_rect(Rect2(area.position,Vector2(area.size.x,2)),GOLD)
	var plate := Rect2(feed.plate.position-feed.plate.plate_size*.5,feed.plate.plate_size)
	draw_rect(plate,INK)
	draw_rect(plate.grow(-3),Color("81513c") if feed.elapsed>=0 else COPPER)
	draw_rect(Rect2(plate.position,Vector2(plate.size.x,3)),HOT if feed.elapsed<0 else GOLD)

func _board(pos: Vector2, size: Vector2) -> void:
	var box := Rect2(pos-size*.5,size)
	var pivot := pos+Vector2(0,17)
	draw_colored_polygon([box.position,box.position+Vector2(size.x,0),pivot+Vector2(57,5),pivot-Vector2(57,-5)],INK)
	draw_rect(box.grow(-2),COPPER)
	draw_rect(Rect2(box.position+Vector2(2,2),Vector2(size.x-4,3)),GOLD)
	_brass(pivot,12)

func _smoke(t: float) -> void:
	for at: Vector2 in [Vector2(1410,185),Vector2(1575,260)]:
		for j in 11:
			var f := fposmod(t*.21+j/11.0,1)
			var p := at+Vector2(208*f*f+sin(f*9+t)*f*7,-74*(1-exp(-4*f)))
			draw_set_transform(p,.08,Vector2(1.0+f*1.8,1))
			draw_circle(Vector2.ZERO,10+16*f,Color(Color("fffbe2"),.42*(1-f)),true,-1,true)
		draw_set_transform(Vector2.ZERO)

# One ear follows each pin. Unwrap the measured phase around the bottom so
# an ear can approach it, ride over the crown, then leave on a tangent.
func _flight(age: float) -> Vector2:
	var origin := drive.position+Vector2(0,17)
	var bottom := origin+Vector2(0,drive.radius+8)
	if age<0:
		var f := clampf(1+age,0,1)
		return Vector2(700,1170).bezier_interpolate(Vector2(790,1158),Vector2(1010,1132),bottom,f)
	var detach := 9.85
	var v := Vector2.DOWN.rotated(minf(age,detach)*TAU/drive.period)
	var pos := origin+v*(drive.radius+8)
	if age<=detach: return pos
	return pos.bezier_interpolate(Vector2(1292,196),Vector2(1480,233),Vector2(1521,391),clampf((age-detach)/(10+Sound.DROP-.12-detach),0,1))

func _ears(t: float) -> void:
	for board in drive.carriers:
		var phase := Vector2.DOWN.angle_to(board.position-drive.position)
		var age := fposmod(phase*drive.period/TAU+1,drive.period)-1
		if age>10+Sound.DROP+.30: continue
		for j in range(2,-1,-1):
			var delay := .12+j*.085
			var u := age-delay
			if u>10+Sound.DROP-.12: continue
			var p := _flight(u)
			var n := (_flight(u+.02)-p).normalized()
			var size := (.95-j*.23)*smoothstep(-1,-.65,u)
			if size<.01: continue
			var tail := p+n.orthogonal()*(j-1)*5
			draw_set_transform(tail,n.angle()+.28*sin(8*t+j),Vector2.ONE*size)
			_poly([-22,2,-6,-7,6,-8,20,-1,7,5,-7,7],Color("ad6329"))
			_poly([-18,2,0,-7,13,-3,18,0,1,4],Color("ffbf38"))
			draw_line(Vector2(-17,2),Vector2(17,-1),HOT,2,true)
		draw_set_transform(Vector2.ZERO)

func _bracing() -> void:
	# Open spandrels keep the underside legible when jumping up from below.
	for side in [-1,1]:
		var start := Vector2(892,695)
		var end := Vector2(644 if side==-1 else 1166,599)
		draw_line(start,end,IRON,10,true)
		for i in range(1,5):
			var pin := start.lerp(end,.2*i)
			draw_line(pin,Vector2(pin.x,597),IRON,6)
			draw_circle(pin,5,INK)
			draw_circle(pin,2.5,GOLD)
		draw_line(start-Vector2(0,4),end-Vector2(0,4),Color("d69759"),2,true)
	var center := Vector2(892,623)
	_brass(center,37)
	for i in 12:
		var p := center+Vector2.from_angle(i*PI/6+drive.motion_clock*TAU/drive.period)*59
		draw_circle(p,4,IRON)
		draw_circle(p,2,HOT)

func _quay() -> void:
	# Iron box girder. The overhang and its braces stay behind the player.
	_poly([1450,787,1554,783,1554,869,1468,815],Color("305463"))
	_poly([1480,796,1546,796,1546,849,1492,811],Color("87a199"))
	draw_line(Vector2(1468,810),Vector2(1550,862),COPPER,3,true)
	for x in range(1551,1900,58):
		draw_rect(Rect2(x,791,55,43),IRON)
		draw_rect(Rect2(x+4,798,48,35),Color("254454"))
		draw_rect(Rect2(x+4,798,48,5),COPPER)
		for i in 3:
			draw_rect(Rect2(x+12+12*i,808,5,17),Color("b37348"))
		draw_line(Vector2(x+5,868),Vector2(x+52,928),Color("284656"),6)
		draw_line(Vector2(x+47,855),Vector2(x,922),Color("294958"),8)
	for y in [839,849]:
		draw_rect(Rect2(1550,y,350,7),Color("835442"))
		draw_rect(Rect2(1550,y,350,2),Color("d69156"))
	for x in [1552,1660,1768,1876]:
		draw_rect(Rect2(x,835,18,145),Color("274556"))
		draw_rect(Rect2(x,835,18,30),IRON)
		_brass(Vector2(x+9,844),6)
		_brass(Vector2(x+9,857),6)
	# The bright street extends to the very edge under a heavy lintel.
	draw_rect(Rect2(1725,541,175,30),IRON)
	for j in 4:
		var x := 1738+j*42
		draw_rect(Rect2(x,332,22,209),Color("284856"))
		draw_line(Vector2(x+2,361),Vector2(x+2,537),Color("496566"),3)
		for y in [389,518]:
			draw_rect(Rect2(x-4,y,29,9),IRON)
			draw_rect(Rect2(x-4,y,29,2),Color("b27c51"))
	for i in 6:
		var x := 1733+i*29
		draw_rect(Rect2(x,543,19,18),INK)
		draw_line(Vector2(x,561),Vector2(x+19,543),Color("ae6946"),4,true)
	draw_line(Vector2(1725,571),Vector2(1900,571),COPPER,4)
	for y in [949,1028]: draw_rect(Rect2(1478,y,73,6),COPPER)
	for x in [1349,1413,1477,1541]:
		_brass(Vector2(x,1169),6)
		if x<1541:
			draw_rect(Rect2(x+7,1164,50,12),IRON)
			draw_rect(Rect2(x+7,1164,50,3),Color("b47149"))

func _cliffs() -> void:
	for base: Vector2 in [Vector2(0,373),Vector2(0,550),Vector2(0,735),Vector2(0,924),Vector2(0,1109),Vector2(0,1291),Vector2(0,1473)]:
		draw_set_transform(base)
		_poly([31,4,149,40,128,98,145,138,123,172,34,119],Color("274854"))
		_poly([84,39,149,40,128,98,123,69],Color("38605e"))
		_poly([62,128,133,137,116,158],Color("32515a"))
		draw_set_transform(Vector2.ZERO)
	for i in 12:
		var x := 550+86*i
		var h := 112+42*sin(i*4.28)
		draw_set_transform(Vector2(x,1200))
		_poly([0,12,87,13,81,h*.57,60,h*.44,20,h,3,h*.96],Color("254555"))
		_poly([0,7,86,7,81,h*.33,52,h*.29,42,h*.52,12,h*.64],Color("345858"))
		_poly([0,8,87,8,78,34,52,25,24,45,3,30],Color("476f5b"))
		draw_set_transform(Vector2.ZERO)
	for shelf in ["south_sill","low_lip","high_lip","tea","eave"]:
		var box: Rect2 = planks[shelf]
		var left: bool = shelf in ["low_lip","tea","eave"]
		var x := box.position.x if left else box.end.x
		var sign_x := 1 if left else -1
		var footing := Vector2(x,box.end.y)
		var depth := 18 if shelf=="eave" else 51 if shelf=="tea" else 36
		var tip := footing+Vector2(sign_x*(box.size.x-12),0)
		draw_colored_polygon([footing,tip,footing.lerp(tip,.53)+Vector2(0,13),footing+Vector2(0,depth)],IRON)
		draw_line(footing+Vector2(0,depth),tip,Color("53716d"),4,true)
		if shelf in ["low_lip","high_lip","south_sill"]:
			for i in range(1,16):
				var root := footing.lerp(tip,i*.06)-Vector2(0,box.size.y)
				var h := 7+(i*17)%23
				draw_colored_polygon([root-Vector2(9,0),root+Vector2(11,-h),root+Vector2(6,0)],Color("628e62"))
				if i%3==0: draw_line(root+Vector2(10,-h),root+Vector2(16,-h-4),GOLD,4,true)

func _transfer() -> void:
	# The player on the bridge cannot yet see the unloading bay. Follow
	# the accepted load across the deck, then down the sloping chain.
	for x in range(810,1190,21):
		var pos := Vector2(x,594)
		var heat := 0.0
		if feed.elapsed>=0 and not feed.arrived:
			heat = 1.0-smoothstep(28,128,absf(feed.center.x-x-45))
		draw_circle(pos,4,INK)
		draw_circle(pos,2.8,COPPER.lerp(HOT,heat))
		if heat>0:
			draw_circle(pos,11,Color(GOLD,.4*heat))
			draw_line(pos-Vector2(8,0),pos+Vector2(8,0),Color(HOT,heat),4)
	if feed.elapsed<0 or feed.arrived: return
	var origin: Vector2 = Feed.STOPS[1]
	for j in 11:
		var p: Vector2 = origin.lerp(Feed.STOPS[2],j*.1)+Vector2(0,25)
		var heat := 1.0-smoothstep(36,266,absf(feed.center.x-p.x))
		if heat>0:
			draw_circle(p,14,Color(GOLD,.36*heat))
			draw_line(p-Vector2(9,4),p+Vector2(9,4),Color(HOT,heat),5,true)

func _scatter(center: Vector2, hit: float, strength: float) -> void:
	if hit<0: return
	var age := drive.motion_clock-hit
	if age>.79: return
	var alpha := 1.0-smoothstep(.31,.79,age)
	for i in 15:
		var vel := Vector2(-440+(i*79)%530,-363-(i*71)%303)*strength
		var q := center+age*vel+Vector2.DOWN*age*age*690
		var tip := Vector2.from_angle(i*1.7+age*9)*12
		draw_line(q-tip,q+tip,Color(COPPER,alpha),5,true)
		draw_line(q-tip,q+tip,Color(HOT,alpha),2.5,true)

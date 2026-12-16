extends Node2D
## Everything is driven by the actual dock, deck and landing states.
var room
var time := 0.0
const INK := Color("253246")
const WOOD := Color("87513d")
const GOLD := Color("ffb23c")
const STRAW := Color("ffde79")
const CREAM := Color("fff5bd")
const MINT := Color("99fdec")
const BLUE := Color("20a8af")
const RED := Color("f45a35")
const PLUME := Color("f57639")
const RUSSET := Color("ba4831")

func setup(host) -> void:
	room = host
	z_index = 7

func _shape(points: PackedVector2Array, tint: Color, line := 2.0) -> void:
	draw_colored_polygon(points,tint)
	if line > 0:
		points.append(points[0])
		draw_polyline(points,INK,line,true)

func _oval(at: Vector2, size: Vector2, tint: Color, line := 2.0) -> void:
	var points := PackedVector2Array()
	for i in 20:
		points.append(at+size*Vector2.from_angle(i*TAU/20))
	_shape(points,tint,line)

func _draw() -> void:
	time = room.tick / 60.0
	var f = room.ferry
	var middle := Vector2(f.deck.get_center().x, f.deck.position.y)
	var perch := Vector2(f.nest.end.x - 55, f.nest.position.y - 9)
	_roost(f.nest,perch)
	_basket(f.deck,middle,f.phase == "bound")
	_family(middle,perch)
	draw_set_transform(Vector2.ZERO)

func _basket(deck: Rect2, mid: Vector2, bound: bool) -> void:
	var width := deck.size.x*0.5
	for d in [-1,1]:
		var s: Dictionary = room.mechanism.bells.L if d < 0 else room.mechanism.bells.R
		var tone := BLUE if d < 0 else RED
		var opening := smoothstep(0.0,room.mechanism.HOIST,s.hoist)
		var edge := mid + Vector2((30 if bound else width-6)*d,7)
		var rect: Rect2 = s.board.rect
		var axle := Vector2(rect.get_center().x + d*32,rect.position.y-7)
		if opening < 1:
			var end := edge.lerp(axle,opening)
			draw_line(axle,end,INK,7,true)
			draw_line(axle,end,tone,4,true)
			for i in 4:
				var p := end.lerp(axle,i*0.21)
				draw_line(p,p.lerp(axle,0.09),CREAM,3,true)
		# Cloth fans away from the rim. The furled side stays tied down.
		draw_set_transform(edge,0,Vector2(d,1))
		var lift := sin(time*4)*3.0*opening
		var a := Vector2(0,0)
		var b := Vector2(17,-26).lerp(Vector2(28,-60+lift),opening)
		var c := Vector2(6,-25).lerp(Vector2(-8,-41+lift),opening)
		var tip := b + Vector2(3,-6*opening)
		draw_line(a,tip,INK,5,true)
		draw_line(a,tip,STRAW,2,true)
		_shape([a,b,c],CREAM)
		_shape([a.lerp(b,0.68),b,c,c.lerp(a,0.32)],tone,0)
		draw_line(c.lerp(a,0.24),a.lerp(b,0.76),CREAM,2,true)
		draw_circle(tip,3.5,INK,true,-1,true)
		draw_circle(tip,2.0,GOLD,true,-1,true)
		draw_set_transform(Vector2.ZERO)
	# A round wicker bowl has no walkable lip while the deck is locked.
	draw_set_transform(mid)
	_shape([Vector2(-36,4),Vector2(-24,28),Vector2(0,34),Vector2(24,28),Vector2(36,4)],WOOD,3)
	for i in 3:
		var half := 29-i*3
		var a := Vector2(-half,10+i*7)
		var b := Vector2(half,10+i*7)
		draw_polyline([a,Vector2(0,a.y+5),b],GOLD if i == 0 else Color("c67c42"),3,true)
	for d in [-1,1]:
		var a := Vector2(d*21,8)
		draw_line(a,a+Vector2(-d*8,20),CREAM,3,true)
		if bound:
			var p := Vector2(d*33,6)
			draw_circle(p,9,INK,true,-1,true)
			draw_circle(p,6,BLUE if d < 0 else RED,true,-1,true)
	if bound:
		_oval(Vector2.ZERO,Vector2(36,10),Color("ae6233"),3)
	else:
		for d in [-1,1]:
			draw_line(Vector2(16*d,24),Vector2(d*(width-7),6),INK,6,true)
			draw_line(Vector2(16*d,24),Vector2(d*(width-7),6),GOLD,3,true)
		draw_rect(Rect2(-width,0,deck.size.x,deck.size.y),INK)
		draw_rect(Rect2(-width+2,2,deck.size.x-4,deck.size.y-4),Color("326374"))
		draw_line(Vector2(-width,2),Vector2(width,2),MINT,4)
		for i in range(6,int(deck.size.x),18):
			var p := Vector2(i-width,5)
			draw_line(p,p+Vector2(-4,5),GOLD,3,true)
	draw_set_transform(Vector2.ZERO)

func _roost(deck: Rect2, at: Vector2) -> void:
	# Nest shelf lashed to the tower, with a clear landing on the near end.
	for side in [0,1]:
		var pin := Vector2(1427,deck.position.y+106+side*51)
		var end := Vector2(deck.position.x+17+side*149,deck.position.y+6)
		draw_line(pin,end,Color("47666b8c"),7,true)
		draw_line(pin,end,Color("dec48680"),2,true)
	draw_rect(deck,INK)
	draw_rect(deck.grow(-2),Color("326374"))
	draw_rect(Rect2(deck.position,Vector2(deck.size.x,4)),MINT)
	for i in range(7,int(deck.size.x),19):
		var p := deck.position + Vector2(i,4)
		draw_line(p,p+Vector2(5,5),INK,3,true)
	draw_set_transform(at)
	_shape([Vector2(-52,-14),Vector2(-17,-5),Vector2(27,-8),Vector2(53,-17),
		Vector2(40,3),Vector2(24,9),Vector2(-26,9),Vector2(-44,4)],WOOD)
	for i in 3:
		var y := -12+i*5
		var x := 52-i*6
		draw_polyline([Vector2(-x,y),Vector2(-13,y+9),Vector2(x,y-2)],STRAW if i == 1 else Color("d99442"),3,true)
	for d in [-1,1]:
		for i in 3:
			var foot := Vector2(d*(29+4*i),4-i*4)
			var tip := foot+Vector2(d*(21-i*6),-12-i*5)
			draw_line(foot,tip,WOOD,4,true)
			draw_line(foot,tip,STRAW,2,true)
			if i == 1:
				_shape([tip,tip+Vector2(d*3,-9),tip+Vector2(d*17,-10),tip+Vector2(d*11,-2)],Color("97c457"),1.5)
			var straw := Vector2((i*13-16)*d,5)
			draw_line(straw,straw+Vector2(d*23,-8-i*5),WOOD,4,true)
			draw_line(straw,straw+Vector2(d*23,-8-i*5),STRAW,2,true)
	draw_set_transform(Vector2.ZERO)

func _family(mid: Vector2, perch: Vector2) -> void:
	var f = room.ferry
	var chick := mid + (Vector2.ZERO if f.phase == "bound" else Vector2(-45,-3))
	var parent := perch + Vector2(20,0)
	var child := perch - Vector2(16,0)
	if f.saved:
		var t := smoothstep(0.0,1.25,f.age) if f.phase == "joining" else 1.0
		var lift := sin(t*PI)
		var welcome := parent.lerp(chick,0.18*lift) - Vector2(0,78*lift)
		var jump := chick.lerp(child,t) - Vector2(0,134*lift)
		var settle := smoothstep(0.85,1.0,t)
		_bird(welcome,-1,1.21,lift,0.23*settle,settle > 0.5)
		_bird(jump,1,0.9,lift,-0.13*settle,settle > 0.5)
		if settle > 0:
			draw_set_transform(perch+Vector2(0,-62+sin(time*3)*3),0,Vector2.ONE*settle)
			_shape([Vector2(0,7),Vector2(-9,-1),Vector2(-9,-6),Vector2(-5,-9),
				Vector2(0,-5),Vector2(5,-9),Vector2(9,-6),Vector2(9,-1)],Color("f64c4b"),1.6)
		return
	# A short failed flight is answered from above. On the way up the
	# adult draws ahead of the passenger and returns to the empty roost.
	var cycle := fposmod(time,5.2)
	var hop := sin(PI*clampf((cycle-0.36)/0.85,0,1))
	if f.phase == "bound" or f.phase == "ready":
		for bell in room.mechanism.bells.values():
			hop = maxf(hop,sin(PI*bell.hoist/room.mechanism.HOIST))
	var climb := 1.0-smoothstep(710,1220,mid.y)
	var visit := smoothstep(1.7,3.25,cycle)-smoothstep(3.9,5.2,cycle)
	var approach := maxf(climb,visit)
	var guest := mid + Vector2(54+sin(time*2)*14,-91+sin(time*4)*9)
	var turn := guest.lerp(Vector2(mid.x,perch.y-39),minf(1,approach*1.45))
	turn = turn.lerp(parent,smoothstep(0.69,1.0,approach))
	var flap := 1.0-smoothstep(0.92,1.0,approach)
	_bird(turn,-1,1.21,flap,0.18,false)
	_bird(chick-Vector2(0,hop*30),1,0.92,hop,-0.35-0.23*hop,false)

func _bird(feet: Vector2, facing: int, size: float, flying: float, angle: float, resting: bool) -> void:
	var scale_bird := Vector2(facing,1)*size
	var center := feet-Vector2(0,(17+sin(time*5)*0.8)*size)
	var adult := size > 1.0
	var wing := sin(time*(18 if adult else 26))*flying
	draw_set_transform(center,angle*facing,scale_bird)
	for i in 2:
		var toe := Vector2(-5+i*10,16)
		draw_line(toe-Vector2(1,6),toe+Vector2(3,0),INK,4,true)
		draw_line(toe,toe+Vector2(5,0),GOLD,2.6,true)
	var tail := Vector2(-31 if adult else -22,-8+5*wing)
	_shape([Vector2(-9,-2),tail,tail+Vector2(6,8),tail+Vector2(0,10),Vector2(-10,10)],RUSSET)
	_oval(Vector2(-2,0),Vector2(17,15),PLUME)
	_oval(Vector2(3,3),Vector2(11,10),CREAM,0)
	_shape([Vector2(-5,-14),Vector2(-12,-27),Vector2(-2,-23),Vector2(-2,-30),
		Vector2(6,-21),Vector2(8,-14)],RED)
	_oval(Vector2(5,-8),Vector2(14,13),STRAW)
	_oval(Vector2(8,-5),Vector2(9,9),CREAM,0)
	_shape([Vector2(17,-9),Vector2(27,-5),Vector2(17,-2)],GOLD,1.7)
	draw_circle(Vector2(4,-2),3,PLUME,true,-1,true)
	if resting:
		draw_arc(Vector2(10,-8),3,PI,TAU,9,INK,1.9,true)
	else:
		draw_circle(Vector2(10,-10),3.5,INK,true,-1,true)
		draw_circle(Vector2(11,-11),1.2,Color.WHITE,true,-1,true)
	draw_set_transform(center+Vector2(-3*facing,1)*size,(angle+0.4*flying+wing*0.87)*facing,scale_bird)
	var reach := 19+flying*(15 if adult else 4)
	_shape([Vector2(0,-3),Vector2(-8,-8),Vector2(-reach,-7),Vector2(-reach+4,-1),
		Vector2(-reach+1,0),Vector2(-reach+9,7),Vector2(-6,7),Vector2(-1,4)],PLUME)
	draw_line(Vector2(-reach+4,-5),Vector2(-8,-5),STRAW,3,true)
	draw_set_transform(Vector2.ZERO)

extends "vista.gd"
## The flanks of the stone spine face different levels of the same stepped
## paddies. The sun clears the rim as the foreground retreats beneath the climb.
func landscape() -> void:
	sky(Vector2(550,625),Vector2(.5,.50),1.03)
	mill(843,1135,.45,.62,Vector2(.17,.3))
	field(0,Vector2(-718,867),Vector2(.96,1.16))
	mill(210,1430,.39,.56,Vector2(.18,.23))
	field(1,Vector2(-883,1160),Vector2(1.03,1.18))
	mill(1175,1490,.23,.61,Vector2(.14,.18))
	field(2,Vector2(-459,1397),Vector2(.92,1.16))
	field(3,Vector2(-210,1685),Vector2(.83,1.19))
	field(4,Vector2(-930,2132),Vector2(.94,1.32))
	wash(Rect2(-20,1480,1450,1412),Color("40678a00"),Color("3e818eae"))
	rays(sun,1570,.091)
	_terraces()
	_low_sunlight()
	for door in g.sides: _post(door)
	streamers(Vector2(145,465),Vector2(714,127),112,70)
	streamers(Vector2(730,835),Vector2(1212,671),108,65)
	streamers(Vector2(143,1461),Vector2(705,1396),92,63)
	streamers(Vector2(396,2312),Vector2(736,2203),102,42)

# The last pink bank across the canal catches the west opening. Its light
# falls across the near paddy and dies before the first climb.
func _low_sunlight() -> void:
	if not view.intersects(Rect2(0,1890,720,580)): return
	place(74,2159,.19)
	draw_texture_rect(halo,Rect2(-710,-252,1420,504),false,Color("ff90a274"))
	draw_texture_rect(halo,Rect2(-423,-74,1040,230),false,Color("ffb7a74a"))
	draw_texture_rect(halo,Rect2(-356,-33,820,111),false,Color("ffd9bb43"))
	reset()

func _terraces() -> void:
	var drift := travel*Vector2(.09,.142)
	# Cull whole bank segments with enough overhang for the longest ripple.
	var start := maxi(0,floori((view.position.x+162-drift.x-36)/21.))
	var stop := mini(84,ceili((view.end.x+162-drift.x+36)/21.)+1)
	if stop-start<2: return
	for j in 8:
		var y := 1444+j*153+drift.y
		if y<view.position.y-247 or y>view.end.y+94: continue
		var points := PackedVector2Array()
		var opacity := .14+.022*j
		var ridge := Color(Color("2c5269"),opacity)
		var light := Color(Color("ffcd94"),opacity+.14)
		for i in range(start,stop):
			var x := i*21-162+drift.x
			var a := Vector2(x,y+46*sin(x*.006+j*1.3)+36*cos(x*.009-j*.57))
			if i>start:
				var b := points[-1]
				var d := Vector2(0,98)
				var blank := Color(ridge,0)
				draw_polygon([b,a,a+d,b+d],[ridge,ridge,blank,blank])
				var ledge := Vector2(0,33+12*sin(i*.1+j))
				var foam := Color(Color("9ad8c3"),opacity+.02)
				draw_polygon([b-ledge,a-ledge,a,b],[blank,blank,foam,foam])
				# Pale ripples sit a little behind the curved bank.
				if i%5==1:
					var q := b-Vector2(0,16+6*sin(i))
					slash(q,q+Vector2(16+12*cos(i*1.9+clock),0),1,light)
				if i%3==1:
					var q := b.lerp(a,.54)
					var f := Wind.field(q.x,q.y,clock)
					beam(q,q-Vector2(4+7*f,6+12*f),1.2,Color("31567266"))
			points.append(a)
		line(points,ridge,7)
		line(points,light,1.8)

func _post(door: Array) -> void:
	var base := Vector2(door[1],door[5])
	if not view.grow(172).has_point(base): return
	var side := -float(door[2])
	draw_set_transform(base,0,Vector2(side,1))
	box(0,-151,10,151,DEEP)
	box(2,-151,6,151,TIDE)
	box(8,-151,2,151,GOLD)
	l(Vector2(6,-119),Vector2(33,-146),DEEP,8)
	l(Vector2(7,-122),Vector2(33,-148),GOLD,2)
	box(0,-151,68,9,DEEP)
	box(0,-150,68,2.3,EDGE)
	for y in [-151,-124,-22,-9]:
		box(0,y,13,6,DEEP)
		box(0,y,12,2,GOLD)
		dot(Vector2(7,y+2),1.5,EDGE)
	reset()
	for j in 2:
		var a := base+Vector2((41+j*16)*side,-143)
		place(a.x,a.y,.17+.094*sin(clock*3+j+base.y))
		var h := 31-j*14
		l(Vector2.ZERO,Vector2(0,h),DEEP,1.35)
		sprite("props/meadow",Rect2(37,37,475,475),Rect2(-9,h-2,18,18))
		dot(Vector2(0,h+15),1.9,GOLD)
		slash(Vector2(0,h+17),Vector2(-8+4*sin(clock*4+j),h+36),2.4,"c95a42")
		reset()

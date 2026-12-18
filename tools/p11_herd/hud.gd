extends Node2D
# A narrow brass buckle with five enamel hearts and one cut crystal.
const INK := Color("172e3a")
const BRASS := Color("dfaa59")
const GOLD := Color("ffec60")
const HEART := ["  xx  xx "," xxxxxxxx"," xxxxxxxx","  xxxxxx ","   xxxx  ","    xx   "]
var room
var pulse := -100

func _process(_dt):
	for e in room.events:
		if e.kind in ["crystal","hurt"]: pulse = room.tick
	queue_redraw()

func _draw():
	var shine := clampf(1 - (room.tick-pulse)/18.0,0,1)
	draw_rect(Rect2(15,15,96,23),INK)
	draw_rect(Rect2(16,16,94,21),BRASS)
	draw_rect(Rect2(17,17,92,19),INK)
	for i in 5:
		var base := Vector2(19+16*i,20)
		var full: bool = room.hp > i
		var enamel := Color("ff7860") if full else Color("47565a")
		if i == room.hp: enamel = enamel.lerp(Color.WHITE,shine)
		for y in HEART.size():
			for x in HEART[y].length():
				if HEART[y][x] == "x":
					draw_rect(Rect2(base+Vector2(floorf(x*1.5),y*2),Vector2(2,2)),enamel)
		if full: draw_rect(Rect2(base+Vector2(3,2),Vector2(3,2)),Color("ffe8b4"))
	var face := Vector2(110,26)
	draw_circle(face,15,INK)
	draw_circle(face,13,BRASS)
	draw_circle(face,11,INK)
	draw_set_transform(face,0,Vector2.ONE*(1+.25*shine))
	draw_colored_polygon(PackedVector2Array([Vector2(0,-9),Vector2(7,0),Vector2(0,9),Vector2(-7,0)]),
		Color("ffb321") if room.crystal else Color("627073"))
	if room.crystal:
		draw_colored_polygon(PackedVector2Array([Vector2(0,-9),Vector2(2,0),Vector2(0,9),Vector2(-7,0)]),GOLD)
		draw_rect(Rect2(-3,-4,3,3),Color.WHITE)

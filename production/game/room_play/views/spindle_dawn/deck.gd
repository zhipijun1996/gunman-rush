extends "brass.gd"
## The sill is fixed to the horizontal carrier. The rotating pin sits below it.
var size: Vector2
var bearing := Node2D.new()

func _ready() -> void:
	bearing.position = HINGE
	bearing.draw.connect(_keyways)
	add_child(bearing)

func follow(board: WorldMovingPlatform, center: Vector2) -> void:
	position = board.position
	bearing.rotation = (position-center).angle()
	bearing.modulate = Color.WHITE if board.carries_player() else Color("eed5ac")

func _keyways() -> void:
	# The brass keys turn against the horizontal body of the tray.
	for j in 3:
		var n := Vector2.from_angle(TAU*j/3.)
		bearing.draw_line(n*6.7,n*10.7,Color(INK),3.3,true)
		bearing.draw_line(n*7.2,n*10.4,Color(SUN),1.8,true)

func _draw() -> void:
	var w := size.x*.5
	var y := -size.y*.5
	rng.seed = 46207
	# The two open ribs read from below, even when the tread is against the sky.
	for s: int in [-1,1]:
		draw_set_transform(Vector2.ZERO,0,Vector2(s,1))
		shape([0,3,81,3,67,14,38,25,6,29],INK)
		shape([11,9,65,7,54,12,33,20,14,24],STEEL)
		shape([15,13,52,10,36,16,18,19],"147371")
		shape([22,9,69,7,58,10,25,12],"62a591")
		shape([7,23,21,22,66,10,41,21,24,25,10,27],BRONZE)
		l(Vector2(25,23),Vector2(67,11),BRASS,2.)
		l(Vector2(37,21),Vector2(56,15),SUN,1.)
		shape([12,7,24,7,35,18,28,21],INK)
		l(Vector2(22,9),Vector2(31,18),COPPER,2.)
		dot(Vector2(45,13),2.,INK)
		dot(Vector2(45,12.5),1.12,SUN)
	reset()
	box(-w,y,2*w,size.y,INK)
	wash(-w+2,y+2,2*w-4,size.y-4,"efac64","834039")
	box(-w+1,y+1,2*w-2,2.,SUN)
	box(-w+2,y+3,2*w-4,.9,"ffcb67")
	for i in range(-5,6):
		var x := i*14
		l(Vector2(x,y+1.2),Vector2(x-.8,y+10),BRONZE,1.6)
		l(Vector2(x+1.4,y+3),Vector2(x+.7,y+7),BRASS,1.)
		slash(Vector2(x+2,y+r(4,7)),Vector2(x+r(6,13),y+6),.58,"fbd37c98")
	for s: int in [-1,1]:
		var x := (w-7)*s
		box(x-6,y,12,12,INK)
		wash(x-4,y+1,8,9,JADE,STEEL)
		box(x-4,y+1,8,2,BRASS)
		pin(Vector2(x,y+6.2),4.3)
	for x in [-59,56]:
		wash(x,y+1,4,10,"ffdc8a","7c4636")
		box(x,y+2,1.,9,INK)
	var a := HINGE
	dot(a,16,INK)
	ring(a,12.5,COPPER,2.7)
	arc(a,13,3.52,5.52,MILK,1.65)
	dot(a,10,JADE)
	dot(a,7.8,INK)
	pin(a,6.2)
	# The broadest reflection is on the contact plane.
	slash(Vector2(-49,y+1.4),Vector2(-6,y+1.4),1.,MILK)
	slash(Vector2(16,y+1.5),Vector2(53,y+1.5),1.,MILK)

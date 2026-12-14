extends Node2D
## Draw in doorway space. Positive X points into the room, zero is the seam.
const WIDTH := 54
const CLEAR := 116
const INK := Color("17171f")
const SHADOW := Color("362733")
const WOOD := Color("724230")
const BRASS := Color("ae6938")
const GOLD := Color("ecb95e")
const LIGHT := Color("fff0aa")
var forest := false
var handle := false
var height := 0
var lift := 0
var lever := 0.0

func box(x:int,y:int,w:int,h:int,c:Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func stud(x:int,y:int,r:int,c:Color) -> void:
	for i in range(-r,r+1):
		var half := roundi(sqrt(r*r-i*i))
		box(x-half,y+i,2*half+1,1,c)

func strap(x:int,y:int,w:int) -> void:
	box(x,y,w,10,INK)
	box(x+1,y+1,w-2,7,BRASS)
	box(x+2,y+1,w-4,1,GOLD)
	box(x+1,y+5,w-2,3,WOOD)
	for i in range(x+5,x+w-2,12):
		stud(i,y+5,2,SHADOW)
		box(i-1,y+3,2,2,LIGHT)

func wheel(x:int,y:int) -> void:
	stud(x,y,21,INK)
	stud(x,y,19,WOOD)
	stud(x,y,17,GOLD)
	stud(x,y,16,BRASS)
	stud(x,y,13,SHADOW)
	for i in 8:
		var axis := Vector2.from_angle(i*PI/4+lift/17.0)
		for j in range(4,19):
			var p := Vector2i((axis*j).round())
			box(x+p.x-1,y+p.y-1,3,3,GOLD if j>15 else BRASS)
	stud(x,y,7,INK)
	stud(x,y,5,GOLD)
	stud(x,y,3,WOOD)
	box(x-2,y-3,3,2,LIGHT)

func draw_arch() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 372
	var stones := [Color("444349"),Color("5e5753"),Color("72685c"),Color("a39474")] if forest else [Color("52373a"),Color("73493f"),Color("925e45"),Color("c98d5d")]
	box(-4,-height,WIDTH+4,height-CLEAR,INK)
	for y in range(-CLEAR-18,-height,-18):
		var split := rng.randi_range(16,42)
		for span: Vector2i in [Vector2i(0,split),Vector2i(split+1,WIDTH-split-2)]:
			var x := span.x
			var w := span.y
			box(x,y,w,16,stones[0])
			box(x,y,w,13,stones[rng.randi_range(1,2)])
			box(x,y,w-1,2,stones[3])
			box(x+w-2,y+2,2,10,stones[3])
			for i in 8:
				box(rng.randi_range(x,x+w-4),y+rng.randi_range(2,13),3,2,stones[rng.randi_range(0,2)])
		if (y+CLEAR+18)%90==0:
			box(0,y,WIDTH+4,9,INK)
			box(0,y+1,WIDTH+3,5,stones[1])
			box(0,y+1,WIDTH+2,2,stones[3])
	# The narrow bronze guide continues up the masonry above the winding drum.
	box(6,-height,16,height-CLEAR,INK)
	box(8,-height,11,height-CLEAR,WOOD)
	box(16,-height,2,height-CLEAR,BRASS)
	for y in range(-CLEAR-48,-height,-28): strap(4,y,20)
	for step in 5:
		box(0,-CLEAR-24+step*5,73-step*4,5,INK)
		box(0,-CLEAR-24+step*5,71-step*4,2,BRASS if step%2==0 else WOOD)
	strap(-3,-CLEAR-30,77)
	wheel(31,-CLEAR-38)
	if forest:
		for start in [26,43,53,64]:
			var length := rng.randi_range(17,55)
			for j in range(length):
				var x:int = start+roundi(3*sin(j*.19))
				var y:int = -CLEAR-30+j
				box(x,y,1,2,Color("354228"))
				if j%6==0:
					var side := 1 if j%12==0 else -1
					box(x+side*2-3,y,7,4,Color("354228"))
					box(x+side*3-2,y-1,5,3,Color("728339"))
					box(x+side*4-1,y-1,3,1,Color("c1bb52"))
	else:
		for i in 3:
			var x := 52+i*5
			box(x,-CLEAR-19,4,27-i*5,Color("73252a"))
			box(x,-CLEAR-19,1,26-i*5,Color("d26739"))

func _draw() -> void:
	# The side jamb sits behind the actor. The passage remains open in front
	# of it after the grille withdraws into the winding chamber.
	for i in 6:
		box(0,-CLEAR+i*4,37-i*5,4,Color("291c27",.54-i*.08))
	if handle:
		box(39,-CLEAR,14,CLEAR,INK)
		box(41,-CLEAR,10,CLEAR,WOOD)
		box(48,-CLEAR,2,CLEAR,BRASS)
		for h in [11,83,103]: strap(36,-h,18)
	var y := -lift
	if lift<CLEAR:
		for x in [2,15,28,41]:
			box(x,y-CLEAR,12,CLEAR,INK)
			box(x+2,y-CLEAR,8,CLEAR-4,Color("48313a"))
			box(x+6,y-CLEAR,4,CLEAR-4,WOOD)
			box(x+9,y-CLEAR,1,CLEAR-4,Color("cc9053"))
			for j in [14,72,98]:
				box(x+3,y-j,6,5,BRASS)
				box(x+4,y-j,5,1,GOLD)
		for offset in [8,45,89]: strap(-2,y-offset-2,WIDTH+2)
		stud(27,y-42,15,INK)
		stud(27,y-42,12,BRASS)
		stud(27,y-42,10,SHADOW)
		for i in range(-8,9):
			var w := 8-absi(i)
			box(27-w,y-42+i,w*2+1,1,GOLD if i<0 else BRASS)
		box(26,y-46,3,9,INK)
	draw_arch()
	if handle:
		# Wall-mounted crank remains in the pulled position on subsequent visits.
		box(32,-58,19,22,INK)
		stud(46,-47,13,INK)
		stud(46,-47,10,BRASS)
		stud(46,-47,8,SHADOW)
		var end := Vector2(46,-47)+Vector2.from_angle(lerpf(-1.0,.9,lever))*30
		draw_line(Vector2(46,-47),end,INK,8)
		draw_line(Vector2(46,-47),end,GOLD,4)
		stud(46,-47,4,LIGHT)
		var tip := Vector2i(end.round())
		stud(tip.x,tip.y,8,INK)
		stud(tip.x,tip.y,6,Color("775037") if lever>0 else Color("df6329"))
		stud(tip.x,tip.y,4,BRASS if lever>0 else LIGHT)

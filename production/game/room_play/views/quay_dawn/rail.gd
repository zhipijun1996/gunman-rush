extends "res://rooms/plains/p06/visual/paint.gd"
## Under the teeth, the next shed is already enclosed. As the street
## bends into it the colonnade contracts towards the light from the hot mill.
const DUST := Color("ffd396")
const CLAY := Color("98604e")
const TEAL := Color("3c5663")

func _draw() -> void:
	rng.seed = 80015
	var deep := Color("734c4d93")
	draw_polygon([Vector2(1411,435),Vector2(1962,297),Vector2(1962,774),Vector2(1466,774)],
		[Color(deep,0),deep,Color("e89060c4"),Color(deep,0)])
	# Repeated cast iron arches of the distant interior. Their bases all
	# end behind the dark curb. The glowing cheek is not a second door.
	for j in 5:
		var x := 1548+j*73
		var a := Vector2(x,592+23*sin(1.47*j))
		var ink := Color(TEAL,.22+.06*j)
		var glow0 := Color(DUST,.49+.076*j)
		draw_arc(a+Vector2(36,0),36,PI,TAU,24,ink,5.3,true)
		draw_arc(a+Vector2(36,0),32,PI,TAU,24,glow0,2.9,true)
		var hot := Color(glow0,.034)
		var base := Vector2(a.x,774)
		draw_polygon([a,a+Vector2(61,0),base+Vector2(61,0),base],
			[Color(ink,.21),Color(ink,.21),hot,hot])
		box(a.x-5,a.y,10,774-a.y,Color(ink,.32))
		box(a.x+3,a.y,2.2,774-a.y,glow0)
		for line_y in [a.y+7,a.y+16]:
			box(a.x-10,line_y,17,4,ink)
	for j in range(3,-1,-1):
		var x := 1614.+j*79
		var width := 29.-j*4.
		var height := 292.-j*38.
		var a := Vector2(x,774-height)
		var ink := Color(TEAL,.37-.03*j)
		var hot := Color(CLAY,.48-.03*j)
		# Roof braces and a steam main all converge on the far loading floor.
		var elbow := a+Vector2(79,38)
		l(a,elbow,ink,8-j)
		l(a-Vector2(0,3),elbow-Vector2(0,3),Color(DUST,.54),2)
		var u := a+Vector2(0,height)
		draw_polygon([a,a+Vector2(width,0),u+Vector2(width,0),u],
			[ink,Color(ink,.56),Color(hot,.22),Color(hot,.14)])
		l(a,u,ink,4)
		l(a+Vector2(5,0),u+Vector2(5,0),Color(DUST,.54),2.27)
		for k in range(3):
			var q := a+Vector2(0,height*(k+1)*.22)
			box(q.x-5,q.y,width+10,8,ink)
			box(q.x-4,q.y,width+8,1.7,Color(DUST,.54))
	for j in 18:
		var a := Vector2(r(1626,1930),r(705,765))
		var b := a+Vector2(-r(10,45),r(-6,3))
		slash(a,b,r(1,3.5),Color(DUST,.21))
	glow(Vector2(1900,726),229,"ffc973",.66)
	glow(Vector2(1900,745),132,"ffeda9",.69)
	glow(Vector2(1716,699),177,"ffbc6c",.28)
	# Wide transparency prevents a hard edge at the start of the warm wall.
	draw_polygon([Vector2(1450,640),Vector2(1910,582),Vector2(1910,774),Vector2(1450,774)],
		[Color(DUST,0),Color(DUST,0),Color(DUST,.23),Color(DUST,0)])

extends "res://rooms/plains/p06/visual/paint.gd"
## Timber steps with a narrow strip of burnished copper. All three top
## seams and both roof shoulders are driven by the received room shapes.
const Weather = preload("weather.gd")
const INK := Color("191c37")
const COPPER := Color("bb6047")
const SHELL := Color("ffc385")
const SALT := Color("fff4b2")
const TEAL := Color("285b62")
var air: Weather

func _draw() -> void:
	rng.seed = 22243
	for slab in air.platforms:
		_tread(slab)
	for i in 2:
		var slab := air.ground[i]
		_roof(slab,i==0)
	reset()

func _tread(slab: Rect2) -> void:
	var w := slab.size.x
	var h := slab.size.y
	place(slab.position.x,slab.position.y)
	p([Vector2(0,3),Vector2(3,0),Vector2(w-3,0),Vector2(w,3),Vector2(w,h-3),
		Vector2(w-4,h),Vector2(3,h),Vector2(0,h-3)],INK)
	# Relief and mortises under the planks. The wheel gets the deeper
	# carved rail and the side decks carry simpler diagonal braces.
	var center := slab == air.platforms[1]
	if center:
		sprite("crest",Rect2(39,555,1455,190),Rect2(-1,-1,w+2,22))
	else:
		sprite("props/meadow",Rect2(32,1044,1190,128),Rect2(0,-1,w,18))
	var count := roundi(w/16.)
	var interval := w/count
	for i in count:
		var a := 1+interval*i
		var b := interval*(i+1)-1.
		var warm := COPPER.lerp(SHELL,r(.1,.54))
		var dark := Color("67384a").lerp(COPPER,r(.2,.8))
		draw_polygon([Vector2(a,.2),Vector2(b,.2),Vector2(b,5.6),Vector2(a,6.2)],
			[SALT,SHELL,dark,warm])
		beam(Vector2(a+.6,1.2),Vector2(b-.25,2.4),1.2,SALT)
		beam(Vector2(a+.8,1.7),Vector2(a+.34,5.7),.6,SHELL)
		beam(Vector2(a+.2,5.5),Vector2(b+.25,5.1),.72,"814850")
		if i%3==1:
			slash(Vector2(a+1.,4),Vector2(b-1.,2.),.7,"ffe6a6b0")
		l(Vector2(b+.5,.9),Vector2(b,5.6),"4b2a45",1.18)
	l(Vector2(2,.55),Vector2(w-2,.55),SALT,1.28)
	l(Vector2(3,6.6),Vector2(w-3,6.6),INK,1.2)
	for i in [0.,.25,.75,1.]:
		var x := lerpf(4.,w-4.,i)
		var h1 := 11. if i==0 or i==1 else 9.
		p([Vector2(x-4,2),Vector2(x-2,.1),Vector2(x+4,.1),Vector2(x+3,h1),Vector2(x-4,h1)],INK)
		p([Vector2(x-3,2),Vector2(x-.5,.4),Vector2(x+3,.4),Vector2(x+2,h1-1),Vector2(x-2,h1-1)],COPPER)
		l(Vector2(x-1,.6),Vector2(x+3,.6),SALT,1.5)
		beam(Vector2(x-2,1),Vector2(x-2,h1-1),1.2,SHELL)
		dot(Vector2(x,5.6),2.3,INK)
		dot(Vector2(x,5.8),1.4,SHELL)
		dot(Vector2(x+.1,5.3),.91,SALT)
	for s in [-1.,1.]:
		var tip := Vector2(w*.5+s*(w*.5-13),15)
		beam(tip,tip-Vector2(s*34,0),1.38,Color("61b097"))
		var foot := Vector2(w*.5+s*(w*.5-36),16)
		p([tip,foot,foot-Vector2(s*19,0),foot+Vector2(0,5)],INK)
		beam(tip,foot+Vector2(0,3),1.23,Color("589783"))
		beam(foot+Vector2(0,3.5),foot-Vector2(s*16,0),.84,SHELL)
	reset()

func _roof(slab: Rect2,west: bool) -> void:
	var w := slab.size.x
	place(slab.position.x,slab.position.y)
	box(0,0,w,slab.size.y,INK)
	# Only a fine back-bevel shows above the contact plane. The gap is
	# left entirely empty here. Its moving light belongs to the shutter.
	box(0,-2.2,w,3.2,INK)
	var count := ceili(w/27)
	for i in count:
		var a := i*w/count
		var b := (i+1)*w/count
		var tone := COPPER.lerp(SHELL,r(.13,.78))
		draw_polygon([Vector2(a,-2),Vector2(b-1,-2),Vector2(b,3),Vector2(a,4)],[tone,SHELL,INK,INK])
		l(Vector2(a+1,-.7),Vector2(b-2,-.7),SALT,1.31)
		beam(Vector2(a+1,-1.7),Vector2(a+2,3),.76,SALT)
	var side := 1. if west else -1.
	var q := Vector2(w-5 if west else 5,0)
	draw_set_transform(slab.position+q,0,Vector2(side,1))
	p([Vector2(-9,-2),Vector2(-6,-7),Vector2(1,-7),Vector2(5,-3),Vector2(5,7),Vector2(-9,7)],INK)
	l(Vector2(-6,-5),Vector2(0,-5),SHELL,2.)
	l(Vector2(0,-5),Vector2(4,-2),SALT,1.35)
	dot(Vector2(-2,-1),3.5,COPPER)
	dot(Vector2(-2,-1),1.6,SALT)
	reset()

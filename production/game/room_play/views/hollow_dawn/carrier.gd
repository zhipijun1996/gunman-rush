extends "res://rooms/plains/p06/visual/paint.gd"
## The pilot jewel is ten units below the body's origin. The strike
## travels there from the bell. The rim follows the collision shape.
var lift: WorldMovingPlatform
var hero: PlayerMotor
var view: Rect2
var clock := 0.

func _draw() -> void:
	if not lift: return
	var pivot := lift.global_position
	var half := lift.platform_size*.5
	var socket := Vector2(0,10)
	var head := lift.origin+lift.endpoint
	var awake := lift.motion_running
	for side: int in [-1,1]:
		var edge := Vector2((half.x-6)*side,-half.y+3)
		var anchor := head+Vector2(edge.x,-head.y-12)
		var tip := pivot+edge
		l(anchor,tip,"1e243a82",2.2)
		l(anchor-Vector2(1,0),tip-Vector2(1,0),"ffe4a05d",.85)
	if view.grow(60).has_point(pivot):
		place(pivot.x,pivot.y)
		var left := -half.x
		var right := half.x
		var y := -half.y
		var active := Color("acf4df") if awake else Color("db9566")
		p([Vector2(left,y),Vector2(right,y),Vector2(right,3),Vector2(right-22,18),Vector2(left+22,18),Vector2(left,3)],DEEP)
		for dir: int in [-1,1]:
			var a := Vector2(dir*(right-6),4)
			var b := Vector2(dir*(right-23),15)
			line([a,b,Vector2(dir*9,15)],"754144",3)
			l(a,b,active,1.5)
			beam(Vector2(10*dir,6),b,4,"29505c")
			beam(Vector2(13*dir,10),b,1.2,active)
		box(left+1,y+1,half.x*2-2,7,"a0563f")
		box(left+1,y+1,half.x*2-2,4,"d58c51")
		box(left,y,half.x*2,1.8,LIGHT)
		for x in range(13,int(half.x*2-12),12):
			box(left+x,y+2,2,6,"6c3c3b")
			box(left+x+2,y+2,.9,4,"f4c383")
		for side: int in [-1,1]:
			var joint := Vector2((half.x-6)*side,-1)
			dot(joint,7,DEEP)
			dot(joint,5,"b26041")
			dot(joint,3,"42334a")
			dot(joint,2,active)
		place(pivot.x,pivot.y+socket.y,(pivot.y-lift.origin.y)/24.)
		dot(Vector2.ZERO,14,DEEP)
		ring(Vector2.ZERO,11,"b75e46",1.7)
		for i in 8:
			var spoke := Vector2.from_angle(i*PI/4)
			l(spoke*6,spoke*11,active,1.6)
		dot(Vector2.ZERO,7,DEEP)
		ring(Vector2.ZERO,6,"994539",1.5)
		dot(Vector2.ZERO,3.75,active)
		dot(Vector2(-1,-1),1.6,LIGHT)
		reset()
		if awake:
			glow(pivot+socket,38,"72f8ea",.46+.1*sin(clock*7))
	if hero and hero.is_on_floor():
		draw_texture_rect(halo,Rect2(hero.position+Vector2(-23,15),Vector2(46,7)),false,fade(DEEP,.78))

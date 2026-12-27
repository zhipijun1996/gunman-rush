extends "res://rooms/plains/p06/visual/paint.gd"
## The copper pins warn first. Only the live collision of the perimeter,
## never the timer or the boss's health, puts the sill over the shaft.
const Weather = preload("weather.gd")
const FOX := Color("e96c4d")
const INK := Color("241c39")
const AMBER := Color("ffd075")
const PEARL := Color("fff5bb")
var air: Weather

func _draw() -> void:
	var west := air.ground[0].end.x
	var east := air.ground[1].position.x
	var datum := air.ground[0].position.y
	var u := fposmod((.13+air.warning*.87)*3.,1.)
	var pulse := .73-.27*cos(TAU*u)
	var at := Vector2((west+east)*.5,datum)
	if air.sealed:
		var size := east-west
		place(west,datum)
		box(0,-2.6,size,10,INK)
		var count := ceili(size/12)
		for k in count:
			var x := k*size/count
			box(x,-1.7,size/count-.77,4,AMBER)
			l(Vector2(x+.3,-1.1),Vector2(x+size/count-1,-1.1),PEARL,.9)
		reset()
	else:
		# Two short white feather strokes belong to the open down-route,
		# below the plume of rising chaff. They fade as the brakes wind up.
		place(at.x,at.y-8)
		for j in 2:
			var y := -11.+j*6.+1.44*sin(3.4*air.clock)
			var tip := Vector2(0,y+3.8)
			var path := [Vector2(-7,y),tip,Vector2(7,y)]
			line(path,Color(INK,.81),3.6)
			line(path,PEARL.lerp(AMBER,air.warning),1.42)
		reset()
	for side in 2:
		var sign_x := 1. if side==0 else -1.
		var frame := air.jambs[side]
		var anchor := frame.position+Vector2(frame.size.x+4 if side==0 else -4,0)
		var rim := Vector2(west-7. if side==0 else east+7.,datum-1.)
		var light := .5+.39*pulse if air.closing else .59 if air.sealed else .12
		glow(anchor,48,FOX,light)
		var hue := AMBER if air.sealed else FOX if air.closing else Color("7f7061")
		dot(anchor,6.,hue.lerp(INK,.43))
		ring(anchor,5.6,AMBER,.91)
		draw_set_transform(anchor,0,Vector2(sign_x,1))
		p([Vector2(0,-5),Vector2(-3,0),Vector2(0,5),Vector2(3,0)],hue)
		p([Vector2(0,-4),Vector2(0,4),Vector2(3,0)],PEARL)
		reset()
		glow(rim,33,AMBER,light*.83)
		if air.closing:
			var radius := 11.+(1.-u)*15.
			var angle := 0. if side==0 else PI
			for radius_offset in [0.,5.]:
				draw_arc(anchor,radius+radius_offset,angle-.96,angle+.96,16,Color(INK,pulse*.87),3.6,true)
				draw_arc(anchor,radius+radius_offset,angle-.96,angle+.96,16,Color(PEARL,pulse),1.84,true)
			var q := rim+Vector2(sign_x*(10.+8.*u),-5)
			var chevron := [q+Vector2(-sign_x*4,-4),q,q+Vector2(-sign_x*4,4)]
			line(chevron,Color(INK,pulse),3.2)
			line(chevron,Color(AMBER,pulse),1.41)
		# The visible edge of each cable follows its own portcullis, even
		# if the player backs out part way through the fall.
		var descent := air.travel[side]
		if descent<=0.: continue
		var face := anchor-Vector2(4.*sign_x,0)
		var tip := Vector2(face.x,face.y*(1.-descent))
		l(tip,face,INK,4.2)
		l(tip,face,AMBER,2.63)
		if descent<1.:
			dot(tip,4.,INK)
			dot(tip,2.8,PEARL)
			glow(tip,31,AMBER,.74)

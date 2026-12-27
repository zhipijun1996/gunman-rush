extends "paint.gd"
## One white canvas and one repaired panel per wing. Flexible belly between
## the rigid battens. Daylight turns across it as the timber rim rolls.
const Tower := preload("tower.gd")
const HUB := Vector2(690,378)
const SPAR := Color("82656a")
const LEATHER := Color("ac7261")
const THREAD := Color("b8866c")
const HEM := Color("f8d89c")
const CLOTH := Color("fff3c7")
const MADDER := Color("d88171")
const PINS := [51.,79.,110.,143.,177.,211.,246.,278.]
var angle := 0.

func _draw() -> void:
	# The antiderivative of the village gust keeps the wheel turning
	# through a lull, with a slight delay from the mass of the sail.
	var t := time-.67
	angle = -.84+.319*time-.016*cos(2.5*t-.008*HUB.x+.003*HUB.y)\
			-.007*cos(4.2*t-.012*HUB.x+.006*HUB.y)
	if view.intersects(Rect2(-8,-168,74,56)):
		_streamer()
	if view.intersects(Rect2(-110,18,219,302)):
		for i in 4:
			var a := angle+i*PI*.5
			if sin(a)>-.42: _shadow(a)
	for i in 4:
		var a := angle+i*PI*.5
		var transform2 := Transform2D(a,Vector2.ZERO)
		var swept := transform2*Rect2(0,-9,288,75)
		if not view.intersects(swept): continue
		place(0,0,a)
		_wing(a)
	reset()
	if view.grow(27.).has_point(Vector2.ZERO): _axle()

func _shadow(a: float) -> void:
	var silhouette := PackedVector2Array([Vector2(0,-5),Vector2(280,-6),
			Vector2(280,52),Vector2(49,26),Vector2(32,5),Vector2(0,5)])
	var ray := Transform2D(a,Vector2(19,12))
	for poly in Geometry2D.intersect_polygons(PackedVector2Array(Tower.BODY),ray*silhouette):
		if poly.size()>2 and not Geometry2D.triangulate_polygon(poly).is_empty():
			draw_colored_polygon(poly,Color("75526743"))

func _streamer() -> void:
	var at := Vector2(-3,-153)
	var prev := at
	for i in range(1,14):
		var u := float(i)/13.
		var gust_here := gust(at+HUB,u*.34)
		var v := at+Vector2(u*(42.+8.*gust_here),u*(24.-22.*gust_here+5.*sin(6.8*time-8.5*u)))
		stroke(prev,v,7.-6.*(u-.0769),7.-6.*u,MADDER if i<9 else HEM)
		l(prev-Vector2(0,7.-6.*(u-.0769)),v-Vector2(0,7.-6.*u),CLOTH,1.)
		prev = v

func _wing(a: float) -> void:
	var light := .5+.5*cos(a+2.33)
	var inner := HEM.lerp(CLOTH,.31+light*.41)
	var outer := Color("e0af8e").lerp(HEM,.75*light)
	var back := THREAD.lerp(HEM,.38+.23*light)
	var tint := LEATHER.lerp(MADDER,.63+light*.32)
	var white := Color(CLOTH,.62)
	var wind := gust(HUB+Vector2.from_angle(a)*183.,.14)
	l(Vector2(20,0),Vector2(50,26),SPAR,2.1)
	l(Vector2(50,26),Vector2(177,44),SPAR,1.6)
	for j in PINS.size()-1:
		var x: float = PINS[j]
		var end: float = PINS[j+1]
		var bow := 1.4+wind*3.1+.8*sin(3.8*time-j-.72*a)
		var left := Vector2(x-.4,0.)
		var right := Vector2(end+.4,0.)
		var low := Vector2(x-.4,18.+x*.135)
		var high := Vector2(end+.4,18.+end*.135)
		var mid := low.lerp(high,.52)+Vector2(-bow*.19,bow)
		var dyed := j==5
		var tone := tint if dyed else inner
		var shade := LEATHER if dyed else outer
		wash([left,right,high,mid,low],[shade,tone,shade,tone,shade])
		# Pulled hems and tiny sunward pleats break the squared panels.
		p([left,low,low.lerp(high,.17),left+Vector2(5,6)],Color(SPAR,.16))
		slash(left+Vector2(4,6),mid-Vector2(2,3),2.22,Color(CLOTH,.16),-.37)
		slash(right+Vector2(-4,4),high-Vector2(1,7),.95,white,1.45)
		line([low,mid,high],SPAR,2.14)
		line([low-Vector2(0,1.8),mid-Vector2(0,1.8),high-Vector2(0,1.8)],white,1.36)
		if dyed:
			ear(Vector2(x+16,28),20.,-.92,CLOTH)
		else:
			wash([left.lerp(low,.23),right.lerp(high,.23),right.lerp(high,.35),left.lerp(low,.35)],
				["eaab7973","edb0847d","cf876b7e","cd7c6d74"])
		l(left,low,SPAR,3.2 if j==0 else 2.2)
		l(left+Vector2(.82,2.),low+Vector2(.82,1.),back,1.31)
		l(low-Vector2(3,2),low+Vector2(3,3),LEATHER,2.8)
	l(Vector2(279,-4),Vector2(279,58),SPAR,4.3)
	l(Vector2(278,-4),Vector2(278,56),HEM,1.22)
	stroke(Vector2.ZERO,Vector2(285,0),7.9,4.6,SPAR)
	stroke(Vector2(22,-2.6),Vector2(284,-2),3.7,1.9,back)
	l(Vector2(47,-5),Vector2(284,-4),Color(CLOTH,.78*light+.18),1.1)
	slash(Vector2(11,-3),Vector2(106,-1),.82,LEATHER)
	for x in [30.,51.,143.,211.,278.]:
		box(x-3,-7.,6,13,SPAR)
		box(x-1.9,-7.,2.6,11,HEM)
		l(Vector2(x-2,-6),Vector2(x+3,-4),HEM,1.)

func _axle() -> void:
	var o := Vector2.ZERO
	dot(o,25.,SPAR)
	dot(o,21.2,LEATHER)
	draw_arc(o,20.,PI*.82,PI*1.8,24,HEM,2.81,true)
	for j in 8:
		var q := Vector2.from_angle(angle+PI*.25*j)*16.
		dot(q,1.8,SPAR)
		dot(q-Vector2(.5,.5),1.,HEM)
	dot(o,12.,SPAR)
	dot(o,8.6,HEM)
	dot(Vector2(1,1),6.5,LEATHER)
	oval(Vector2(-3.,-4.),3.51,1.81,CLOTH)

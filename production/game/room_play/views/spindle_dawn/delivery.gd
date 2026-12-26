extends "framed.gd"
## The upper strip follows only the released load. Nothing lights up on
## a missed plate, and nothing becomes a foothold until the body seats.
var study: Node2D
var feed: Feed
var last_pose := Vector3.INF

func refresh() -> void:
	var clock: float = study.drive.motion_clock
	var pose := Vector3(feed.elapsed,_age(clock,study.landed_at),_age(clock,study.delivered_at))
	if pose==last_pose: return
	last_pose = pose
	queue_redraw()

func _age(t: float,stamp: float) -> float:
	return clampf(t-stamp,0.,.8) if stamp>=0 else .8

func _draw() -> void:
	_plate()
	_arm()
	_scatter(Feed.STOPS[2],last_pose.y,1.)
	_scatter(Feed.STOPS[-1],last_pose.z,.45)
	if feed.arrived and feed.bale.collision_layer:
		var top := feed.bale.position-Vector2(75,7)
		box(top.x,top.y,150,6,INK)
		wash(top.x+1,top.y+1,148,3,SUN,COPPER)
		l(top+Vector2(25,1.2),top+Vector2(120,1.2),MILK,1.35)
		for x in [4,146]: pin(top+Vector2(x,4),3.6)
		var impact := 1.-smoothstep(0.,.37,last_pose.z)
		if impact>0:
			draw_texture_rect(halo,Rect2(top-Vector2(15,17),Vector2(180,37)),false,fade(SUN,.78*impact))

func _plate() -> void:
	var a := feed.plate.position-feed.plate.plate_size*.5
	var width := feed.plate.plate_size.x
	var ready := feed.elapsed<0
	var heat := 0. if ready else 1.-smoothstep(.025,.26,feed.elapsed)
	box(a.x,a.y,width,feed.plate.plate_size.y,INK)
	wash(a.x+2,a.y+2,width-4,13,BRASS if ready else JADE,BRONZE if ready else STEEL)
	box(a.x+1,a.y+1,width-2,2.1,mix(SUN,MILK,heat))
	l(a+Vector2(54,1.8),a+Vector2(138,1.8),MILK,1.25)
	for i in 10:
		var x := a.x+9+i*20
		var push := 3.*heat
		var v := Vector2(x,a.y+9.+push)
		l(v+Vector2(-6,-3),v+Vector2(0,2),BRONZE if ready else INK,3.)
		l(v+Vector2(0,2),v+Vector2(6,-3),BRONZE if ready else INK,3.)
		line([v+Vector2(-5,-3.5),v+Vector2(0,.5),v+Vector2(5,-3.5)],SUN if ready else PATINA,1.5)
	for i in range(10,19):
		var at := a+Vector2(10+i*20,10)
		pin(at,3.8)
	if ready or feed.arrived: return
	for i in 19:
		var at := a+Vector2(10+i*20,10)
		var glow_amount := 1.-smoothstep(20.,136.,absf(feed.center.x-at.x-45.))
		if glow_amount<=0: continue
		glow(at,24,BRASS,glow_amount*.9)
		l(at-Vector2(7,0),at+Vector2(7,0),fade(MILK,glow_amount),3.5)
	# After the load disappears through the bridge, chase it down the incline.
	for i in 12:
		var at: Vector2 = Feed.STOPS[1].lerp(Feed.STOPS[2],i/12.)+Vector2(0,27)
		var amount := 1.-smoothstep(29.,222.,absf(feed.center.x-at.x))
		if amount<=0: continue
		glow(at,29,BRASS,amount*.86)
		l(at-Vector2(8,3),at+Vector2(8,3),fade(SUN,amount),3.25)

func _arm() -> void:
	var release := smoothstep(.0,.156,feed.elapsed)
	var seat: Vector2 = Feed.STOPS[0]+Vector2(0,28)
	var pivot := seat+Vector2(0,48)
	var angle := .38*release
	# A push rod and counterweight connect the tread to the fork.
	var pin_end := seat+Vector2(-37,3).rotated(angle)
	metal(pin_end,pivot,7.5)
	pin(pin_end,5.)
	pin(pivot,6.)
	place(seat.x,seat.y,angle)
	shape([-67,-12,-41,-8,0,-5,47,-9,65,-12,60,0,4,12,-10,11,-60,1],INK)
	shape([-62,-8,-8,-1,0,9,-58,-1],STEEL)
	shape([62,-9,6,-1,-1,9,53,-2],JADE)
	l(Vector2(-66,-10),Vector2(0,-3),COPPER,3.)
	l(Vector2(0,-3),Vector2(64,-10),COPPER,3.)
	for x: int in [-59,55]:
		pin(Vector2(x,-5),5.)
	pin(Vector2.ZERO,9.)
	reset()

func _scatter(center: Vector2,age: float,force: float) -> void:
	if age>=.79: return
	var alpha := 1.-smoothstep(.31,.79,age)
	for i in 15:
		var vel := Vector2(-440+(i*79)%530,-363-(i*71)%303)*force
		var q := center+age*vel+Vector2.DOWN*age*age*690
		var tip := Vector2.from_angle(i*1.7+age*9.)*(6.+(i*3)%7)
		slash(q-tip,q+tip,2.8,fade("b46538",alpha),2.)
		slash(q-tip,q+tip,1.55,fade(SUN,alpha),1.4)
		if i%3==1:
			beam(q,q+tip*1.6,1.5,fade("eb8753",alpha))

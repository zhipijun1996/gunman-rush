extends "paint.gd"
## At the east lip a brass cutaway shows the swing below the descent.
const DIAL := Vector2(801,2057)
enum Part { DIAL_PLATE, TRACK, SHAFT, CUTTER }
var part: Part
var gear: WorldGearObstacle
var repeater := false
var drift := 0.0
var heading := 0.0

func _process(delta: float) -> void:
	if part == Part.TRACK:
		var angle := (gear.wheel.global_position-gear.global_position).angle()
		drift = clampf((angle-heading)/maxf(delta,.001),-1.6,1.6) if heading else 0.0
		heading = angle
	super._process(delta)

func _draw() -> void:
	var pivot := gear.global_position
	var head := gear.wheel.global_position
	var axis := pivot.direction_to(head)
	var length := head.distance_to(pivot)
	match part:
		Part.DIAL_PLATE: _indicator(pivot,axis)
		Part.TRACK:
			var lo := deg_to_rad(gear.arc_angles_deg.x)
			var hi := deg_to_rad(gear.arc_angles_deg.y)
			_track(pivot,length,lo,hi,axis.angle())
		Part.SHAFT:
			_shaft(pivot,length,axis.angle())
			_socket(pivot,axis.angle())
		Part.CUTTER: _cutter(head,axis.angle(),gear.wheel.rotation)

func _indicator(pivot: Vector2, axis: Vector2) -> void:
	# A brass cutaway on the rock face. Everything that moves in it is
	# recessed above the lip; the cranks below are part of the real shaft.
	var crank := DIAL+Vector2(16,19)
	var bar := crank.direction_to(pivot)
	var side := bar.orthogonal()
	var offset := axis*17
	l(crank,pivot,INK,14)
	l(crank,pivot,IRON,10)
	l(crank+side*5,pivot+side*5,COPPER,1.7)
	l(crank+offset,pivot+offset,INK,6)
	l(crank+offset,pivot+offset,COPPER,3)
	l(crank+offset-side,pivot+offset-side,HONEY,1)
	draw_set_transform(DIAL)
	# The moving inlay shares the flat gold of the stamped warning. The
	# red teeth and raised iron belong only to the two real hammers.
	plate([-26,5,-19,-4,18,-4,27,5,27,80,0,104,-26,80],INK)
	plate([-24,6,-17,-2,16,-2,24,6,24,79,0,99,-24,79],Color("8e6751"),IRON)
	plate([-21,8,-15,2,14,2,21,8,21,77,0,93,-21,77],Color("15192b"),Color("4d3740"))
	stripe([-24,51,-24,6,-17,-1,16,-1,24,6,24,28],Color("df9f61"),1.4)
	for s: int in [-1,1]:
		bolt(Vector2(17*s,7),2)
		bolt(Vector2(18*s,76),1.8)
	plate([-12,10,-3,30,-21,30],FLAME,RED)
	stripe([-20,29,-12,11,-4,29],HONEY,1)
	box(-13.5,18,3,6,INK)
	dot(Vector2(-12,27),1.55,INK)
	var pin := Vector2(1,12)
	var tip := pin+Vector2.DOWN.rotated(-asin(axis.x*.54))*45
	var silhouette := PackedVector2Array()
	for i in 16:
		var arm := Vector2.from_angle(i*PI/8+axis.angle())
		silhouette.append(tip+arm*(9 if i%2==0 else 5.7))
	rim(pin,45,1.12,2.02,Color("ca7143"),1.55)
	l(pin,tip,HONEY,3.3)
	p(silhouette,HONEY)
	dot(tip,3.8,INK)
	dot(tip,1.8,HONEY)
	bolt(pin,3.5)
	plate([-14,70,0,77,14,70,0,86],FLAME,RED)
	stripe([-14,70,0,77,14,70],HONEY,1.5)
	slash(Vector2(-18,49),Vector2(17,17),3.2,Color("ffdcb925"))
	reset()

func _track(pivot: Vector2, length: float, lo: float, hi: float, theta: float) -> void:
	var count := roundi((hi-lo)*length/18)
	var step := (hi-lo)/count
	for j in count:
		var a := lo+step*(j+.24)
		var b := lo+step*(j+.76)
		rim(pivot,length,a,b,Color("7b353890"),2.3)
		rim(pivot,length-1,a,b,Color("ffbc797a"),1)
	for end: float in [lo,hi]:
		var cap := pivot+Vector2.from_angle(end)*length
		ring(cap,5.5,Color("793438b8"),2.4)
		dot(cap,2,HONEY)
	# Trailing marks collapse during a dwell and swap ends on reversal.
	for i in 3:
		var from := theta-signf(drift)*.09
		var to := from-drift*(.27-i*.056)
		var a := clampf(minf(from,to),lo,hi)
		var b := clampf(maxf(from,to),lo,hi)
		if b-a < .003: continue
		rim(pivot,length-13+i*13,a,b,Color("bd302b67"),4.2-i*.65)
		rim(pivot,length-12+i*13,a,b,Color("ffde90ad"),1.15)

func _shaft(pivot: Vector2, length: float, angle: float) -> void:
	draw_set_transform(pivot,angle-PI*.5)
	plate([-12,0,-9,45,-5,length-46,-10,length-25,10,length-25,5,length-46,9,45,12,0],INK)
	plate([-8,13,-6,45,-3,length-38,3,length-38,6,45,8,13],VERDIGRIS,OXIDE)
	stripe([-8,23,-6,45,-3,length-43],HONEY,1.7)
	stripe([1,38,2,length-43],INK,2)
	for dist: float in [38,length-44]:
		plate([-10,dist-5,10,dist-5,9,dist+6,-9,dist+6],INK)
		plate([-9,dist-3,9,dist-3,7,dist+3,-7,dist+3],HONEY,OXIDE)
		box(-7,dist-3,5,2,CREAM)
	plate([-8,length-38,0,length-58,8,length-38],WINE)
	plate([-6,length-37,0,length-54,2,length-37],FLAME)
	reset()

func _socket(pivot: Vector2, angle: float) -> void:
	dot(pivot,25,INK)
	dot(pivot,22,VERDIGRIS)
	rim(pivot,21,3.38,5.83,HONEY,2.6)
	dot(pivot,18,IRON)
	for i in 4: bolt(pivot+Vector2.from_angle(angle+i*PI*.5)*15,2.4)
	ring(pivot,11,COPPER,2.5)
	bolt(pivot,7.5)

func _blades(at: Vector2, angle: float, radius: float) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 8:
		var d := angle+i*PI*.25
		var tip := Vector2.from_angle(d)
		var base := Vector2.from_angle(d-PI*.125)
		points.append(at+base*radius*.66)
		points.append(at+tip*radius)
		colors.append(RED)
		colors.append(RED.lerp(HONEY,.34-.32*tip.y))
	draw_polygon(points,colors)
	points.append(points[0])
	line(points,INK,radius*.063)
	for i in 8:
		var a := points[i*2]
		var b := points[i*2+1]
		p([a.lerp(at,.06),b.lerp(at,.09),b.lerp(at,.51)],FLAME)
		l(a.lerp(at,.06),b.lerp(at,.09),CREAM,radius*.038)

func _cutter(head: Vector2, angle: float, rotor: float) -> void:
	_blades(head,angle,Plan.HEAD-1)
	dot(head,19,WINE)
	ring(head,18,RED,2.3)
	dot(head,14,INK)
	rim(head,14,2.84,5.67,FLAME,2)
	for i in 4:
		var axis := Vector2.from_angle(rotor+i*PI*.5)
		l(head+axis*6,head+axis*13,COPPER,3)
	bolt(head,8)
	dot(head,4,WINE)
	dot(head,2,FLAME)

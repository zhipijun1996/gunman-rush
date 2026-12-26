extends "faces.gd"
## A pitched casting, with broad, blunt teeth and a ring of vent slots.
var teeth: int
var pitch: float

func _draw() -> void:
	var zero := Vector2.ZERO
	var shoulder := pitch-7.
	for i in teeth:
		place(0,0,TAU*i/teeth)
		var a := shoulder-3
		var b := pitch+5.
		begin_faces()
		shape([a,-10,a+4,-9,b,-5,b,5,a+4,9,a,10],"3c4857")
		shape([a,-7,a+4,-7,b-2,-4,b-2,3,a+4,5,a,5],"728786")
		shape([a+1,3,b-2,3,b,5,a+1,8],"445669")
		end_faces()
		l(Vector2(b-1,-4.5),Vector2(b-1,3.5),"dba06a",1.7)
		l(Vector2(a+3,-7),Vector2(b-2,-4),"f6cf84",1.2)
	reset()
	for i in 6:
		place(0,0,TAU*i/6.)
		var s := pitch*.11
		begin_faces()
		shape([0,-s,shoulder*.57,-s*.62,shoulder*.84,-s*1.6,shoulder,-s,shoulder,s,shoulder*.84,s*1.6,shoulder*.57,s*.62,0,s],"394c60")
		shape([0,-s*.4,shoulder*.86,-s*.55,shoulder*.81,s*.58,0,s*.6],"687e82")
		end_faces()
		l(Vector2(9,-s*.55),Vector2(shoulder*.84,-s*.56),"c79971",1.3)
	reset()
	arc(zero,shoulder-4,0,TAU,"39475b",13.)
	arc(zero,shoulder-4,0,TAU,"687c7d",8.5)
	arc(zero,shoulder-8,0,TAU,"e3a972",2.7)
	arc(zero,shoulder-1,0,TAU,"c0835d",1.9)
	arc(zero,shoulder,0,TAU,"e4b377",1.)
	for i in teeth:
		var a := Vector2.from_angle(TAU*i/teeth)*(shoulder-4.2)
		dot(a,2.6,"535366")
		dot(a,1.35,"e0ba77")
	dot(zero,pitch*.33,"364358")
	ring(zero,pitch*.29,"cc8160",3.)
	for i in 3:
		var a := Vector2.from_angle(TAU*i/3.)*(pitch*.24)
		dot(a,2.4,"8d6356")
		dot(a,1.35,"fed493")

extends "brass.gd"
## The town and the mill share a grille, bronze pull ring and overhead
## drum. The floor-side release pawl is only on this face of the door.
const Gate = preload("res://rooms/world/world_shortcut_gate.gd")
const ARCH := "171831"
const TEAL := "244254"
const DARK := "663238"
const OAK := "ac5944"
const HONEY := "ffcd7d"
var gate: Gate
var last_pose := Vector3.INF
var panel: CollisionShape2D
var lintel: CollisionShape2D

func bind_latch(latch: Gate) -> void:
	gate = latch
	panel = gate.wall.get_child(0)
	lintel = gate.lintel.get_child(0)

func refresh() -> void:
	var pose := Vector3(gate.arch.lift,gate.arch.lever,gate.wall.collision_layer)
	if pose==last_pose: return
	last_pose = pose
	queue_redraw()

func _draw() -> void:
	var frame := lintel.global_transform*lintel.shape.get_rect()
	var leaf := panel.global_transform*panel.shape.get_rect()
	var y := frame.end.y
	var w := frame.size.x
	var lever := gate.arch.lever
	var open := gate.arch.lift/leaf.size.y
	var sill := y+leaf.size.y
	# A soft pool reaches across the sill as the thickness of the grate clears it.
	wash(0,y,w,leaf.size.y,"7e51441f","ffde9730")
	if open>0:
		var low := Color("ffdd8897")
		var high := Color("fff2b700")
		draw_polygon([Vector2(0,sill-open*104),Vector2(0,sill),Vector2(128*open,sill),Vector2(49*open,sill-open*48)],
			[high,low,high,high])
		glow(Vector2(17,sill-49),92,"ffe796",open*.37)
	if gate.wall.collision_layer:
		_leaf(leaf)
		_handle(w,sill,lever,open)
	# As the panel rises, draw the casing over it exactly at the solid lintel.
	wash(0,frame.position.y,w,frame.size.y,ARCH,TEAL,true)
	for x in [3,w-14]:
		box(x,0,11,y,ARCH)
		box(x+1,0,8,y,DARK)
		box(x+2,0,3,y,OAK)
		box(x+4,0,1,y,"df9561")
	for i in 3:
		var a := Vector2(w-11,54*i)
		var b := Vector2(11,54*(i+1))
		l(a,b,JADE,8.)
		l(a-Vector2(0,3),b-Vector2(0,3),COPPER,1.55)
		box(3,a.y,w-7,7,ARCH)
		box(5,a.y+1,w-12,1.5,COPPER)
		pin(a+Vector2(0,2),3.6)
	for i in 2:
		var x := 9+i*35
		var slip := fposmod((gate.arch.lift if i else -gate.arch.lift),13.)
		box(x-2,154,5,85,ARCH)
		for k in 6:
			var h := 155+13*k+slip
			box(x-2,h,5,7,BRONZE)
			box(x-1,h+1,2,5,BRASS)
	_drum(Vector2(w*.5,y-57))
	box(0,y-29,w+7,29,ARCH)
	wash(0,y-27,w+5,22,OAK,DARK)
	box(0,y-26,w+6,3,HONEY)
	box(0,y-20,w+5,5,ARCH)
	box(0,y-6,w+4,2,BRASS)
	for x in [6,w-5]: pin(Vector2(x,y-10),4.)

func _leaf(area: Rect2) -> void:
	var a := area.position
	var w := area.size.x
	var h := area.size.y
	wash(a.x,a.y,w,h,"221731e3","40233883")
	for i in 5:
		var x := a.x+i*(w-7)*.25
		box(x,a.y,7,h,ARCH)
		box(x+1,a.y,4,h,TEAL)
		box(x+1,a.y,1.5,h,BRASS)
		box(x+3,a.y,1.5,h,JADE)
	for y in [a.y+30,area.end.y-16]:
		box(a.x,y,w,16,ARCH)
		wash(a.x,y+2,w,11,OAK,DARK)
		box(a.x,y+2,w,2,HONEY)
		for x in [6,w-6]: pin(Vector2(x,y+8),3.6)
	var ring_at := a+Vector2(20,38)
	l(ring_at,ring_at+Vector2(29,0),BRASS,7.)
	l(ring_at-Vector2(0,2),ring_at+Vector2(29,-2),MILK,1.5)
	dot(ring_at,13,ARCH)
	ring(ring_at,10,COPPER,4.)
	arc(ring_at,10,3.26,5.68,HONEY,2.6)
	arc(ring_at,11,3.58,4.94,MILK,1.2)
	box(w-10,a.y+22,14,33,ARCH)
	box(w-7,a.y+24,8,29,OAK)
	for y in [a.y+28,a.y+48]: pin(Vector2(w-3,y),3.)

func _drum(a: Vector2) -> void:
	dot(a,25,ARCH)
	dot(a,23,COPPER)
	dot(a,20,TEAL)
	ring(a,17.5,ARCH,2.3)
	for i in 8:
		var v := Vector2.from_angle(i*TAU/8.-gate.arch.lift/20.)
		l(a+v*5,a+v*17,BRASS,3.5)
		dot(a+v*21,1.7,DARK)
		dot(a+v*21,1.05,HONEY)
	arc(a,22,3.45,5.51,MILK,1.6)
	pin(a,8.3)

func _handle(w: float,sill: float,lever: float,opening: float) -> void:
	# Both pivots ride the leaf. The short throw releases the pawl first.
	# The rising gate folds the handle into its slot under the drum.
	var foot := Vector2(w-2,sill-46)
	var pivot := foot-Vector2(0,gate.arch.lift)
	var grip := pivot+(gate.latch-foot).rotated(.2*lever+1.61*opening)
	var pawl := pivot+Vector2(-3,-15).rotated(.65*lever)
	var catch := pivot-Vector2(2+8*lever,32)
	metal(catch,pawl,5.)
	pin(catch,4.7)
	metal(pivot,pawl,6.)
	pin(pawl,4.)
	metal(pivot,grip,11.)
	l(pivot+Vector2(0,-2),grip-Vector2(0,2),HONEY,1.7)
	pin(pivot,10.)
	glow(grip,32,"ffb55c",.38*(1.-lever))
	dot(grip,11,ARCH)
	dot(grip,9,mix("fece69",BRONZE,lever))
	dot(grip,7.4,mix("c52c31",STEEL,lever))
	dot(grip-Vector2(1.6,2.1),4.6,mix("f45b41",JADE,lever))
	dot(grip-Vector2(2.8,3.5),2.1,mix("fff0b6",PATINA,lever))

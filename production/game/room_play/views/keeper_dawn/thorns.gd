extends "res://rooms/plains/p06/visual/paint.gd"
## The crop rises as one strip, just like the native contact. No pointed
## silhouette ever passes above the authored band. Only the sparks do.
const Bed = preload("res://game/bosses/windkeeper/windcourt_floor.gd")
const RUST := Color("8e3041")
const COPPER := Color("c15c48")
const HOT := Color("ff7940")
const TIP := Color("fff3b1")
var span: Vector2
var live := false
var rising := false
var time := 0.

func present(bed: Bed) -> void:
	visible = bed.art.visible
	if not visible: return
	position = get_parent().to_local(bed.band.position)+bed.art.global_position
	var danger := bed.contact.enabled
	var changing := rising != bed.growing or live != danger or span != bed.band.size
	live = danger
	rising = bed.growing
	span = bed.band.size
	time = bed.age
	# The locked bed doesn't change for the duration of the third movement.
	if changing or (rising and not live): queue_redraw()

func _draw() -> void:
	var n := maxi(1,roundi(span.x/18.))
	var step := span.x/n
	var h := span.y
	var pulse := .5+.5*sin(time*12.)
	var edge := RUST.lerp(HOT,1. if live else .45+.47*pulse)
	var base := Color("3a2038")
	var ivory := TIP if rising else Color("b88774")
	box(0,h*.72,span.x,h*.28,base)
	for i in n:
		var a := Vector2((i+.5)*step,0)
		var b := a+Vector2(step*.51,h*.8)
		var c := a+Vector2(-step*.52,h*.8)
		var joint := a+Vector2(0,h*.66)
		var ridge := a+Vector2(step*.03,h*.26)
		p([a,b,c],base)
		p([a+Vector2.DOWN*2.2,b-Vector2(1.2,0),joint,c+Vector2(1.4,0)],RUST)
		draw_polygon([a+Vector2.DOWN*2.,b-Vector2(1.,1.),joint],[ivory,edge,edge])
		l(a+Vector2.DOWN*1.3,ridge,ivory,1.15)
		l(ridge,b-Vector2(1.,1.),edge,1.25)
		l(joint+Vector2.DOWN*2.,c+Vector2(0,1.),edge,1.6)
		l(joint+Vector2.DOWN*2.,b+Vector2(0,1.),COPPER,1.4)
		dot(joint+Vector2.DOWN*5.,1.5,ivory)
		if not live and rising:
			var t := fposmod(time*2.+float(i%4)*.2,1.)
			var q := a-Vector2(0,3.+t*13.)
			beam(q,q+Vector2(0,4.),1.2,Color(edge,1.-t))
			l(a+Vector2(-2,5),a,ivory,1.25)

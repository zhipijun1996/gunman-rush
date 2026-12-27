extends "pigment.gd"
## The hill's last peach buds turn into the little hanging lights at the
## spring. Every stem starts in a real bank; the rock occludes its root.
const Touches := preload("contact.gd")
const SILK := Color("b9f5db")
const LILAC := Color("af89c0")
const INDIGO := Color("2f2c57")
const PALE := Color("fdfaca")
# Root x, ground y, sideways reach and height. Single and double crowns
# lean into the opening, leaving the walking line quiet at eye level.
const BANK := [
	Vector4(1164,270,5,15), Vector4(1159,270,-3,8),
	Vector4(1356,546,-8,25), Vector4(1361,546,4,13),
	Vector4(1643,546,7,19), Vector4(1658,546,13,34), Vector4(1669,546,6,11),
	Vector4(156,706,-14,27), Vector4(157,706,1,16),
	Vector4(445,706,-4,15), Vector4(465,706,11,36), Vector4(468,706,15,19),
	Vector4(693,786,-4,21), Vector4(701,786,9,12),
	Vector4(994,928,-7,18), Vector4(1008,928,-5,28), Vector4(1017,928,0,11)]
# A bent row on the right wall. Keep even the largest cap inside 17 wu.
const WALL := [Vector2(710,6.1),Vector2(735,3.3),Vector2(768,5.4),
	Vector2(789,4.),Vector2(825,5.2),Vector2(856,3.5),Vector2(880,6.2)]
var contact: Touches

func _draw() -> void:
	var field := view.grow(84.)
	for plant: Vector4 in BANK:
		var pin := Vector2(plant.x,plant.y)
		if not field.has_point(pin): continue
		var height := plant.w
		var radius := height*.265+1.45
		var west := signf(plant.z)
		if west==0.: west = 1.
		var heat := 1.-smoothstep(218.,874.,pin.y)
		var sway := sin(3.1*time-pin.x*.034) if pin.y<300. else sin(1.78*time-pin.x*.021)
		var wake := _wake(pin)
		var spread := plant.z+radius*(.14*sway+.43*wake)
		var high := height-radius*(.04*sway+.31*absf(wake))
		var q := pin+Vector2(spread,-high)
		var shade := _clearance(q)
		var flicker := .82+.18*cos(1.9*time+pin.y+.081*pin.x)
		_stem(pin+Vector2(0,2),pin+Vector2(west*height*.13,-height*.34),
				q+Vector2(-west*height*.31,height*.21),q,radius,shade)
		_silk(q,radius,-.25*west+.09*sway+.16*wake,heat,shade,flicker)
	for lamp: Vector2 in WALL:
		var pin := Vector2(1025,lamp.x+13.)
		if not field.has_point(pin): continue
		var t := time*1.79+pin.y*.055
		var radius := lamp.y
		var q := Vector2(1016.,lamp.x+.47*sin(t))
		var shade := _clearance(q)
		_stem(pin+Vector2(3,0),pin+Vector2(-8,0),q+Vector2(4,5),q,radius,shade)
		_silk(q,radius,.31+.056*cos(t),.04,shade,.81+.19*cos(t))
	marks.finish(self)

func _wake(base: Vector2) -> float:
	var mag := 0.
	for tap in contact.touches:
		var distance := tap.point.distance_to(base)
		var t := tap.age-distance*.0016
		if distance>91. or t<0.: continue
		var amp := signf(base.x-tap.point.x)*tap.power*(1.-smoothstep(12.,91.,distance))
		mag += amp*exp(-5.4*t)*sin(t*20.)*2.
	return mag

func _clearance(q: Vector2) -> float:
	if not is_instance_valid(contact.hero) or not contact.hero.is_visible_in_tree(): return 1.
	return .44+.56*smoothstep(15.,41.,q.distance_to(to_local(contact.hero.global_position)))

func _stem(a: Vector2, b: Vector2, c: Vector2, d: Vector2, radius: float, shade: float) -> void:
	var old := a
	var left := Color("92b6b1",shade)
	var tint := Color("3b3459",shade)
	for j in range(1,8):
		var t := j/7.
		var q := a.bezier_interpolate(b,c,d,t)
		var w := .43+radius*(.16+.19*(1.-t)*(1.-t))
		thread(old,q,w+.41,w,tint)
		var delta := Vector2(-w*.51,0)
		thread(old+delta,q+delta,.51,.39,Color(left.lerp(SILK,t),.94*shade))
		old = q

func _silk(q: Vector2, radius: float, angle: float, heat: float, shade: float, flicker: float) -> void:
	var amber := Color("ffbd96")
	var flame := Color(SILK.lerp(amber,heat),shade)
	var cloth := Color(LILAC.lerp(amber,heat),.96*shade)
	var edge := Color(INDIGO,shade)
	var ex := Vector2.from_angle(angle)*radius
	var ey := -ex.orthogonal()
	light(q+ey*.34,Vector2.ONE*(radius*6.3),Color(flame,.51*shade*flicker))
	light(q,Vector2.ONE*(radius*2.16),Color(PALE,.61*shade*flicker))
	var peak := q-ey*1.14
	var prior := q-ex
	var bottom := prior
	var old := prior
	for j in range(1,13):
		var u := j/12.
		var axis := -cos(PI*u)
		var arc := sin(PI*u)
		var hood := q+ex*axis-ey*(1.14*pow(arc,.76))
		var hem := q+ex*axis-ey*(.19*arc)
		var rim := q+ex*axis+ey*(.3*arc)
		var tint := cloth.lerp(flame,.24*arc+.09*(j%3))
		var top := edge.lerp(cloth,.28+.62*arc)
		marks.face([prior,hood,hem,old],[top,top,tint,flame])
		wash(old,hem,rim,bottom,Color(PALE,shade*flicker),flame)
		thread(prior,hood,.45,.51,edge)
		thread(bottom,rim,.39,.32,Color(flame,.78*shade))
		if j%2==1:
			flick(peak,hem,.46,Color(PALE,shade*.67),-.46*axis)
			thread(q+ey*.07,hem,.22,.22,Color(INDIGO,shade*.57))
		old = hem
		prior = hood
		bottom = rim
	thread(q+ey*.15,q+ey*.42,.34*radius,.18*radius,Color(INDIGO,.86*shade))
	flick(peak-ex*.15,peak-ex*.71+ey*.42,.84,Color(PALE,shade))
	flick(q-ey*.52+ex*.44,q-ey*.73+ex*.43,.7,Color(PALE,shade*.84))

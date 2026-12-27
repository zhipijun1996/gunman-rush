extends "brush.gd"
## Old, east-combed hawthorn at the west end of the path. The pendant stems
## which continue these branch tips move on a separate plane.
const TIPS := [Vector3(16,335,67),Vector3(68,305,54),
	Vector3(89,283,78),Vector3(150,253,53),Vector3(218,192,46)]
const BARK := Color("13182f")
const SHADOW := Color("102c40")

func _draw() -> void:
	rng.seed = 808
	for thicket: Vector3 in [Vector3(-24,54,86),Vector3(16,144,97),
			Vector3(54,233,82),Vector3(155,194,74),Vector3(93,275,49),
			Vector3(4,313,73),Vector3(38,292,42),Vector3(141,251,34)]:
		_cluster(thicket)
	# Dark fork beneath the crowns, with warm reflected scars on the lower lip.
	p([Vector2(-39,-48),Vector2(56,-48),Vector2(26,68),Vector2(35,115),Vector2(19,190),
		Vector2(114,147),Vector2(51,201),Vector2(16,247),Vector2(6,288),
		Vector2(97,268),Vector2(167,209),Vector2(218,196),Vector2(170,223),Vector2(92,302),
		Vector2(80,317),Vector2(25,337),Vector2(-18,391),Vector2(-39,397)],BARK)
	beam(Vector2(26,42),Vector2(-8,239),10,"233851")
	beam(Vector2(8,284),Vector2(72,175),6,"213652")
	beam(Vector2(6,286),Vector2(92,268),8,"263b54")
	beam(Vector2(80,308),Vector2(142,237),8,"433951")
	beam(Vector2(128,254),Vector2(213,197),6,"704757")
	line([Vector2(-5,369),Vector2(25,337),Vector2(72,320),Vector2(104,289)],"81535b",2.)
	line([Vector2(26,336),Vector2(47,324),Vector2(74,318)],"ee8b68",1.1)
	for knot: Vector3 in [Vector3(-2,65,51),Vector3(12,148,94),Vector3(105,244,24),
			Vector3(13,265,75),Vector3(56,311,39),Vector3(156,196,38)]:
		_cluster(knot,.58)
	for aa: Vector3 in TIPS:
		var a := Vector2(aa.x,aa.y)
		l(a-Vector2(35,0),a,BARK,4)
		for i in 15:
			_leaf(a+Vector2(r(-30,4),r(-14,7)),r(8,23),r(-.63,1.04),r(.21,.87))
	strokes.finish(self)

func _cluster(grove: Vector3, light := 1.) -> void:
	var center := Vector2(grove.x,grove.y)
	var radius := grove.z
	var rim := PackedVector2Array()
	for k in 27:
		var a := Vector2.from_angle(TAU*k/27.)
		rim.append(center+a*Vector2(1.31,.91)*radius*r(.71,1.))
	p(rim,SHADOW)
	for j in 37:
		var theta := TAU*j/37.
		var branch := Vector2.from_angle(theta)
		var tip: Vector2 = center+branch*Vector2(1.28,1.)*radius*r(.57,1.03)
		var wind := .48*branch.y+.21*sin(7*j)
		var gleam := clampf((tip-center).dot(Vector2(.65,.45))/radius+.36,0.,1.)*light
		var k: float = r(19,39)
		for i in 8:
			var q := tip+Vector2(r(-19,2),r(-12,9))
			_leaf(q,r(.41,1.1)*k,wind+r(-.57,.42),gleam*r(.41,1.06))
	strokes.finish(self)
	if light<.8: return
	# Small sprays of bell-shaped flowers are brightest along the underside.
	for j in 4:
		var a := Vector2.from_angle(r(-.65,1.53))
		var q := center+a*Vector2(1.28,.91)*radius*.94
		for i in 5:
			var b := q+Vector2(r(-7,7),r(-3,14))
			beam(b,b+Vector2(-3,-8),3.1,"b9495b")
			beam(b+Vector2(2,-.3),b+Vector2(-2,-6),1.76,"ff9c74")
			dot(b+Vector2(1,1),.91,"ffe99d")

func _leaf(root: Vector2, length: float, tilt: float, light: float) -> void:
	var tip := root+Vector2.from_angle(tilt)*length
	var n := Vector2.from_angle(tilt).orthogonal()*length
	var v := root.lerp(tip,.48)
	var face := Color("10223a").lerp(Color("35877e"),light*.76)
	var facet := face.lerp(Color("f9c580"),maxf(0,light-.56)*1.22)
	strokes.mark([root,v+n*.16,tip,v-n*.124],face)
	strokes.mark([root,v-n*.125,tip],facet)

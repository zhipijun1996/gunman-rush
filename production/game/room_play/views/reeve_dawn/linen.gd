extends "paint.gd"
## Sunbleached linen and a few mill aprons hung out over the cottages.
const POSTS := [Vector2(75,631),Vector2(354,596),Vector2(601,548)]
const ROPE := Color("775e64")
const PIN := Color("c38c68")
const MILK := Color("fff3cb")
const MADDER := Color("e0826f")
const INDIGO := Color("749898")
const LINEN := Color("ffdfa9")
# Start, end, drop and dye. Leave empty stretches in the line.
const WASH := [
	[Vector4(.044,.187,54,3),Vector4(.22,.28,29,1),Vector4(.30,.36,33,1),
		Vector4(.395,.497,47,0),Vector4(.557,.766,58,0),Vector4(.817,.947,46,2)],
	[Vector4(.071,.134,31,3),Vector4(.15,.223,34,3),Vector4(.254,.397,58,0),
		Vector4(.45,.55,44,1),Vector4(.598,.745,47,0),Vector4(.811,.921,38,2)]
]

var marks := preload("res://game/room_play/views/causeway_dawn/strokes.gd").new()

func _draw() -> void:
	_pole(POSTS[0],167.)
	_pole(POSTS[1],218.)
	for k in 2:
		var span := PackedVector2Array()
		for j in 33:
			span.append(_point(k,j/32.))
		line(span,ROPE,2.25)
		line(span,Color(PIN,.91),1.)
		for cloth: Vector4 in WASH[k]:
			_towel(k,cloth)
	for post: Vector2 in POSTS:
		for j in 4:
			l(post+Vector2(-4,-3+2*j),post+Vector2(4,-4+2*j),PIN if j%2 else ROPE,2.)
		l(post+Vector2(-2,-3),post+Vector2(-2,2),MILK,1.6)

func _pole(q: Vector2,h: float) -> void:
	stroke(q-Vector2(0,19),q+Vector2(2,h),2.4,4.2,ROPE)
	l(q-Vector2(1,20),q+Vector2(0,h),PIN,1.7)
	l(q-Vector2(3,17),q+Vector2(-2,20),MILK,1.)
	dot(q-Vector2(0,18),3.7,ROPE)
	dot(q-Vector2(1,20),1.8,LINEN)

func _point(k: int,u: float) -> Vector2:
	var q: Vector2 = POSTS[k].lerp(POSTS[k+1],u)
	var sag := 4.*u*(1.-u)
	return q+Vector2((gust(q)-.5)*2.15,32.-2.*gust(q))*sag

func _towel(k: int,cloth: Vector4) -> void:
	var tone: Color = [MILK,MADDER,INDIGO,LINEN][int(cloth.w)]
	var shade := tone.lerp(ROPE,.42)
	var light := tone.lerp(MILK,.44)
	var left := _point(k,cloth.x)
	var right := _point(k,cloth.y)
	var envelope := Rect2(left,right-left).abs().grow_individual(1.,4.,cloth.z*.82,cloth.z+5.)
	if not view.intersects(envelope): return
	var height := cloth.z
	var breadth := right.x-left.x
	var last := PackedVector2Array()
	var middle := left.lerp(right,.5)
	for j in range(6):
		var v := j*.2
		# Fingers of shadow descend from the two pins. The hem lags
		# a little further than the centre fold and follows a shorter arc.
		var line_now := PackedVector2Array()
		var local := gust(middle,.27*v)
		var ripple := sin(time*5.4-middle.x*.041-3.4*v)
		var lean := Vector2(.27+.41*local+.071*ripple,.99-.23*local-.03*ripple)*v*height
		for i in range(6):
			var u := i*.2
			var origin := left.lerp(right,u)
			var pleat := sin(u*11.4+1.5*v+time*2.8-origin.x*.013)
			var tip := origin+lean
			tip += Vector2(.021*v*pleat,sin(PI*u)*(.049+.014*v)+.03*pleat*v*v)*breadth
			line_now.append(tip)
			if i==0 or j==0: continue
			var lightness := .53+.23*pleat+.16*ripple
			var tint := shade.lerp(light,lightness)
			var next := tint.lerp(light,.32 if i%2 else .01)
			marks.face([last[i-1],last[i],tip,line_now[i-1]],[next,tint,tint,next])
		if j==5:
			marks.finish(self)
			for i in range(1,6):
				l(line_now[i],line_now[i-1],light,1.43)
				l(last[i].lerp(line_now[i],.62),last[i-1].lerp(line_now[i-1],.62),
					Color(MILK,.62) if cloth.w>0. else Color(MADDER,.67),1.4)
		if j==1:
			marks.finish(self)
			beam(left,line_now[2],1.73,Color(ROPE,.31))
			beam(right,line_now[4],1.56,Color(ROPE,.28))
		last = line_now
	for pin in [left,right]:
		l(pin-Vector2(.94,3.5),pin+Vector2(.52,3.1),ROPE,2.46)
		l(pin-Vector2(1.1,3.4),pin+Vector2(.1,.3),LINEN,1.3)

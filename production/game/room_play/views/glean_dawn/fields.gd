extends "brush.gd"
## The first pink heads break through the railing, then unfold across the valley.
var near := false

func _draw() -> void:
	if near:
		_roll(2,Vector2(.087,.061),770.,2350.,312.,Color("fff7edec"))
		_roll(4,Vector2(.048,.036),661.,2190.,222.,Color("ffebdcfa"))
		if view.position.y<647 and view.end.y>510:
			wash(Rect2(0,510,980,144),Color("27516f00"),Color("17455ca8"))
	else:
		_roll(0,Vector2(.26,.14),750.,2190.,240.,Color("f1f6fcb6"))
		_roll(3,VILLAGE_DRIFT,680.,2070.,251.,Color("f5fbffc7"))

func _roll(id: int, drift: Vector2, center: float, span: float, h: float, tone: Color) -> void:
	var tex: Texture2D = Plains.BANKS[id]
	var q := travel*drift
	var uvs := PackedVector2Array()
	var step := 15.
	var prev: Vector2
	var prev_root: Vector2
	var last: Color
	var low: Color
	var upper := clampi(floori((view.position.x-q.x-30)/step),-18,118)
	var lower := clampi(ceili((view.end.x-q.x+30)/step),-18,118)
	if lower<=upper: return
	for j in range(upper,lower+1):
		var x := j*step
		var y := 365.+45.*smoothstep(170,540,x)-66*smoothstep(630,960,x)
		var u := .5-(x-center)/span
		match id:
			3: y = 432.+20*sin(.008*x+1.8)-57*smoothstep(648,992,x)
			2: y = 426.+18*sin(.010*x+2.4)+42*smoothstep(260,618,x)-76*smoothstep(721,995,x)
			4: y = 476.+28*cos(.006*x+2.45)-46*smoothstep(717,1040,x)
		var a := Vector2(x,y)+q
		var f := gust(a+Vector2(0,68))-.5
		var root := a+Vector2(0,h)
		var tip := a+Vector2(19,12)*f*(.38+.18*id)
		var c := tone.lerp(tone*Color("c2d3ff"),.19-f*.48)
		if near: c.a *= 1.-smoothstep(967.,1114.,x)
		var soil := c*Color("b0bfdb")
		if j>upper:
			strokes.face([prev,tip,root,prev_root],[last,c,soil,low])
			uvs.append_array([Vector2(u+step/span,0),Vector2(u,0),Vector2(u,1),Vector2(u+step/span,1)])
		prev = tip
		prev_root = root
		last = c
		low = soil
	strokes.finish(self,uvs,tex.get_rid())

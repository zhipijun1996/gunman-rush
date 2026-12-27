extends "res://rooms/plains/p06/visual/paint.gd"
## Roof sedges and the loose seeds that catch on the gilded braid.
## A gust only flattens stems within the guardian's accepted wind field.
const Weather = preload("weather.gd")
const Strokes = preload("../causeway_dawn/strokes.gd")
const DEW := Color("fff5be")
const WAX := Color("ffc380")
const CORAL := Color("f57376")
const INK := Color("23314f")
const SEA := Color("20636a")
var air: Weather
var marks := Strokes.new()
var sedges: Array[Vector3]
var dust: Array[Vector4]

func _ready() -> void:
	rng.seed = 22767
	for i in air.ground.size():
		var slab := air.ground[i]
		var width := slab.size.x
		var points := [.12,.19,.51,.92] if i==0 else [.112,.297,.789]
		for value: float in points:
			var x := slab.position.x+width*value
			for j in 11:
				var pos: float = x+(j-5)*2.8+r(-1.5,1.5)
				var size: float = r(7.,24.)*(1.-.076*absf(j-5))
				sedges.append(Vector3(pos,slab.position.y-1.2,size))
	for slab in air.platforms:
		var a := slab.end-Vector2(11,slab.size.y)
		if slab==air.platforms[1]:
			a = slab.position+Vector2(13,0)
		for k in 6:
			sedges.append(Vector3(a.x+2.6*k-6,a.y+.88,r(4.,13.)*(1.-.113*k)))
	for i in 62:
		dust.append(Vector4(r(0,880),r(0,515),r(24,84),r(1.6,5.6)))

func _draw() -> void:
	var feet := air.hero+Vector2(0,18)
	if air.sealed:
		var near := 1.-smoothstep(19.,62.,air.hero.distance_to(air.bench))
		glow(air.bench-Vector2(0,13),54,"ffe1a7",.16+.31*near)
	for stalk in sedges: _sedge(stalk,feet)
	for i in dust.size():
		var grain := dust[i]
		var roll := air.gust_clock*2.87+i
		var offset := Vector2(-air.gust_clock*grain.z+7.*sin(roll*.77),17.*sin(roll*.52)-8.*cos(roll))
		var a := (Vector2(grain.x,grain.y)+offset).posmodv(Vector2(880,515))-Vector2(40,32)
		if a.x< -18 or a.x>818 or a.y< -17 or a.y>468: continue
		var size := grain.w*(1.34 if i%7==1 else .86)
		var v := .73+.26*sin(roll*1.23)
		var delta := Vector2(-1.+.81*air.press(a),-.23+.45*cos(roll))*size
		var k := (.36+.59*air.sample(a))*v*smoothstep(22.,61.,a.distance_to(air.hero))
		var shade := CORAL if i%4==0 else DEW
		var nose := a+delta
		var mid := a.lerp(nose,.51)
		var n := delta.orthogonal()*(.11+.102*absf(sin(roll)))
		marks.mark([a,mid+n,nose,mid-n*.69],Color(shade,k))
		if i%7==1 and k>.44:
			glow(a,13,"ffeaa1",.34*k)
	marks.finish(self)

func _sedge(stalk: Vector3,feet: Vector2) -> void:
	var a := Vector2(stalk.x,stalk.y)
	var gust := air.sample(a)
	var force := air.press(a)
	var h := stalk.z*lerpf(.15,1.,smoothstep(9.,34.,feet.distance_to(a)))
	if stalk.y>air.platforms[2].end.y: h *= 1.-.63*air.last
	var twist := .28*sin(a.x*2.42)
	var bend := -.23-.87*gust+twist+.87*force
	var tip := a+Vector2(bend,-1.02+.39*gust+.25*absf(force))*h
	var center := a+Vector2(.35*bend+.19,-.63+.15*gust)*h
	var leaf := SEA.lerp(INK,.41+.39*sin(stalk.x*3.27))
	var light := leaf.lerp(Color("86c080"),.32+.24*cos(stalk.z*2.3))
	var n := Vector2(.72+stalk.z*.041,0)
	marks.face([a-n,center-n*.68,center+n*.68,a+n],[INK,leaf,leaf,INK])
	var shoulder := center.lerp(tip,.48)+Vector2(.39,-.5)
	marks.face([center-n*.68,shoulder-n*.52,shoulder+n*.44,center+n*.68],[leaf,leaf,light,leaf])
	marks.face([shoulder-n*.52,tip-n*.29,tip+n*.29,shoulder+n*.44],[leaf,leaf,light,light])
	marks.mark([a+n*.83,center+n*.58,center+n*.13],Color(light,.77))
	if cos(stalk.x*1.34)<-.25: return
	var k := tip+Vector2(-.52+twist+.41*force,-.27+.15*gust)*h
	var q := tip.lerp(k,.58)
	var wing := (tip-k).orthogonal()*.22
	var seed := CORAL.lerp(WAX,.53+.39*cos(stalk.x*.84))
	marks.face([tip-n*.28,q-wing,k,q+wing],[Color("aa4462"),seed,seed.lerp(DEW,gust),WAX])
	if stalk.z>14.:
		marks.mark([tip-n*.28,q+wing*.71,k],Color(DEW,.51))
		marks.mark([tip,q-wing*.81,q+wing*.33],Color(CORAL,.73))

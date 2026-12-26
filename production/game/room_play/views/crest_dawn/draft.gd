extends "res://rooms/plains/p06/visual/paint.gd"
## Split plumes ride the permanent lift, even with the shutter closed.
## All stems bend along the authored vector and die away at its bounds.
const Weather = preload("weather.gd")
const Strokes = preload("../causeway_dawn/strokes.gd")
const STEM := Color("285877")
const WHITE := Color("fffacb")
const DEW := Color("91fcdf")
var marks := Strokes.new()
var air: Weather

func _draw() -> void:
	var area := air.draft
	var skew := air.flow.x/absf(air.flow.y)
	var x0 := area.get_center().x
	var t := air.clock
	var inside := area.has_point(air.hero)
	var visibility := 1. if inside else .67 if air.sealed else .88
	for j in 23:
		var k := fposmod(j*.6173,.999)
		var distance := (area.size.y+48.)*fposmod(j*.371+t*(.396+.073*sin(j*33.)),1.)-24.
		var a := Vector2(x0+skew*(distance-area.size.y*.5),area.end.y-distance)
		a.x += (k-.5)*area.size.x*.85+5.8*sin(t*2.4+j)
		var margin := (a-area.position).min(area.end-a)
		var edge := minf(margin.x,margin.y)
		if edge<2.: continue
		var weight := smoothstep(2.,24.,edge)*visibility
		var size := minf(24.+10.*sin(j*7.),edge*1.63)
		var span := (1.11+.53*cos(j*9.24))*smoothstep(1.,8.,edge)
		var flex := minf(3.4,size*.12)*cos(t*2.78+j)
		_plume(a,size,span,flex,weight,j%3==0)
		if j%5==1 and weight>.25:
			glow(a,23,"d4ffdd",.46*weight)
	marks.finish(self)

func _plume(a: Vector2,size: float,span: float,bend: float,weight: float,split: bool) -> void:
	var n := air.flow.orthogonal()
	var q := a-air.flow*size*.55
	var m := Vector2.ZERO
	var soft := Color(STEM,0.)
	var base := soft
	var border := n*.74
	var light := Color(DEW,0.)
	for i in range(1,7):
		var u := i/6.
		var p := a+air.flow*((u-.55)*size)+n*(bend*sin(TAU*u))
		var side := n*(span*sin(PI*u)*u*1.1)
		var dark := Color(STEM,weight*u)
		var tint := Color(DEW.lerp(WHITE,u),weight*minf(1.,u*1.67))
		marks.face([q-m*1.73,p-side*1.73,p+side*1.62,q+m*1.62],[base,dark,dark,base])
		marks.face([q-m*1.73,p-side*1.73,p-side*1.73-border,q-m*1.73-border],[base,dark,soft,soft])
		marks.face([q+m*1.62,p+side*1.62,p+side*1.62+border,q+m*1.62+border],[base,dark,soft,soft])
		marks.face([q-m,p-side,p+side*.85,q+m*.85],[light,tint,tint,light])
		if split and i==5:
			var barb := p+n*span*2.74-air.flow*(size*.21)
			marks.mark([barb,q,p],Color(STEM,weight*.89))
			marks.mark([barb-n*.63,q-n*.17,p],tint)
		q = p
		m = side
		base = dark
		light = tint

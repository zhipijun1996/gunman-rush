extends "../dawn/vista.gd"
## The high western lip and the low tower gate see different sides of the same
## sunlit field. The outer swells slope away from the open throat of the nest.
const Strokes = preload("../causeway_dawn/strokes.gd")
var brush := Strokes.new()

func landscape() -> void:
	sky(Vector2(1308,224),Vector2(.36,.28),.855)
	wash(Rect2(-100,0,3600,480),Color("1664833d"),Color("ffddb100"))
	_bank(0,232,.071,.58,Color("eef6fae3"))
	mill(453,450,.177,.36,Vector2(.16,.20))
	mill(3064,664,.248,.48,Vector2(.14,.18))
	mill(2861,645,.115,.39,Vector2(.14,.18))
	_bank(2,323,.081,.78,Color("f8f8ffdf"))
	_bank(3,509,.093,1.01,Color("fff9fb"))
	wash(Rect2(-50,465,3500,582),Color("8ab69900"),Color("37778d"))
	glow(Vector2(1560,630),466,"ffeac0",.27)
	_shafts()

func _bank(index: int,horizon: float,grade: float,scale_y: float,tint: Color) -> void:
	var drift: Vector2 = travel*Dawn.PARALLAX[index]
	var tex: Texture2D = Dawn.BANKS[index]
	var height := tex.get_height()*scale_y
	var uv := PackedVector2Array()
	var start := maxi(0,floori((view.position.x-drift.x+232)/32.))
	var stop := mini(125,ceili((view.end.x-drift.x+368)/32.))
	var previous := Vector2.ZERO
	var foot := Vector2.ZERO
	var colour := Color.WHITE
	for i in range(start,stop+1):
		var x := i*32.-300.
		var y := horizon+grade*(x-1300)
		if index==3:
			# Lift the last wave clear of the hoppers' jump crests. Near the
			# doors the same brush falls back to the turf near the camera.
			y -= 167.*smoothstep(740,1390,x)*(1.-smoothstep(1730,2420,x))
		var top := Vector2(x,y)+drift
		var f := Wind.field(x,y+150.,clock)-.5
		var crest := top+Vector2(-17.,8.)*f*(.84+index*.24)
		var below := top+Vector2(0,height)
		var fresh := tint.lerp(tint*Color("dbdeff"),.19-f*.32)
		if i>start:
			var u := i/125.
			brush.face([previous,crest,below,foot],[colour,fresh,tint,tint])
			uv.append_array([Vector2(u-.008,0),Vector2(u,0),Vector2(u,1),Vector2(u-.008,1)])
		previous = crest
		foot = below
		colour = fresh
	brush.finish(self,uv,tex.get_rid())

func _shafts() -> void:
	for j in range(-10,12):
		var slope := j*.122+.026*sin(clock*.47+j*11.)
		var a := sun+Vector2(slope,1)*51.
		var b := sun+Vector2(slope,1)*1110.
		var band := Vector2(61+43*sin(j*7.53),0)
		var bright := Color(Color("fff1b5"),.077+.037*cos(clock*.52+j*7.))
		var dim := Color(bright,0)
		brush.face([a,a+band*.16,b+band,b],[dim,bright,dim,dim])
	brush.finish(self)

extends "pigment.gd"
## Two lengths of the village wicker windlass, seen for the last time.
func _draw() -> void:
	rng.seed = 958
	for column in [667,727]:
		var a := Vector2(column,-6)
		var b := Vector2(column,82)
		stroke(a,b,6.6,Color("6f5b6a"))
		stroke(a,b,4.2,Color("b08d81"))
		for i in range(0,86,4):
			var p := a+Vector2(0,i)
			stroke(p-Vector2(1.8,1),p+Vector2(1.8,1),2.6,Color("e2bc93"))
			mark(p-Vector2(1.9,1.4),p+Vector2(1,.6),1.5,Color("f3dcc2"))
		for i in 3:
			var p := b-Vector2(.3,6+i*2)
			stroke(p-Vector2(4,.6),p+Vector2(4,.6),2,Color("624554"))
			stroke(p-Vector2(3.2,1),p+Vector2(2,-.4),1.4,Color("d7ab81"))
	flush()
	_bank()
	_blades()
	flush()

func _bank() -> void:
	# A last patch of sun on the bank behind the hollow, then the wind
	# runs out of tall grass. None of this lip has a ruled or hard edge.
	for layer in 3:
		var last := Vector2(454,200)
		for x in range(454,1160,5):
			var t := smoothstep(490,1095,x)
			var level := 219+layer*13+10*cos(.015*x+layer)+7*sin(.02*x)+64*t*t
			var p := Vector2(x,minf(level,273))
			var far := Vector2(0,54)
			var hue := Color("df8b83").lerp(Color("6e9e98"),.45+.4*sin(x*.014+layer*4.))
			var tint := hue.lerp(Color("ffdf9e"),.6-.21*layer)
			two(last,p,p+far,last+far,Color(tint,.66),Color("476b8100"))
			last = p
			for i in 8:
				var start := p+Vector2(r(-6,4),r(1,34))
				var end := start+Vector2(r(10,29),r(-17,-3))
				streak(start,end,r(1.8,5.6),Color(hue,r(.24,.58)),r(-.6,2.5))
				var shine := Color("ff9a84") if chance(.53) else Color("fff1bc")
				streak(end.lerp(start,.27),end,r(.7,2.4),Color(shine,r(.23,.71)))
	light(Vector2(820,208),Vector2(383,181),Color("ffddae7d"))

func _blades() -> void:
	for i in range(504,1149,2):
		var at := Vector2(i+r(-1,1),272)
		var height := (17+5*sin(i*.05)+6*cos(i*.017))*(1.-smoothstep(999,1120,i))
		var end := at+Vector2(r(4,18),-r(.39,1.12)*height)
		var c := Color("275660").lerp(Color("759466"),.5+.43*sin(i*.018))
		mark(at,end,r(1.2,4.1),Color(c,.91))
		mark(at+Vector2(-1,0),end-Vector2(0,1),r(.6,1.7),Color("e1b270c1"))
		if chance(.28):
			streak(end,end+Vector2(r(3,8),r(-3,0)),r(.8,2.3),Color("ffd39ecd"))
	for tuft: Vector3 in [Vector3(514,270,.87),Vector3(573,270,.61),Vector3(695,270,.58),Vector3(824,270,.4),
			Vector3(924,270,.3),Vector3(1088,270,.55),Vector3(1131,270,.39),Vector3(523,78,.54),
			Vector3(557,78,.29),Vector3(612,78,.21)]:
		var h := Vector2(92,58)*tuft.z
		draw_set_transform(Vector2(tuft.x,tuft.y),0,Vector2(-1,1))
		sprite("props/meadow",Rect2(648,545,584,372),Rect2(-h.x*.62,-h.y*.93,h.x,h.y))
		reset()

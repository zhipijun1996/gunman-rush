extends "../dawn/vista.gd"
## A silhouette of the town rises out of the far bank. The wind in the
## meadow, the tea steam and the mill all come from the receiving hall.
const Strokes = preload("../causeway_dawn/strokes.gd")
const ORIGIN := Vector2(660,316)
const DEPTH := Vector2(.415,.32)
var marks := Strokes.new()

func landscape() -> void:
	sky(ORIGIN,DEPTH,.92)
	wash(Rect2(-500,-120,2770,386),Color("1356765f"),Color("5196b000"))
	_row(0,Vector2(-480,348),Vector2(.91,.89),Color("f8f8ffc4"))
	_village()
	_row(1,Vector2(-180,481),Vector2(.84,.92),Color("fff8f6cf"))
	mill(515,764,.165,.44,Dawn.PARALLAX[2])
	mill(255,761,.266,.37,Dawn.PARALLAX[2])
	_row(2,Vector2(-674,628),Vector2(.94,.94),Color("fff3e7e4"))
	mill(351,1008,.265,.48,Dawn.PARALLAX[3])
	_row(3,Vector2(-287,822),Vector2(.86,.92),Color("fffaffed"))
	_row(4,Vector2(-371,982),Vector2(.87,.97),Color("ecfaff"))
	rays(sun,1310,.093)
	if view.end.y>994:
		wash(Rect2(-150,990,2300,510),Color("31739300"),Color("163e5aeb"))
	if view.end.y>975 and view.position.x<760: _well()

func _row(index: int,origin: Vector2,k: Vector2,tint: Color) -> void:
	# Draw the visible fringe with a single texture binding. Its lower
	# edge stays fixed to the slope as the crests bow to the west.
	var cloth: Texture2D = Dawn.BANKS[index]
	var base: Vector2 = origin+travel*Dawn.PARALLAX[index]
	var h := Vector2.DOWN*cloth.get_height()*k.y
	if base.y>view.end.y+28 or base.y+h.y<view.position.y: return
	var pitch := 24.*k.x
	var start := maxi(0,floori((view.position.x-base.x-46)/pitch))
	var stop := mini(125,ceili((view.end.x-base.x+46)/pitch))
	var prev: Vector2
	var prev_color: Color
	var uv := PackedVector2Array()
	for i in range(start,stop+1):
		var root := base+Vector2(i*pitch,0)
		var bend := Wind.field(root.x,root.y+155,clock)-.5
		var tip := root+Vector2(-17,10)*bend*(.79+index*.22)
		var hue := tint.lerp(tint*Color("d5dcff"),.19-bend*.36)
		if i>start:
			var u := i*.008
			marks.face([prev,tip,root+h,root+h-Vector2(pitch,0)],[prev_color,hue,tint,tint])
			uv.append_array([Vector2(u-.008,0),Vector2(u,0),Vector2(u,1),Vector2(u-.008,1)])
		prev = tip
		prev_color = hue
	marks.finish(self,uv,cloth.get_rid())

func _village() -> void:
	var drift := travel*Vector2(.181,.255)
	if not view.intersects(Rect2(Vector2(-166,231)+drift,Vector2(828,433))): return
	for i in 17:
		var x := i*43.-66.
		var hotel := i in [4,10,13]
		var y := 427.+sin(i*5.3)*26+(x-400.)*.21
		var base := Vector2(x,y)+drift
		if not view.grow(185).has_point(base): continue
		var width := 13. if hotel else 19.+6*sin(x)
		var roof := 63. if hotel else 19.+5*sin(x)
		var wall := Color("886577").lerp(Color("e9bb93"),i*.036)
		wall.a = .41 if hotel else .27
		if hotel: base.y -= 37
		wash(Rect2(base-Vector2(width,0),Vector2(2*width,169)),wall,Color(wall,0))
		wash(Rect2(base+Vector2(-width,0),Vector2(width*.65,128)),Color(wall,.13),Color(wall,0))
		var ridge := base-Vector2(0,roof)
		p([base-Vector2(width+4,0),ridge,base+Vector2(width+4,0)],wall)
		l(ridge,base+Vector2(width+3,0),"ffefb7a0",1.2)
		for j in 3:
			box(base.x+(j-1)*width*.47-1.6,base.y+6,3.2,8,"ffdc9eaa")
		if hotel:
			dot(ridge,2.1,"ffc89298")
			l(ridge,ridge-Vector2(0,13),wall,1.4)
			dot(base+Vector2(0,21),5.6,"ffdd9792")
			ring(base+Vector2(0,21),5.9,wall,1.35)
			box(base.x-width-3,base.y+26,2*width+6,3,wall)
			box(base.x-width-3,base.y+26,2*width+6,1,"ffeda97c")
			for side in [-1,1]: box(base.x+side*width*.75,base.y+32,2,30,"6b637842")
			draw_arc(base+Vector2(0,47),3,PI,TAU,8,Color("81697861"),5,true)
			wash(Rect2(base+Vector2(-5,47),Vector2(10,44)),Color("81697861"),Color("81697800"))
		else: box(base.x-8,base.y-18,5,10,wall)

func _well() -> void:
	# The old organ pipes continue below the sill at the P18 seam. Their
	# reflections turn gold where the draft catches the open shaft.
	var drift := travel*Vector2(.04,.065)
	var center := Vector2(427,1440)+drift
	glow(center,429,"ffd694",.31)
	for i in 8:
		var a := Vector2(398+28*i,956)
		var b := a+Vector2(-242+7*sin(.7*clock+i),548)
		var w := Vector2(16 if i%3 else 48,0)
		var light := Color(Color("ffedb2"),.13+.065*cos(clock*.83+6.8*i))
		var clear := Color(light,0)
		draw_polygon([a,a+w,b+w*1.9,b],[clear,clear,light,clear])
	glow(center,247,"ffdf94",.28)

extends RefCounted
## Chaff caught in P05's two updrafts. The zone supplies both the clock
## and the ends of the stroke, even when the camera can't see the grille.

# Cross-section, from the bright head to the trailing edge.
const CURVE := [0.,.59,.95,.95,.59,0.]
const OPACITY := [0.,.99,.91,.65,.33,0.]
static var path := PackedVector2Array()
static var edge := PackedVector2Array()
static var shade := PackedColorArray()
static var glints := PackedColorArray()

static func paint(c: Node2D, bounds: Rect2, t: float) -> void:
	var view := c.get_global_transform_with_canvas().affine_inverse()*c.get_viewport_rect()
	if not view.intersects(bounds): return
	# Share scratch space across strokes. The fringe includes the full
	# length of a pair and its widest sideways excursion.
	if path.is_empty():
		path.resize(CURVE.size())
		edge.resize(CURVE.size())
		shade.resize(CURVE.size())
		glints.resize(CURVE.size())
	var fringe := view.grow_individual(70.,44.,70.,4.)
	var count := ceili(bounds.get_area()/2950.)
	var phase := bounds.position.dot(Vector2(.013,.007))
	var height := bounds.size.y
	var center := bounds.get_center().x
	var half := bounds.size.x*.5-4.
	for i in count:
		# Unequal intervals across the mouth and along the climb.
		var seed := i+phase
		var side := 2.*fposmod(seed*.7548777,1.)-1.
		var weight := .5+.5*sin(seed*7.83)
		var speed := 155.+74.*weight+18.*sin(seed*11.4)
		var age := fposmod(seed*.5698403+t*speed/(height+48.),1.)
		var rise := (height+48.)*(age-.036*sin(TAU*age))
		if not fringe.has_point(Vector2(center+side*half,bounds.end.y-rise)): continue
		var roll := rise*.024-1.7*t+phase+side*3.
		var light := .78+.20*cos(roll+seed)
		var span := 13.+weight*16.+7.*cos(roll)
		_stroke(c,bounds,side,rise,roll,span,light)
		if i%3 == 0:
			# A smaller flake sheds from the same curl and trails it.
			var split := (1.-side*side)*.079*sin(seed*1.3)
			_stroke(c,bounds,side+split,rise-14.-7.*sin(seed),roll-.45,span*.44,light*.85)

static func _stroke(c: Node2D, box: Rect2, side: float, rise: float, roll: float, span: float, light: float) -> void:
	if rise < 0. or rise-span > box.size.y: return
	var gain := 1.-side*side
	var half := box.size.x*.5-4.
	var center := box.get_center().x
	var size := .94+span*.037
	var curl := span*.125*sin(roll*1.3+side*11.)
	var sun := clampf((859.-center-side*half)*.04,-1.,1.)*size*.72
	var backlight := 1.-smoothstep(390.,720.,box.end.y-rise)
	for j in CURVE.size():
		var bend: float = CURVE[j]
		var distance := span*j/(CURVE.size()-1)
		var h := clampf(rise-distance,0.,box.size.y)
		var turn := roll-distance*.018
		# Gather above each wheel. At the lip the filaments peel out
		# towards the sun, disappearing inside the field's actual edge.
		var drift := gain*(16.*sin(turn)+7.*sin(2.15*turn+side*7.))
		if h < 80.: drift += (1.-smoothstep(0.,80.,h))*(signf(side)*.5-side)*32.
		if h > box.size.y-86.: drift += (1.-smoothstep(0.,86.,box.size.y-h))*side*gain*46.
		var x := center+clampf(side*half+drift+curl*bend,-half,half)
		var y := box.end.y-h
		var alpha: float = light*OPACITY[j]
		if h < 12.: alpha *= smoothstep(0.,12.,h)
		if h > box.size.y-32.: alpha *= smoothstep(0.,32.,box.size.y-h)
		path[j] = Vector2(x,y)
		edge[j] = Vector2(x+sun*bend,y)
		shade[j] = Color(.08,.4,.47,alpha*(.34+.27*backlight))
		glints[j] = Color(.94,1.,.94,alpha)
	c.draw_polyline_colors(path,shade,size*1.53,true)
	c.draw_polyline_colors(edge,glints,size*.9,true)

extends "res://rooms/plains/p06/visual/paint.gd"

const LAND = preload("res://level.gd")
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const Bank = preload("res://ground_bank.gd")

var w
var sky_length := PackedFloat32Array([0.])
var pressure := 0.0
var at_edge := 0.0
var burst_start := -60
var burst_edge := 0.0
var touching := false
var all_room := false
var stems: Array[Vector3] = []
var tufts: Array[Vector3] = []

func setup(world) -> void:
	w = world
	for i in range(1,LAND.SKY.size()):
		sky_length.append(sky_length[-1]+LAND.SKY[i-1].distance_to(LAND.SKY[i]))
	all_room = str(w.args.get("pan","0")) == "1"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Cache the rock, brushwork and joinery once in their own world.
	var still := SubViewport.new()
	still.size = Vector2i(3400,1176)
	still.world_2d = World2D.new()
	still.transparent_bg = true
	still.disable_3d = true
	still.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(still)
	var bank := Bank.new()
	bank.texture_filter = texture_filter
	still.add_child(bank)
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	var canvas := Sprite2D.new()
	canvas.material = blend
	canvas.texture = still.get_texture()
	canvas.centered = false
	canvas.show_behind_parent = true
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(canvas)
	rng.seed = 95412
	for f in LAND.FLOORS:
		var x: float = f.x+6
		while x < f.y-3:
			var height: float = r(4,11)*(1.+.27*sin(x*.053))
			stems.append(Vector3(x,f.z,height))
			x += r(4,11)
		for i in range(int(f.x)+25,int(f.y)-9,94):
			var base := minf(i+r(-20,60),f.y-9)
			tufts.append(Vector3(base,f.z,r(13,27)))
	for a in [Vector3(770,518,32),Vector3(192,518,39),Vector3(1591,842,36),
			Vector3(1949,568,39),Vector3(2489,568,33),Vector3(2580,568,28),
			Vector3(2729,768,41),Vector3(3096,768,37),Vector3(3175,768,25)]:
		tufts.append(a)

func _process(_delta: float) -> void:
	if w: _roof_clearance(w.player.position-Vector2(0,18))
	queue_redraw()

func _draw() -> void:
	if not w: return
	var view := Rect2(w.camera-Vector2(495,302),Vector2(990,604))
	var time: float = w.tick/60.
	_sky_wind(time)
	var hero: Vector2 = w.player.position+Vector2.DOWN*18
	for a in tufts:
		var root := Vector2(a.x,a.y+1)
		if not all_room and not view.has_point(root): continue
		var gust := Wind.field(root.x,root.y,time)
		var step := smoothstep(10.,63.,hero.distance_to(root-Vector2(13,0)))
		var h := a.z*(.42+.58*step)
		var size := Vector2(h*1.74,h*(1.16-.27*gust))
		var basis := Transform2D(Vector2.RIGHT,Vector2(.54*(gust-.33),1),root)
		draw_set_transform_matrix(basis)
		sprite("props/meadow",Rect2(648,545,584,372),Rect2(-size*Vector2(.77,.94),size))
	reset()
	for a in stems:
		var root := Vector2(a.x,a.y+.3)
		if not all_room and not view.has_point(root): continue
		var gust := Wind.field(a.x,a.y,time)
		var h := a.z*(.32+.68*smoothstep(8.,34.,hero.distance_to(root)))
		var tip := root+Vector2(-.19-gust*1.04,-1.17+gust*.54)*h
		var knee := root.lerp(tip,.47)+Vector2(h*.22,0)
		var reed := Color("236069").lerp(Color("72a384"),gust)
		p([root+Vector2.LEFT,knee+Vector2.LEFT,tip,knee+Vector2.RIGHT,root+Vector2.RIGHT],reed)
		if h > 6.9:
			var end := tip+Vector2(-.69, .4*gust-.24)*h
			slash(tip,end,1.42,Color("f28b88").lerp(Color("fff3bd"),gust*gust),-.6)
			l(tip,end,"ffefc997",.65)

# Both ends of the 24 px head edge count. A steep or vertical face can
# be closer to a temple than the ceiling directly above the player.
func _roof_clearance(head: Vector2) -> void:
	var gap := 28.
	var half := Vector2(12,0)
	for i in range(1,LAND.SKY.size()):
		var a: Vector2 = LAND.SKY[i-1]
		var b: Vector2 = LAND.SKY[i]
		if head.x < a.x-40 or head.x > b.x+40 or head.y > maxf(a.y,b.y)+28:
			continue
		var nearest := Geometry2D.get_closest_points_between_segments(head-half,head+half,a,b)
		var distance := nearest[0].distance_to(nearest[1])
		if distance >= gap: continue
		gap = distance
		var q := nearest[1]
		# Parallel overlaps have many solutions. Center the ripple on the head.
		if a.y == b.y: q.x = clampf(head.x,a.x,b.x)
		at_edge = sky_length[i-1]+a.distance_to(q)
	pressure = 1.-smoothstep(0.,28.,gap)
	if gap < .5 and not touching:
		burst_start = w.tick
		burst_edge = at_edge
		touching = true
	elif gap > 4.:
		touching = false

# Follow the polyline by arc length. Never project through a corner or
# grow a stroke past a room entrance.
func _sky_point(s: float) -> Vector2:
	var i := clampi(sky_length.bsearch(s),1,sky_length.size()-1)
	var u := inverse_lerp(sky_length[i-1],sky_length[i],s)
	return LAND.SKY[i-1].lerp(LAND.SKY[i],clampf(u,0.,1.))

func _thread(center: float, span: float, bow: float, offset: float, tint: Color, width: float) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 25:
		var u := i/12.-1.
		var s := center+u*span
		if s < 0 or s > sky_length[-1]: continue
		var normal := (_sky_point(s+5)-_sky_point(s-5)).normalized().orthogonal()
		var weight := 1.-u*u
		points.append(_sky_point(s)+normal*(offset+weight*bow))
		colors.append(Color(tint,tint.a*weight))
	if points.size()>1: draw_polyline_colors(points,colors,width,true)

func _sky_wind(time: float) -> void:
	if pressure > 0:
		var pulse := sin(6.*time)
		var drift := (1.-pressure)*8.
		_thread(at_edge-5,64,4.+pulse,-1.+drift,Color("416272",pressure*.82),2.5)
		_thread(at_edge+8,54,2.-pulse,-3.-drift,Color("7babaf",pressure*.88),1.8)
		_thread(at_edge,50,3.,-2.,Color("fffce0",pressure*pressure),1.7)
	var age: float = (w.tick-burst_start)/(60.*.22)
	if age < 0. or age >= 1.: return
	for side in [-1,1]:
		var center: float = burst_edge+side*(13.+74.*(1.-(1.-age)*(1.-age)))
		_thread(center,24,2.+6.*age,1.,Color("345364",.84*(1.-age)),3.2)
		_thread(center,21,2.+6.*age,1.5,Color("f2fffa",1.-age),1.8)

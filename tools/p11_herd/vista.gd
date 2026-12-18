# The route descends through the swathes and comes up into the light by the rack.
extends Node2D

const Wind := preload("res://rooms/plains/p06/visual/wind.gd")
const SKY := preload("res://rooms/plains/dawn/meadows.png")
const MILL := preload("res://rooms/plains/dawn/props/mill.png")
const BANK := [
	preload("res://rooms/plains/p06/visual/bank0.png"),
	preload("res://rooms/plains/p06/visual/bank1.png"),
	preload("res://rooms/plains/p06/visual/bank2.png"),
	preload("res://rooms/plains/p06/visual/bank3.png")
]
# Heights at 200 px intervals. Long, open western slopes; two saddles on
# the east bank. Stagger the furrows so only one catches the sun at a time.
const CONTOUR := [
	[355,367,405,380,329,362,421,430,397,334,304,346,415,514,522,500,550,580],
	[424,435,407,374,395,483,567,538,505,461,432,423,469,532,596,560,501,470],
	[459,529,542,510,444,435,470,539,599,569,527,520,545,615,664,694,653,598],
	[575,533,524,558,594,625,706,769,738,646,616,636,712,749,765,693,727,788]
]
# Top of the paint in each source strip, sampled every 100 px.
const CROP := [
	[128,125,129,121,110,129,138,128,127,156,192,219,239,262,251,222,211,203,192,171,164,157,136,91,90,101,112,131,165,202,209],
	[105,122,145,181,211,224,232,214,166,135,87,62,62,88,132,172,183,203,214,205,187,181,156,131,85,73,64,85,109,152,214],
	[195,181,145,109,97,64,37,49,96,149,188,219,238,209,189,150,132,90,71,71,86,87,93,124,177,210,223,222,204,142,106],
	[130,66,59,72,85,114,162,222,249,211,195,131,66,44,47,88,109,130,166,188,185,195,195,160,108,75,71,65,61,89,147]
]
const TRAVEL := [Vector2(.32,.4),Vector2(.24,.31),Vector2(.17,.225),Vector2(.105,.14)]
const SCALE_Y := [.63,.81,.96,1.22]
const MILLS := [
	# layer, x, scale, veil, angle
	[0,866,.115,.45,.72], [0,1865,.124,.35,.15],
	[1,529,.267,.74,.33], [1,2157,.328,.75,-.24], [1,2390,.155,.48,.12],
	[3,1510,.231,.42,.28]
]

var world
var full := false
var haze := _haze()
var sky := Node2D.new()
var layers: Array[Node2D]
var vanes: Array[Node2D]
var time := 0.0

func setup(w) -> void:
	world = w
	full = w.args.get("pan","0") == "1"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sky)
	sky.draw.connect(_sky)
	for j in BANK.size():
		var layer := Node2D.new()
		layers.append(layer)
		add_child(layer)
		for m in MILLS:
			if m[0] != j: continue
			var tower := Node2D.new()
			tower.position = Vector2(m[1],_sample(CONTOUR[j],m[1]/200.)-626*m[2])
			tower.scale = Vector2.ONE*m[2]
			tower.modulate = Color(.95,.97,1,m[3])
			layer.add_child(tower)
			tower.draw.connect(_mill.bind(tower))
			var vane := Node2D.new()
			vanes.append(vane)
			tower.add_child(vane)
			vane.draw.connect(_sails.bind(vane))
		if j == 1:
			var clock := Node2D.new()
			clock.scale = Vector2.ONE*.84
			clock.position = Vector2(2807,481)
			layer.add_child(clock)
			clock.draw.connect(_clock.bind(clock))
		var grass := Node2D.new()
		layer.add_child(grass)
		grass.draw.connect(_swell.bind(grass,j))

func _process(_delta: float) -> void:
	var travel := Vector2.ZERO if full else Vector2(world.camera.x,world.camera.y)-Vector2(1510,420)
	time = world.tick / 60.
	sky.position = travel*Vector2(.51,.47)
	for j in layers.size():
		layers[j].position = travel*TRAVEL[j]
		layers[j].get_child(-1).queue_redraw()
	for i in vanes.size():
		var m: Array = MILLS[i]
		vanes[i].rotation = m[4]-time*(.19+.018/m[2])-.059*sin(1.5*time+m[1])

func _sample(values: Array, u: float) -> float:
	var last := values.size()-1
	var i := clampi(floori(u),0,last-1)
	return cubic_interpolate(values[i],values[i+1],values[maxi(i-1,0)],values[mini(i+2,last)],u-i)

func _sky() -> void:
	for i in 85:
		var x := 40.*i
		var uv := PackedVector2Array()
		var xy := PackedVector2Array()
		for b in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			var u: float = x+b.x*40
			var ridge := 400.+123.*smoothstep(1720,2640,u)-46.*smoothstep(850,0,u)
			var column := u*.47 + 74.*smoothstep(925,1500,u)
			uv.append(Vector2(1.-column/1672.,b.y))
			xy.append(Vector2(u,ridge+(b.y*941.-354.)*1.55))
		sky.draw_polygon(xy,[Color.WHITE],uv,SKY)

func _mill(tower: Node2D) -> void:
	tower.draw_texture_rect_region(MILL,Rect2(-207,-250,352,954),Rect2(96,26,352,954))

func _sails(vane: Node2D) -> void:
	vane.draw_texture_rect_region(MILL,Rect2(-433,-433,866,866),Rect2(504,10,976,976))

# Clock-house at the east pass. The two wings borrow the mill's slate,
# timbers and warm window arches. Their roofs slip behind the dial.
func _clock(c: Node2D) -> void:
	c.modulate = Color(.96,.96,1,.72)
	for wing: int in [-1,1]:
		c.draw_set_transform(Vector2.ZERO,0,Vector2(wing,1))
		for i in 3:
			var x := 22.+33*i
			var y := 54.+6*i+12*wing
			c.draw_texture_rect_region(MILL,Rect2(x,y,36,87),Rect2(222,564,152,391))
			c.draw_polygon([Vector2(x-3,y),Vector2(x+33,y+7),Vector2(x+33,y-11),Vector2(x-3,y-17)],
				[Color("efd2ba")],[Vector2(.142,.251),Vector2(.23,.251),Vector2(.22,.207),Vector2(.174,.207)],MILL)
			c.draw_line(Vector2(x,y-17),Vector2(x+33,y-11),Color("ffcd87"),1.7,true)
		var k := .129+.015*wing
		c.draw_texture_rect_region(MILL,Rect2(Vector2(109,51+12*wing)-Vector2(207,250)*k,Vector2(352,954)*k),Rect2(96,26,352,954))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_texture_rect_region(MILL,Rect2(-55,-100,94,239),Rect2(96,26,352,954))
	c.draw_texture_rect_region(MILL,Rect2(-68,-4,116,185),Rect2(96,341,352,639))
	for i in 2:
		var a := Vector2(-25+49*i,-5)
		c.draw_line(a,a+Vector2(0,-29),Color("654363"),2,true)
		c.draw_circle(a+Vector2(0,-28),2.3,Color("ffbf78"))
		c.draw_line(a+Vector2(0,-26),Vector2(0,-34),Color("6d5265"),1.3,true)
	c.draw_circle(Vector2.ZERO,25,Color("412e4b"),true,-1,true)
	c.draw_circle(Vector2.ZERO,22,Color("eda878"),true,-1,true)
	c.draw_circle(Vector2.ZERO,20,Color("4f4561"),true,-1,true)
	c.draw_arc(Vector2.ZERO,24,PI,TAU*.88,30,Color("ffe490"),1.4,true)
	c.draw_arc(Vector2.ZERO,11,0,TAU,32,Color("af7a69"),.85,true)
	for i in 12:
		var v := Vector2.from_angle(i*TAU/12)
		c.draw_line(v*13,v*18,Color("ffcd88"),2.6 if i%3==0 else 1.2,true)
	c.draw_polyline([Vector2(0,-16),Vector2.ZERO,Vector2(-6,9)],Color("ffe696"),2.1,true)
	c.draw_circle(Vector2.ZERO,2.7,Color("ffd17b"),true,-1,true)

func _haze() -> GradientTexture2D:
	var light := GradientTexture2D.new()
	light.width = 96
	light.height = 96
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(.5,.5)
	light.fill_to = Vector2(1,.5)
	var stops := Gradient.new()
	stops.offsets = PackedFloat32Array([0,.29,.67,1.])
	stops.colors = PackedColorArray([Color.WHITE,Color("ffffffbe"),Color("ffffff38"),Color("ffffff00")])
	light.gradient = stops
	return light

func _swell(g: Node2D, j: int) -> void:
	var cam: Vector2 = world.camera-g.global_position
	var start := 0 if full else maxi(0,floori((cam.x-428)/25))
	var end := 136 if full else mini(136,ceili((cam.x+428)/25))
	var last_top: Vector2
	var last_base: Vector2
	var last_color: Color
	for i in range(start,end+1):
		var x := i*25.
		var y := _sample(CONTOUR[j],x/200.)
		var u := x/3400.
		var scale_y: float = SCALE_Y[j]
		var rim := _sample(CROP[j],u*30.)
		var gust := 2.*Wind.field(x,y-80*(4-j),time)-1.
		var top := Vector2(x,y-rim*scale_y)+Vector2(-14,8)*gust*scale_y
		if i == 0 or i == 136: top.x = x
		var base := Vector2(x,y+(BANK[j].get_height()-rim)*scale_y)
		var tint := Color("aec5e4").lerp(Color.WHITE,.66+gust*.40)
		var shade := Color("a7c4e7")
		if i>start and (full or (maxf(last_base.y,base.y)>cam.y-225 and minf(last_top.y,top.y)<cam.y+225)):
			var a := u-1./136
			g.draw_polygon([last_top,top,base,last_base],[last_color,tint,shade,shade],
				[Vector2(a,0),Vector2(u,0),Vector2(u,1),Vector2(a,1)],BANK[j])
		last_top = top
		last_base = base
		last_color = tint

	# Pockets of fog in the troughs slowly reveal the moving sails.
	for i in range(-1,8):
		var x := 111.+i*532.+j*88.-42.*sin(time*.45+i)
		var y := _sample(CONTOUR[j],clampf(x/200.,0,17))+74.
		if not full and (absf(cam.x-x)>805 or absf(cam.y-y)>378): continue
		var mist := Color("fff1c6") if j==0 else Color("ffd0aa") if j==1 else Color("cde6dd")
		mist.a = .31+.07*cos(i*5.+time+j)
		g.draw_texture_rect(haze,Rect2(x-400,y-136,800,272),false,mist)

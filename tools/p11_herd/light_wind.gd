extends Node2D

const LAND = preload("res://level.gd")
const WIND = preload("res://rooms/plains/p06/visual/wind.gd")
const DUSK := Color("17204c")
const SUN := Color("ffdea1")
const LIGHT := Color("fff5c2")
const PEACH := Color("ff9381")
const AIR := [LIGHT,LIGHT,LIGHT,SUN,PEACH]

var w
var body: CanvasItem
var t := 0.
var feet := Vector2.ZERO
var view := Rect2()
var radial: Texture2D
var veil: Texture2D
var shade := Node2D.new()
var rng := RandomNumberGenerator.new()
var motes: Array[Vector4] = []
var bursts: Array[Dictionary] = []
var whole := false

func setup(world) -> void:
	w = world
	whole = w.args.get("pan","0") == "1"
	body = w.player.get_node("PlayerBody")
	z_as_relative = false
	z_index = 3
	shade.z_as_relative = false
	shade.z_index = 1
	shade.draw.connect(_shadows)
	add_child(shade)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rng.seed = 691
	for i in 63:
		motes.append(Vector4(rng.randf()*999,rng.randf()*650,rng.randf_range(34.,113.),rng.randf()*TAU))
	var glow := Image.create(64,64,false,Image.FORMAT_RGBA8)
	var umbra := Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var uv := Vector2(x,y)/63.
			var edge := minf(uv.x,1.-uv.x)
			var a := pow(maxf(0.,1.-(2.*uv-Vector2.ONE).length_squared()),3.6)
			glow.set_pixel(x,y,Color(1,1,1,a))
			umbra.set_pixel(x,y,Color(1,1,1,pow(1.-uv.y,1.7)*smoothstep(0.,.04+.27*uv.y,edge)))
	radial = ImageTexture.create_from_image(glow)
	veil = ImageTexture.create_from_image(umbra)

func _light(p: Vector2) -> float:
	# Project several shafts through passing gaps in the cloud cover.
	var u := (p.x-.49*p.y+58*t)*.015
	var sun := .56+.27*sin(u)+.17*cos(u*1.63-.53*t)
	for e in LAND.BOARDS:
		var d: float = p.y-e.z
		if d<=0 or d>=222: continue
		var x := p.x-.49*d
		sun *= 1.-smoothstep(-6,15,minf(e.y-x,x-e.x))*(1.-d/222.)
	return sun

func after() -> void:
	t = w.tick/60.
	var actor: Vector2 = w.player.position
	feet = actor+Vector2(0,18)
	view = Rect2(-110,-110,3620,1395) if whole else Rect2(w.camera-Vector2(431,258),Vector2(862,516))
	# Only tint this CanvasItem. Preserve feedback, flash and child FX.
	var tint := Color(.89,.94,1.06).lerp(Color(1.11,1.035,.975),_light(actor))
	for b in w.beasts.herd:
		if b.deck.disabled: continue
		var q: Vector2 = feet-b.p
		var v := (1.-smoothstep(0.,64.,absf(q.y+100)))*(1.-smoothstep(105.,153.,absf(q.x)))
		tint += Color(-.03,.09,.11,0)*v
	body.self_modulate = tint
	for i in range(bursts.size()-1,-1,-1):
		if t-bursts[i].born>.54: bursts.remove_at(i)
	for ev in w.events:
		if ev.kind in ["jump","land","load"]:
			var p := Vector2(ev.x,ev.y)+Vector2(0,16)
			for j in (11 if ev.kind=="land" else 7):
				var v := Vector2(rng.randf_range(-145,129),-rng.randf_range(42,106))
				bursts.append({"p":p,"v":v,"born":t,"tilt":rng.randf()*PI})
	queue_redraw()
	shade.queue_redraw()

func _spot(n: Node2D, p: Vector2, r: Vector2, color: Color) -> void:
	n.draw_texture_rect(radial,Rect2(p-r,r*2),false,color)

func _shadows() -> void:
	for p in [Vector2(2178,568),Vector2(1367,360),LAND.RACK+Vector2(0,29)]:
		if view.has_point(p): _spot(shade,p+Vector2(4,0),Vector2(29,4),Color(DUSK,.74))
	# Penumbra widens with distance from each ledge. Keep the moving
	# shafts behind actors so their masks and warning colors stay solid.
	for e in LAND.BOARDS:
		if not view.intersects(Rect2(e.x-20,e.z,e.y-e.x+180,222)): continue
		var a := Vector2(e.x-6,e.z+10)
		var b := Vector2(e.y+6,e.z+10)
		var d := Vector2(.49,1)*212
		shade.draw_polygon([a,b,b+d+Vector2(40,0),a+d-Vector2(40,0)],[Color(DUSK,.32)],
			[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],veil)
		_spot(shade,(a+b)*.5,Vector2(.69*(e.y-e.x),31),Color(DUSK,.18))
	var shaft := TAU/.015
	var offset := fposmod(shaft*.25-58*t,shaft)
	for i in range(-3,10):
		var p := Vector2(shaft*i+offset,0)
		if p.x+620<view.position.x or p.x-140>view.end.x: continue
		var a := _light(p)
		for j in 2:
			var mid := p+Vector2(.49,1)*(437+91*sin(.71*t+p.x*.013))
			var tail := p+Vector2(.49,1)*975
			var h := Vector2(112 if j==0 else 29,0)
			var delta := Vector2(49*j,0)
			var c := Color(SUN,a*(.097 if j==0 else .059))
			var dim := Color(SUN,0.)
			var r := mid+delta
			shade.draw_polygon([p+delta,r,r-h],[dim,c,dim])
			shade.draw_polygon([r-h,r,tail+delta],[dim,c,dim])
			var rim := r+h*.26
			shade.draw_polygon([p+delta,r,rim],[dim,c,dim])
			shade.draw_polygon([rim,r,tail+delta],[dim,c,dim])
	# Catch the wind on the thin warm line of the actual landing surface.
	for e in LAND.FLOORS+LAND.BOARDS:
		var count := ceili((e.y-e.x)/152.)
		for i in count:
			var u := (i+.5+.31*sin(e.x+i-.73*t))/count
			var p := Vector2(lerpf(e.x,e.y,u),e.z)
			if not view.grow(96).has_point(p): continue
			var v := WIND.field(p.x,p.y,t)*_light(p)
			_spot(shade,p,Vector2(93,41),Color(SUN,v*.41))
			_spot(shade,p,Vector2(51,4),Color(LIGHT,v*.62))

func _grain(p: Vector2, turn: float, r: float, c: Color) -> void:
	var v := Vector2.from_angle(turn)*r
	var h := v.orthogonal()*(.14+.13*absf(sin(turn*2)))
	if r<2.4:
		draw_line(p-v,p+v,c,.94,true)
	else:
		draw_colored_polygon([p-v,p+h,p+v,p-h*.66],c)
		draw_line(p-v,p+h,Color(LIGHT,c.a*.81),.81,true)

func _air() -> void:
	for i in motes.size():
		var m := motes[i]
		var near := i%6 == 0
		var wave := sin(t*1.57+m.w)
		var spin := sin(t*4.3+m.w)
		var q := Vector2(m.x-m.z*t*(1.68 if near else 1.)+wave*15,m.y+wave*17+sin(t*2.4+m.w*7)*9)
		q -= (w.camera-Vector2(1700,588))*(.13 if near else -.05)
		var x := view.position.x+fposmod(q.x-view.position.x,999)
		while x < view.end.x:
			var y := view.position.y+fposmod(q.y-view.position.y,650)
			while y<view.end.y:
				var p := Vector2(x,y)
				var a := smoothstep(27,74,p.distance_to(feet-Vector2(0,18)))*(.55+.25*wave+.17*spin)
				var r := (.95+m.z*.013)*(2.7 if near else 1.)
				if i%5==1: _spot(self,p,Vector2.ONE*12,Color(LIGHT,a*.53))
				_grain(p,.51*spin-.13,r,Color(AIR[i%5],a))
				y += 650
			x += 999

func _draw() -> void:
	if not radial: return
	if w.player.is_on_floor():
		_spot(self,feet+Vector2(4,1),Vector2(26,4),Color(DUSK,.86))
	_air()
	for b in bursts:
		var age: float = t-b.born
		var drag := (1.-exp(-2.9*age))/2.9
		var p: Vector2 = b.p+b.v*drag+Vector2(-98*(age-drag),age*age*46)
		if not view.has_point(p): continue
		var a := (1.-smoothstep(.18,.54,age))*smoothstep(11.,23.,p.distance_to(feet))
		_grain(p,b.tilt+age*8,2+b.tilt*.67,Color(PEACH.lerp(LIGHT,b.tilt/PI),a))

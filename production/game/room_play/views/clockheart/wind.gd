extends Node2D
## Late pass in PlayScenery, under characters, warnings and mechanisms.
## Each sample depends on replay time, never on the preceding rendered frame.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const Silk = preload("wind_silk.gd")
const CREAM := Color("fff3bd")
const APRICOT := Color("ffb165")
const PETAL := Color("fa8773")
const INK := Color("15132d")
const PERIOD := Vector2(1100,660)

var ribbons: Array[Silk]
var slabs: Array[Rect2]
var walls: Array[PackedVector2Array]
var seeds: Array[Vector4]
var lamp: Vector2
var dial: Vector2
var spot: Texture2D
var clock: float
var clip: Rect2
var camera: Vector2
var body := Vector2.INF
var speed: Vector2
var planted: bool

func build(data: Dictionary, room: FixedWorldRoom, halo: Texture2D, _veil: Texture2D) -> void:
	spot = halo
	slabs.assign(room.platforms)
	walls = preload("../../terrain.gd").contours(data)
	lamp = FixedWorldProvider.point(data.entrance.right)-Vector2(0,159)
	dial = FixedWorldProvider.rect(data.ledges[0]).get_center()-Vector2(0,23)
	var weight := FixedWorldProvider.rect(data.solids[10]).position
	var pillar := FixedWorldProvider.rect(data.solids[7])
	ribbons = [
		Silk.new(weight+Vector2(0,34),313,33,1.9),
		Silk.new(weight+Vector2(0,24),416,46,.27),
		Silk.new(Vector2(1038,125),633,74,2.4),
		Silk.new(Vector2(1242,1280),413,47,4.3),
		Silk.new(Vector2(pillar.position.x,pillar.end.y-14),381,49,1.32),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1206
	for i in 92:
		seeds.append(Vector4(rng.randf()*PERIOD.x,rng.randf()*PERIOD.y,
			rng.randf_range(34,85),rng.randf_range(1.5,4.6)))

func animate(t: float, view: Rect2, travel: Vector2, hero: Node2D) -> void:
	clock = t
	clip = view.grow(26)
	camera = travel
	body = Vector2.INF
	planted = false
	if is_instance_valid(hero) and hero.is_visible_in_tree():
		body = to_local(hero.global_position)
		if hero is PlayerMotor:
			speed = hero.velocity
			planted = hero.grounded_contact()
	queue_redraw()

func _glow(p: Vector2, radius: Vector2, ink: Color, strength: float) -> void:
	draw_texture_rect(spot,Rect2(p-radius,radius*2),false,Color(ink,strength))

func _porch() -> void:
	# Pool light on the stairs and the plane behind the cloak. Its axis
	# stays on the actual lamp even as the camera pulls away.
	var flame := .54+.21*sin(clock*3.9)+.13*sin(clock*7.1)+.09*sin(clock*9.6)
	var base := lamp+Vector2(0,156)
	_glow(lamp,Vector2(195,218),APRICOT,.30+.09*flame)
	_glow(lamp,Vector2(73,96),CREAM,.46+.14*flame)
	_glow(lamp,Vector2(30,43),Color("fffde0"),.65+.21*flame)
	var lit := Color(APRICOT,.18+.045*flame)
	var dim := Color(APRICOT,0)
	for s in [-1,1]:
		draw_polygon([lamp,lamp+Vector2(8*s,0),base+Vector2(100*s,16),base+Vector2(0,16)],
			[lit,dim,dim,lit])
	_glow(base-Vector2(0,37),Vector2(148,174),Color("fab47d"),.36+.07*flame)
	_glow(base,Vector2(138,63),Color("ffcf89"),.33)
	_glow(base+Vector2(0,20),Vector2(129,10),CREAM,.57)
	for i in 12:
		var u := fposmod(.17*i+clock*(.12+.008*i),1.)
		var p := base+Vector2((48-31*u)*sin(i*2.7+u*3.7),-u*134)
		if body.distance_squared_to(p)<950: continue
		draw_line(p,p+Vector2(1,2),Color(CREAM,.68*sin(PI*u)),1.36,true)

func _gleam() -> void:
	# Rolling highlights only on true top edges.
	for r in slabs:
		var y := r.position.y
		if y<=80 or y<clip.position.y-40 or y>clip.end.y+40: continue
		var count := ceili(r.size.x/182.)
		for i in count:
			var u := (i+.5+.3*sin(clock*.98+i*4.6+y))/count
			var p := Vector2(r.position.x+r.size.x*u,y)
			if not clip.grow(76).has_point(p): continue
			var f := Wind.field(p.x,y,clock)
			_glow(p,Vector2(96,43),APRICOT,.32*f)
			_glow(p,Vector2(58,5),CREAM,.72*f)
	# Grazing light caught by the curved brass above the arch.
	var cheek := lamp+Vector2(-202,-375)
	if clip.grow(220).has_point(cheek):
		var arc := .5+.5*sin(clock*.72)
		_glow(cheek+Vector2(17*arc,0),Vector2(146,219),APRICOT,.11+.13*arc)

func _open(p: Vector2) -> bool:
	for slab in slabs:
		if slab.has_point(p): return false
	for wall in walls:
		if Geometry2D.is_point_in_polygon(p,wall): return false
	return true

func _chaff(p: Vector2, i: int, size: float) -> void:
	if not _open(p) or dial.distance_squared_to(p)<16400: return
	var dist := body.distance_to(p)
	if dist<28: return
	# A passing coat parts the lightest chaff. No stored wake to survive
	# teleport, rewind or a room change.
	if dist<86:
		var push := (1.-smoothstep(28,86,dist))*clampf(speed.length()/430,0,1)
		p += (p-body).normalized()*push*13
		if not _open(p): return
	var crest := Wind.field(p.x,p.y,clock)
	var spin := sin(clock*4.8+i)
	var fade := (.36+.18*sin(clock*2.3+i)+.38*crest)*smoothstep(29,78,dist)
	var drift := Vector2(-1.-.71*crest,.52*spin-.25)*size
	var ink := PETAL if i%5==1 else CREAM
	var w := size*(.16+.14*absf(spin))
	if w<.63:
		draw_line(p,p+drift,Color(ink,fade),.77,true)
		return
	var centre := p+drift*.49
	var n := drift.orthogonal().normalized()*w
	draw_colored_polygon([p,centre+n,p+drift,centre-n*.63],Color(ink,fade))
	draw_line(centre+n*.65,p+drift,Color(CREAM,fade),.84,true)
	if crest>.63:
		_glow(centre,Vector2(20,13),CREAM,(crest-.63)*fade)

func _air() -> void:
	for i in seeds.size():
		var m := seeds[i]
		var near := i%8==0
		var a := Vector2(m.x,m.y)-camera*(.16 if near else -.037)
		a.x += -clock*m.z*(1.81 if near else 1.)+11*sin(clock*1.52+i)
		a.y += 14*sin(clock*1.8+i)+17*sin(clock*.78+i)
		var start := a+((clip.position-a)/PERIOD).ceil()*PERIOD
		var x := start.x
		while x<clip.end.x:
			var y := start.y
			while y<clip.end.y:
				_chaff(Vector2(x,y),i,m.w*(2.24 if near else 1.))
				y += PERIOD.y
			x += PERIOD.x

func _draw() -> void:
	_gleam()
	if clip.grow(240).has_point(lamp): _porch()
	for ribbon in ribbons:
		if clip.intersects(ribbon.bounds): ribbon.paint(self,clock)
	_air()
	if planted:
		_glow(body+Vector2(-2,19),Vector2(23,3.8),INK,.84)

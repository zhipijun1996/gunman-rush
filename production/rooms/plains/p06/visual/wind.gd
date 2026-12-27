extends Node2D

# A long swell carries several faster ripples, from right to left.
static func field(x: float, y: float, t: float) -> float:
	var ridge := x + 0.36*y + 152.0*t
	return 0.50 + 0.29*sin(ridge*0.0108) + 0.14*sin(ridge*0.023 + y*0.006 - t*0.62) + 0.07*sin(x*0.052 + t*5.9 + y*0.026)

const CORAL := Color("f67479")
const PEACH := Color("ffaf87")
const CREAM := Color("fff5c1")
const JADE := Color("86ffeb")
const STEM := Color("225861")
const REED := Color("499380")
const NEST := Vector2(1183,538)

var rng := RandomNumberGenerator.new()
var grass: Array[Dictionary] = []
var seeds: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var wakes: Array[Dictionary] = []
var halo: Texture2D
var hero: Vector2
var camera: Vector2
var view: Rect2
var t: float
var last_tick := -1
var stride := 0.0
var last_wave := {}
var bell_states := {}
var strikes := {}
var home := false
var _faces := preload("faces.gd").new()

func _setup(g: Dictionary) -> void:
	rng.seed = 3542
	# Low downy tufts only on earth and the two bell landings.
	for i in g.poly.size():
		if i not in [2,3,4,5,7,11]: continue
		var poly: Array = g.poly[i]
		for j in poly.size():
			var a = poly[j]
			var b = poly[(j+1)%poly.size()]
			if a[1]!=b[1] or b[0]-a[0]<68 or a[1]<650: continue
			for k in range(14, int(b[0]-a[0])-4, 8):
				var x: float = a[0]+k+rng.randf_range(-2.5,2.5)
				var h := rng.randf_range(5,12)*(0.8+0.21*sin(x*.083))
				if i in [7,11]: h *= .69
				grass.append({ "p":Vector2(x,a[1]+1.4), "h":h, "seed":rng.randf(), "pink":rng.randf() })
	for i in 67:
		seeds.append({ "p":Vector2(rng.randf()*1100,rng.randf()*660), "phase":rng.randf()*TAU,
			"speed":rng.randf_range(30,83), "size":rng.randf_range(1.5,4.7) })
	var radial := Image.create(48,48,false,Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var d := Vector2(x-23.5,y-23.5).length()/24.0
			radial.set_pixel(x,y,Color(1,1,1,pow(maxf(0,1-d),3.1)))
	halo = ImageTexture.create_from_image(radial)

func _scatter(p: Vector2, v: Vector2, life: float, color: Color, size: float, star := false) -> void:
	bursts.append({ "p":p, "v":v, "born":t, "life":life, "color":color,
		"size":size, "star":star, "spin":rng.randf()*TAU })

func _wake(p: Vector2, push: float, reach: float) -> void:
	wakes.append({ "p":p, "born":t, "push":push, "reach":reach })

func _foot(p: Vector2, count: int, scale: float, slide: float) -> void:
	for i in count:
		var sign_x := -1 if i%2 else 1
		var vel := Vector2(sign_x*rng.randf_range(52,146)+slide,-rng.randf_range(40,101))*scale
		_scatter(p+Vector2(5*sign_x,-2), vel, rng.randf_range(.28,.55), [PEACH,CREAM,CORAL][i%3],rng.randf_range(2.7,5.7))

func _bell(g: Dictionary, s: Dictionary, side: String) -> void:
	var info: Dictionary = s[side]
	var previous: int = bell_states.get(side,-1)
	bell_states[side] = info.state
	if strikes.has(side) and (t-strikes[side].born >= .175 or info.state == 0):
		strikes.erase(side)
	if info.state != 1:
		last_wave.erase(side)
		return
	var bell := Vector2(g[side].bell[0],g[side].bell[1])
	if previous == 0:
		# Recoil can already have reversed the velocity-based facing this tick.
		var facing := signf(bell.x-hero.x)
		strikes[side] = {"a":hero+Vector2(17*facing,1), "b":bell, "born":t}
	var p: Vector2 = info.wave
	if not last_wave.has(side) and info.age < .1:
		_wake(bell+Vector2(0,40),0,108)
		for i in 18:
			var dir := Vector2.from_angle((i+rng.randf())*TAU/18)
			_scatter(bell+dir*12, dir*rng.randf_range(116,305)+Vector2(0,-74), rng.randf_range(.53,1.03),
				[JADE,CREAM,PEACH,CORAL][i%4], rng.randf_range(4,8))
	var drag: Vector2 = last_wave.get(side,p)-p
	if drag.length_squared() > 2 and drag.length_squared() < 1600:
		var drift := drag.normalized()
		var spread := drift.orthogonal()*rng.randf_range(-64,64)
		_scatter(p+drag*.5, drift*43+spread, rng.randf_range(.19,.42), CREAM if s.tick%4==1 else JADE, rng.randf_range(3,7))
	last_wave[side] = p

func advance(g: Dictionary, s: Dictionary) -> void:
	if last_tick == s.tick: return
	if not halo: _setup(g)
	if last_tick < 0 or s.tick != last_tick+1:
		wakes.clear()
		bursts.clear()
		last_wave.clear()
		bell_states.clear()
		strikes.clear()
		home = false
		stride = 0
		rng.seed = 232423
	last_tick = s.tick
	t = s.time
	hero = s.hero
	for i in range(bursts.size()-1,-1,-1):
		if t-bursts[i].born > bursts[i].life: bursts.remove_at(i)
	for i in range(wakes.size()-1,-1,-1):
		if t-wakes[i].born > .49: wakes.remove_at(i)
	var foot := hero+Vector2(0,18)
	var speed: float = s.velocity.x
	if s.landed:
		var power := clampf(s.prev_v.y/540.0,.46,1.27)
		_foot(foot,roundi(8*power),power,-speed*.15)
		_wake(foot,0,57*power)
		stride = 0
	elif s.jump:
		var origin: Vector2 = foot-s.velocity/60.0
		_foot(origin,6,.79,-speed*.38)
		_wake(origin,-speed*.002,44)
	elif s.floor and absf(speed)>40:
		stride += absf(speed)/60.0
		if s.tick%3==0: _wake(foot,signf(speed),29)
		if stride>32:
			stride = fmod(stride,32.0)
			_foot(foot-Vector2(6*signf(speed),0),2,.57,-speed*.48)
	else:
		stride = 0
	if s.recoil:
		var push := Vector2(s.prev_v-s.velocity).normalized()
		_wake(foot,push.x,74)
		for i in 7:
			var dir := push.rotated(rng.randf_range(-1.36,1.36))
			_scatter(hero+dir*20,dir*rng.randf_range(76,216), rng.randf_range(.23,.52), PEACH if i%2 else CREAM, rng.randf_range(3.2,6))
	for side in ["L","R"]: _bell(g,s,side)
	if s.phase=="home" and not home and s.age<.1:
		home = true
		# Keep the space above the beak clear for the handoff.
		for i in 8:
			var dir := Vector2.UP.rotated(rng.randf_range(.78,1.24) * (-1 if i%2 else 1))
			_scatter(NEST+dir*23,dir*rng.randf_range(127,273)+Vector2(10,-64),
				rng.randf_range(.42,.74), CORAL if i%3 else PEACH, rng.randf_range(3.8,5.6))

func present(s: Dictionary) -> void:
	camera = s.center
	view = s.view
	queue_redraw()

func _glow(p: Vector2, size: float, col: Color) -> void:
	_faces.submit(self)
	draw_texture_rect(halo,Rect2(p-Vector2.ONE*size*.5,Vector2.ONE*size),false,col)

func _petal(p: Vector2, delta: Vector2, w: float, c: Color) -> void:
	if delta.length_squared() < .04 or w < .035: return
	if w<.68 or delta.length_squared()<4.:
		_faces.submit(self)
		draw_line(p,p+delta,c,maxf(.48,w*1.17),true)
		return
	var mid := p+delta*.46
	var n := delta.orthogonal().normalized()*w
	_faces.fill([p,mid+n, p+delta,mid-.46*n],c)
	if w>1.32:
		_faces.submit(self)
		draw_line(p,mid+n*.78,Color(CREAM,c.a*.64),.76,true)

func _meadow() -> void:
	var clip := view.grow(28)
	for tuft in grass:
		var p: Vector2 = tuft.p
		if not clip.has_point(p): continue
		var gust := field(p.x,p.y,t)
		var press := 0.0
		var push := 0.0
		if hero.distance_squared_to(p)<90000:
			for wake in wakes:
				var delta: Vector2 = p-wake.p
				if absf(delta.y)>26 or absf(delta.x)>wake.reach: continue
				var age: float = t-wake.born
				var weight: float = (1-delta.length()/wake.reach)*exp(-age*6.6)
				if weight>press:
					press = weight
					push = (wake.push if wake.push!=0 else signf(delta.x))*weight
		# The boots remain readable even while the player stands still.
		var h: float = tuft.h*lerpf(.21,1.,smoothstep(12.,39.,hero.distance_to(p-Vector2(6,10))))
		if h<2.4: continue
		var sway := sin(t*5+p.x*.07+tuft.seed*.7)*.12
		var tip := p+Vector2(-.39-1.20*gust+sway+push*1.36,-1.29+gust*.58+press*.57)*h
		var mid := Vector2(p.x+(-.19+push*.45)*h, lerpf(p.y,tip.y,.55))
		var c := STEM if tuft.seed<.5 else REED
		_faces.fill([p-Vector2(1.6,0),mid-Vector2(.68,0),tip,mid+Vector2(1.12,0),p+Vector2(.8,0)],c)
		if tuft.pink>.46:
			var color := CORAL.lerp(PEACH,tuft.seed).lerp(CREAM, gust*gust*.85)
			_petal(tip,Vector2(-.57,-.22+sway+.27*gust)*h,h*.118,color)

# Sparse chaff lifts as the crest passes the stalk, including between actions.
func _lift() -> void:
	var clip := view.grow(90)
	for tuft in grass:
		if tuft.seed < .83 or tuft.pink < .4 or not clip.has_point(tuft.p): continue
		var p: Vector2 = tuft.p
		var phase := (p.x+.36*p.y+152.*t)*.0108
		var u := fposmod(phase-1.1,TAU)*.57
		if u>1.: continue
		var v := Vector2(-13-55*u,-tuft.h-26*u+sin(6*u)*4)
		var fade := sin(PI*u)*smoothstep(26.,56.,hero.distance_to(p+v))
		var c := PEACH if tuft.pink>.77 else CREAM
		_petal(p+v,Vector2(-6.,3.2*sin(9*u)),1.21,Color(c,.82*fade))

func _air() -> void:
	var clip := view.grow(28)
	for i in seeds.size():
		var seed := seeds[i]
		var phase: float = seed.phase
		var near := i%8==0
		var parallax := .17 if near else -.035
		var drift: Vector2 = seed.p-(camera-Vector2(1450,850))*parallax
		drift += Vector2(-seed.speed*t*(2.1 if near else 1.)+sin(t*1.52+phase)*11,sin(t*1.8+phase)*13+sin(t*.7+phase)*20)
		var x := clip.position.x+fposmod(drift.x-clip.position.x,1100)
		while x<clip.end.x:
			var y := clip.position.y+fposmod(drift.y-clip.position.y,660)
			while y<clip.end.y:
				var p := Vector2(x,y)
				var gust := field(x,y,t)
				var fade := smoothstep(33.,95.,p.distance_to(hero))*(.49+.20*sin(t*2.2+phase)+gust*.27)
				var spin := sin(t*4.8+phase)
				var h: float = seed.size*(2.6 if near else 1.)
				var delta := Vector2(-1-.55*gust,.63*spin-.20)*h
				var c: Color = [CORAL,CREAM,CREAM,PEACH,CREAM][i%5]
				if i%7==1: _glow(p,34,Color(CREAM,fade*.60))
				_petal(p,delta,h*(.14+.17*absf(spin)),Color(c,fade))
				y += 660
			x += 1100

func _strike(hit: Dictionary) -> void:
	var life: float = (t-hit.born)/.175
	var fade := 1.-smoothstep(.23,1.,life)
	var a: Vector2 = hit.a
	var b: Vector2 = hit.b
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 13:
		var u := lerpf(.66*life*life,1.,i/12.)
		var p := a.lerp(b,u)+Vector2.UP*sin(PI*u)*(5.+3.*life)
		var col := CREAM.lerp(JADE,smoothstep(.26,.94,u+.27*life))
		points.append(p)
		colors.append(Color(col,fade*smoothstep(12.,17.,hero.distance_to(p))))
	draw_polyline(points,Color(STEM,.50*fade),3.65,true)
	draw_polyline_colors(points,colors,1.9,true)
	_glow(b,32.,Color(JADE,.8*fade))

func _draw() -> void:
	if not halo: return
	_meadow()
	_lift()
	_air()
	_faces.submit(self)
	for hit in strikes.values(): _strike(hit)
	for item in bursts:
		var age: float = t-item.born
		var u: float = age/item.life
		var drag := (1.-exp(-2.9*age))/2.9
		var p: Vector2 = item.p+item.v*drag+Vector2(-42*(age-drag),age*age*(9 if item.life>1 else 52))
		if not view.grow(25).has_point(p): continue
		var h: float = item.size
		var fade := (1.-smoothstep(.43,1.,u))*smoothstep(13.,24.,hero.distance_to(p))
		var c: Color = Color(item.color,fade)
		if item.star:
			var ray := h*(.63+.34*sin(10*age+item.spin))
			_glow(p,39,Color(CREAM,fade*.64))
			_petal(p-Vector2(0,ray),Vector2(0,ray*2),1.42,c)
			_petal(p-Vector2(ray*.62,0),Vector2(ray*1.24,0),1.0,c)
		else:
			var turn := sin(item.spin+age*9)
			var dir := Vector2(item.v).normalized().lerp(Vector2.LEFT,smoothstep(.08,.61,age)).rotated(turn*.63)
			_petal(p,dir*h,h*(.19+.12*turn),c)
	_faces.submit(self)

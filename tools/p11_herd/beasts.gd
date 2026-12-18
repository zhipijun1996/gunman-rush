extends Node2D

# All positions in room pixels. p is the hoof line, and the back is
# always at p.y - 100, including the whole flight under the comb.
const Art = preload("res://herd_draw.gd")
const BACK := 100.0
const RUN := 260.0
const RIDE_STEPS := 30
const WIND_STEPS := 60
const BALE := Vector2(-72,-116)
const SPOTS := [
	[3100, 768, 2706],
	[2460, 568, 1990],
	[1210, 842, 1804],
	[180, 518, 664],
]
var w
var t := 0.0
var herd := []
var birds := []
var fx := []
var normal_layers: int
var art := Art.new()
var cargo := "barn"
var cargo_p := Vector2(2289,526)
var ride_steps := 0
var _release_p: Vector2
var _release_tick: int


func setup(world):
	w = world
	if w.wallet.claimed:
		cargo = "claimed"
	normal_layers = w.player.platform_floor_layers
	z_index = 2
	w.player.platform_on_leave = CharacterBody2D.PLATFORM_ON_LEAVE_DO_NOTHING
	for i in range(SPOTS.size()):
		var spot = SPOTS[i]
		var p := Vector2(spot[0], spot[1])
		var body := AnimatableBody2D.new()
		body.position = p - Vector2(0, BACK-2)
		body.collision_mask = 0
		var deck := _shape(body, Vector2(252,4))
		deck.one_way_collision = true
		deck.disabled = true
		add_child(body)
		w.passthrough(body)
		var a := _target(i, false)
		var d := signf(spot[2]-spot[0])
		_shape(a, Vector2(168,65), Vector2(-7*d,-39))
		_shape(a, Vector2(65,55), Vector2(91*d,-35))
		_shape(a, Vector2(90,18), Vector2(-19*d,-77))
		a.position = p
		var b := {
			"i":i, "p":p, "d":d, "home":p.x, "end":float(spot[2]),
			"state":"graze", "age":0.0, "body":body, "deck":deck, "target":a,
			"hay":0.0, "open":0.0, "stride":i*1.3, "on":false, "land":0.0,
			"flock":false, "ring":1.0, "hit":false, "returning":1.0,
		}
		herd.append(b)
		if i == 0:
			continue
		var bird := _target(i, true)
		_shape(bird, Vector2(49,32))
		bird.position = Vector2(1045,446) if i == 1 else p+Vector2(23,-94)
		birds.append({"i":i,"p":bird.position,"d":1.0,"target":bird,
			"state":"hover" if i == 1 else "perch", "age":0.0,
			"to":0.0, "from":bird.position})


func _target(i: int, bird: bool) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 2
	a.collision_mask = 0
	a.monitoring = false
	a.set_meta("i",i)
	a.set_meta("bird",bird)
	add_child(a)
	return a


func _shape(parent: Node, size: Vector2, at := Vector2.ZERO) -> CollisionShape2D:
	var c := CollisionShape2D.new()
	c.shape = RectangleShape2D.new()
	c.shape.size = size
	c.position = at
	parent.add_child(c)
	return c


func _state(b, name_):
	b.state = name_
	b.age = 0.0


func _event(b, kind, offset := Vector2.ZERO):
	w.event(kind, b.p+offset, {"i":b.i})


func _spray(p: Vector2, kind: String, v := Vector2.ZERO, length := 0.5):
	fx.append({"p":p, "kind":kind, "v":v, "age":0.0,"life":length})


func mechanism_shot(packet: Dictionary):
	var a = packet.collider
	if not a or not a.has_meta("i") or a.collision_layer == 0:
		return
	var i: int = a.get_meta("i")
	if a.get_meta("bird"):
		var bird = birds[i-1]
		_spray(bird.p,"feather")
		_flee(bird)
		_event(bird,"flee")
		return
	var b = herd[i]
	b.target.collision_layer = 0
	b.ring = 0.0
	_state(b,"deliver")
	_event(b,"bell",Vector2(49*b.d,-35))
	_spray(packet.hit_point,"flash")
	if i < 2:
		_flush(b)
	elif birds[i-1].state == "perch":
		_spill(birds[i-1], b)


func _flush(b):
	if b.flock:
		return
	b.flock = true
	_event(b,"flock")
	for j in range(5):
		_spray(b.p + Vector2(40*j-60,-45-j%2*18),"flock",
			Vector2(-520-j*32,-54-j%3*32),1.42)


func _paw(b):
	b.ring = 0.0
	_spray(b.p+Vector2(38*b.d,-6),"dust",Vector2(-86*b.d,-32))
	_event(b,b.state,Vector2(49*b.d,-35))


func _spook(b):
	var p: Vector2 = w.player.global_position
	if not w.player.is_on_floor() or absf(p.y+18-b.p.y)>2.0:
		return
	var dx: float = (p.x-b.home)*b.d
	if b.i < 2 and dx > 25:
		_flush(b)
	# From behind, give the traveller time for a deliberate shot at the bird.
	# From the front the first hoof scrape should be visible at ground level.
	if dx >= (118 if b.i < 2 else 40) and dx <= (600 if b.i < 2 else 422):
		_state(b,"paw")
		_paw(b)


func _step(b, dt: float):
	b.age += dt
	b.ring += dt
	b.land = maxf(0,b.land-dt)
	var prev: float = b.p.x
	match b.state:
		"graze":
			if b.returning < 1.0:
				b.returning = minf(1.0,b.returning+dt/0.4)
				if b.returning == 1.0:
					b.target.collision_layer = 2
			else:
				_spook(b)
		"paw":
			if b.age >= 0.43:
				_state(b,"ready")
				_paw(b)
		"ready":
			if b.age >= 0.27:
				b.hit = false
				_state(b,"charge")
				_event(b,"charge")
		"charge":
			b.p.x = move_toward(prev, b.end, dt*550)
			if b.p.x == b.end:
				_state(b,"brake")
				_spray(b.p+Vector2(80*b.d,-4),"dust",Vector2(86*b.d,-45))
		"brake":
			if b.age >= 0.62:
				b.target.collision_layer = 0
				_state(b,"circle")
		"circle":
			b.p.x = move_toward(prev,b.home,dt*340)
			if b.p.x == b.home:
				_state(b,"graze")
				b.target.collision_layer = 2
		"deliver":
			b.open = smoothstep(0.0,0.19,b.age)
			b.deck.disabled = b.open < 0.65
			b.p.x = move_toward(prev,b.end,dt*405)
			if b.i == 1 and b.p.x <= 2200 and b.hay == 0:
				b.hay = 1.0
				if cargo == "barn":
					cargo = "bale"
				_event(b,"load",BALE)
			if b.p.x == b.end and b.open == 1:
				_state(b,"dock")
				_event(b,"dock")
		"dock":
			if b.i == 1 and b.on:
				_state(b,"glide")
				_event(b,"mount")
		"glide":
			b.p.x = move_toward(prev,850.0,dt*RUN)
			if b.p.x == 850:
				b.deck.disabled = true
				_state(b,"sink")
				_event(b,"sink")
		"sink":
			b.open = 1.0 - smoothstep(0.0,0.45,b.age)
			if b.age > 0.55:
				_state(b,"gone")
		"gone":
			if cargo == "bale" and absf(w.player.position.x-b.end) > 160:
				_restock(b)
	var dist := absf(b.p.x-prev)
	b.stride += dist/22.0
	b.target.position = b.p
	b.body.position = b.p - Vector2(0,BACK-2)
	if dist > 1 and b.state in ["charge","deliver"] and fmod(b.stride,PI) < dist/22.0:
		_spray(b.p + Vector2(-42*b.d,-4),"dust",Vector2(-110*b.d,-33))


func _restock(b):
	# Clear the failed load only when the old wings have folded and the
	# player has left the boarding edge. Return visibly if the barn is in view.
	b.p.x = b.home
	b.hay = 0.0
	b.flock = false
	b.returning = 0.0 if w.camera.x + 400 >= 2250 else 1.0
	b.target.collision_layer = 2 if b.returning == 1.0 else 0
	ride_steps = 0
	cargo = "barn"
	cargo_p = Vector2(2289,526)
	_state(b,"graze")
	_event(b,"restock")


func _cargo_before():
	if cargo == "bale":
		cargo_p = herd[1].p + BALE
	elif cargo == "wind":
		var u := clampf(float(w.tick-_release_tick)/WIND_STEPS,0.0,1.0)
		cargo_p = _release_p.lerp(w.level.RACK,u) - Vector2(0,94*sin(PI*u))
		if u >= 1.0:
			cargo = "rack"
			cargo_p = w.level.RACK
			w.event("arrive",cargo_p,{"i":1})


func _ride(b):
	# Board/dock is stationary. Count actual supported glide ticks, including
	# re-landings, independent of input direction and platform velocity sync.
	if not b.on or b.state != "glide" or b.age == 0 or not b.hay:
		return
	ride_steps += 1
	if ride_steps == RIDE_STEPS:
		b.hay = 0.0
		_event(b,"unload",BALE)
		if cargo == "bale":
			cargo = "wind"
			_release_p = cargo_p
			_release_tick = w.tick


func _spill(r, b):
	# Seed trail keeps its direction even if the player crosses the bird.
	r.from = r.p
	r.d = signf(w.player.global_position.x-r.p.x)
	if r.d == 0:
		r.d = b.d
	r.to = clampf(w.player.global_position.x + 95*r.d, b.home-90,b.end+75)
	_state(r,"watch")
	_event(r,"bird")
	_spray(r.p,"grain",Vector2(r.to-r.p.x,b.p.y-r.p.y),1.15)


func _flee(r):
	r.target.collision_layer = 0
	_state(r,"flee")


func _fly(r, dt: float):
	var b = herd[r.i]
	r.age += dt
	match r.state:
		"perch":
			var reach := 0.0
			if b.state == "ready":
				reach = smoothstep(0.0,0.25,b.age)
			elif b.state in ["charge","brake"]:
				reach = 1.0
			r.p = b.p + Vector2(23+42*reach,-94+10*reach+sin(t*4.0)*2)
			r.target.collision_layer = 0 if b.state == "circle" else 2
		"hover":
			r.p = Vector2(1045+sin(3*t)*5,446+sin(6*t)*4)
		"watch":
			r.p = r.from + Vector2(18*r.d,-26)*smoothstep(0.0,0.32,r.age)
			if r.age >= 0.61:
				r.from = r.p
				_state(r,"dive")
		"dive":
			var progress := minf(1.0,r.age/0.26)
			r.p = r.from + Vector2(82*r.d*progress, (b.p.y-24-r.from.y)*progress*progress)
			if progress >= 1:
				_state(r,"peck")
		"peck":
			r.p += Vector2(dt*386*r.d,0)
			if r.p.x < b.home-96 or r.p.x > b.end+83:
				_flee(r)
		"flee":
			r.p += Vector2(r.d*210,-370)*dt
			if r.age>0.85:
				_state(r,"gone")
	r.target.position = r.p


func before():
	var dt: float = w.delta
	t += dt
	for j in range(fx.size()-1,-1,-1):
		fx[j].age += dt
		if fx[j].age >= fx[j].life:
			fx.remove_at(j)
	for b in herd:
		_step(b,dt)
	_cargo_before()
	for bird in birds:
		_fly(bird,dt)
	# At the leading wing the animal and the rider both travel at run
	# speed. Stop adding belt motion when already running at that speed.
	if w.args.get("sync","1") == "1":
		var mount = herd[1]
		var leading: bool = mount.p.x - w.player.global_position.x >= 60
		var running: bool = w.ctrl.router.sample_axes() < -0.98
		var match_speed: bool = mount.state=="glide" and mount.on and leading and running
		w.player.platform_floor_layers = 0 if match_speed else normal_layers


func _touches(at: Vector2, reach: Vector2) -> bool:
	var dist: Vector2 = (w.player.global_position-at).abs()
	return dist.x < 11+reach.x and dist.y < 17+reach.y


func after():
	var player = w.player
	var p: Vector2 = player.global_position
	var traces := []
	var flock := []
	for b in herd:
		var on: bool = not b.deck.disabled and player.is_on_floor() and absf(p.y+18-b.p.y+BACK)<2 and absf(p.x-b.p.x)<142
		if on and not b.on:
			b.land = 0.28
			_event(b,"board",Vector2(0,-BACK))
		b.on = on
		var tip := Vector2(b.p.x+110*b.d,b.p.y-39)
		if b.state == "charge" and not b.hit and _touches(tip,Vector2(16,22)):
			b.hit = w.hurt("horn", tip)
		traces.append([b.p.x,b.p.y,b.state])
	_ride(herd[1])
	w.log_extra.cargo = cargo
	w.log_extra.ride_steps = ride_steps
	for r in birds:
		var active: bool = r.state in ["hover","dive","peck"] or (r.state == "perch" and herd[r.i].state == "charge")
		if active and _touches(r.p,Vector2(16,11)):
			if w.hurt("bird",r.p) and r.i != 1:
				_flee(r)
		flock.append([r.p.x,r.p.y,r.state])
	w.log_extra.herd = traces
	w.log_extra.birds = flock
	queue_redraw()


func _draw():
	art.draw(self)

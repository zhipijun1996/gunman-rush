extends "paint.gd"
## Local ground response only. The ordinary actor renderer owns every
## body, charge, weapon effect, flash, death and recovery.
const Basket := preload("basket.gd")
const WARM := [Color("ffdb8f"),Color("fa8a75"),Color("fff0b7")]
const DROPS := [Color("81d7c9"),Color("eeb6a8"),Color("b2dce2")]
const CHAFF := [Color("ffbc61"),Color("ffda8d"),Color("c66546")]
var flecks := preload("res://game/room_play/views/causeway_dawn/strokes.gd").new()
var hero: PlayerMotor
var patrols: Array[EnemyActor] = []
var ledges: Array[Rect2] = []
var trails: Array[Dictionary] = []
var fall_speed := 0.
var last_impact := Vector2.ZERO
var impact_age := 1.
var impact_weight := 0.

func watch(room,player: PlayerMotor,controller: PlayerController,data: Dictionary) -> void:
	process_physics_priority = 7
	hero = player
	for entity: Dictionary in data.entities.values():
		if entity.definition_id!="terrain.polygon": continue
		var pts: Array = entity.properties.points
		for i in pts.size():
			var a := FixedWorldProvider.point(pts[i-1])
			var b := FixedWorldProvider.point(pts[i])
			if a.x<b.x and a.y==b.y:
				ledges.append(Rect2(a,Vector2(b.x-a.x,1.)))
	controller.landed.connect(_land)
	controller.died.connect(_clear)
	hero.repositioned.connect(_clear)
	for actor: EnemyActor in room.enemies.values():
		patrols.append(actor)
		actor.damageable.damaged.connect(_hurt.bind(actor))

func _clear() -> void:
	trails.clear()
	fall_speed = 0.
	impact_age = 1.
	impact_weight = 0.

func _feet() -> Vector2:
	return to_local(hero.to_global(Vector2(0,18)))

func _foot(actor: EnemyActor) -> Vector2:
	return to_local(actor.motor.global_position)+Vector2(0,actor.definition.collision_size.y*.5)

func _land() -> void:
	# Read the preceding free-fall sample. Crossing a door or settling
	# on the initial frame also emits landed, but has no moving straw.
	if fall_speed<115.: return
	var q := _feet()
	var on_basket := absf(q.y-Basket.ORIGIN.y)<1.1 and absf(q.x-Basket.ORIGIN.x-221.)<=233.
	var strength := clampf(fall_speed/hero.tuning.max_normal_fall_speed,.22,1.)
	if on_basket:
		last_impact = q
		impact_weight = strength
		impact_age = 0.
	trails.append({"origin":q,"age":0.,"weight":strength,"straw":on_basket,"drift":0.})

func _hurt(hit: Dictionary,actor: EnemyActor) -> void:
	var dir: Variant = hit.get("hit_direction",Vector2.ZERO)
	if not dir is Vector2 or not dir.is_finite(): return
	var drift := signf(dir.x) if absf(dir.x)>.05 else -float(actor.brain.direction)
	trails.append({"origin":_foot(actor),"age":0.,"weight":1. if actor.health.terminal else .55,
		"straw":false,"drift":drift,"actor":actor,"epoch":actor.health.epoch})

func _physics_process(delta: float) -> void:
	if impact_age<1.: impact_age += delta
	if hero:
		fall_speed = 0. if hero.is_on_floor() else maxf(0.,hero.velocity.y)
	for i in range(trails.size()-1,-1,-1):
		var trail := trails[i]
		trail.age += delta
		if trail.age>.49 or (trail.has("actor") and (not is_instance_valid(trail.actor)\
				or trail.actor.health.epoch!=trail.epoch)):
			trails.remove_at(i)

func _draw() -> void:
	if hero and hero.is_visible_in_tree() and hero.is_on_floor():
		_shadow(_feet(),12.,1.,true)
	for actor in patrols:
		if not is_instance_valid(actor) or not is_instance_valid(actor.motor): continue
		var foot := _foot(actor)
		var strength := 1.
		if actor.health.terminal:
			var remains := EnemyPresentationBinding.remains(actor.motor.get_node_or_null("Presentation"))
			if not remains or not remains.active or not remains.is_visible_in_tree(): continue
			foot = to_local(remains.global_position)
			strength = 1.-smoothstep(.75,1.5,remains.age)
		elif not actor.motor.is_visible_in_tree(): continue
		if strength>0.: _shadow(foot,actor.definition.collision_size.x*.54,strength,false)
	for trail in trails:
		if view.grow(59).has_point(trail.origin): _scatter(trail)
	flecks.finish(self)

func _shadow(foot: Vector2,w: float,strength: float,boot: bool) -> void:
	if not view.grow(74).has_point(foot): return
	for slab in ledges:
		if absf(foot.y-slab.position.y)>2. or foot.x<slab.position.x-w or foot.x>slab.end.x+w: continue
		var x := clampf(foot.x,slab.position.x,slab.end.x)
		var lo := maxf(x-w,slab.position.x)
		var hi := minf(x+w,slab.end.x)
		var base := Vector2(.5*(lo+hi),slab.position.y)
		if halo:
			if boot:
				var color := Color("ffd178").lerp(Color("ffad86"),smoothstep(710.,1780.,base.y))
				# Keep the centre at the sole when a foot crosses the lip.
				var left := maxf(x-52.,slab.position.x)
				var span := minf(x+52.,slab.end.x)-left
				var crop := Rect2(left-x+52.,0,span,104.)
				var texels := halo.get_size()/104.
				var src := Rect2(crop.position*texels,crop.size*texels)
				draw_texture_rect_region(halo,Rect2(left,base.y-5,span,16),src,Color(color,.41))
			draw_texture_rect(halo,Rect2(lo,base.y-3,hi-lo,7),false,Color(Color("200e29"),.78*strength))
		oval(base+Vector2(0,.48),(hi-lo)*.49,1.59,Color(Color("24182d"),.64*strength))
		return

func _scatter(trail: Dictionary) -> void:
	var a: Vector2 = trail.origin
	var t: float = trail.age
	var weight: float = trail.weight
	var spray := a.y>1110
	var palette := CHAFF if trail.straw else DROPS if spray else WARM
	var drift: float = trail.drift
	var count := 10 if trail.straw else 6 if drift!=0. else 4
	for i in count:
		var u := t/(.2+float((i*5)%6)*.041+.053*weight)
		if u>=1.: continue
		var side := float(i%2)*2.-1.
		if drift!=0.: side = -drift if i%3==0 else drift
		var height := (6.+float((i*7)%5)*3.2)*(.38+.73*weight)
		var wind := 30.*t*t*(.24 if spray else 1.)
		var distance := (9.+((i*11)%17)+weight*14.)*(1.-exp(-4.32*u))
		var q := a+Vector2(side*(5.+distance)+wind,-1.-4.*u*(1.-u)*height)
		var color := Color(palette[i%3],.96*(1.-smoothstep(.33,1.,u)))
		if spray:
			dot(q,.81+.41*weight,color)
		else:
			var end := q+Vector2.from_angle(i*1.77+u*(3.9+side))*(6.1 if trail.straw else 4.4)
			var n := (q-end).normalized().orthogonal()
			var bend := q.lerp(end,.4)+n*.69
			var thick := n*(1.04-u*.49)
			if trail.straw:
				flecks.mark([q+Vector2.DOWN,bend+thick+Vector2.DOWN,end+Vector2.DOWN,
					bend-thick+Vector2.DOWN],Color(Basket.BARK,color.a*.64))
			flecks.mark([q,bend+thick,end,bend-thick],color)

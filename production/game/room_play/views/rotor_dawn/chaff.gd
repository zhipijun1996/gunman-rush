extends "res://rooms/plains/p06/visual/paint.gd"
## Keep the accepted hit flash and chips in the native presentation. Only
## the dry chaff caught under the feet travels out into the morning wind.
const HUSKS := [Color("ffd291"),Color("f79172"),Color("ffedb3")]
var patrols: Array[EnemyActor] = []
var kicks: Array[Dictionary] = []
var view: Rect2

func observe(room) -> void:
	for id in ["grass_grub","bank_grub"]:
		var actor := room.enemies.get(id) as EnemyActor
		if actor:
			patrols.append(actor)
			actor.damageable.damaged.connect(_scuff.bind(actor))

func _foot(actor: EnemyActor) -> Vector2:
	return to_local(actor.motor.global_position)+Vector2(0,actor.definition.collision_size.y*.5)

func _scuff(hit: Dictionary,actor: EnemyActor) -> void:
	var direction: Variant = hit.get("hit_direction",Vector2.ZERO)
	if not direction is Vector2 or not direction.is_finite(): return
	var push := signf(direction.x) if absf(direction.x)>.05 else -float(actor.brain.direction)
	kicks.append({"at":_foot(actor),"push":push,"age":0.,"lethal":actor.health.terminal,
		"actor":actor,"epoch":actor.health.epoch})

func _physics_process(delta: float) -> void:
	for i in range(kicks.size()-1,-1,-1):
		var kick := kicks[i]
		kick.age += delta
		if kick.age>.39 or not is_instance_valid(kick.actor) or kick.actor.health.epoch!=kick.epoch:
			kicks.remove_at(i)

func _draw() -> void:
	for actor in patrols:
		if not is_instance_valid(actor) or not is_instance_valid(actor.motor): continue
		var foot := _foot(actor)
		if not view.has_point(foot): continue
		var weight := 1.
		if actor.health.terminal:
			var remains := EnemyPresentationBinding.remains(actor.motor.get_node_or_null("Presentation"))
			if not remains or not remains.active or not remains.is_visible_in_tree(): continue
			foot = to_local(remains.global_position)
			weight = 1.-smoothstep(.75,1.5,remains.age)
		if weight>0.:
			oval(foot+Vector2(5,.65),21,2.3,Color(Color("422644"),.28*weight))
			oval(foot,13.8,1.54,Color(Color("271732"),.56*weight))
	for kick in kicks:
		if view.grow(64).has_point(kick.at): _scatter(kick)

func _scatter(kick: Dictionary) -> void:
	var push: float = kick.push
	var t: float = kick.age
	for i in (8 if kick.lethal else 5):
		var u := t/(.21+.044*(i*3%5))
		if u>=1.: continue
		var side := -push if i%3==0 else push
		var height := (6.+4.*(i%4))*(1.42 if kick.lethal else 1.)
		var anchor: Vector2 = kick.at
		var tip := anchor+Vector2(side*(8.+(1.-exp(-7*t))*(16.+4.*i))+43.*t*t,-1.-4*u*(1.-u)*height)
		var edge := Vector2.from_angle(2*i+u*(3.3+side))*(4.4-1.5*u)
		slash(tip,tip+edge,1.15-.47*u,Color(HUSKS[i%3],1.-smoothstep(.35,1.,u)),.95)

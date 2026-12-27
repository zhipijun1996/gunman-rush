extends "pigment.gd"
## V45 keeps its dust, flash, recoil, jump and recovery. This observer sees
## only the last airborne speed, an accepted landing and accepted grub hits.
const INK := Color("130c26")
const WARM := Color("ffbf74")
const COOL := Color("febaaf")

class Touch:
	var point: Vector2
	var age := 0.
	var power: float
	var drift := 0.
	var source: EnemyActor
	var epoch: int

	func _init(at: Vector2, weight: float) -> void:
		point = at
		power = weight

	func left_room() -> bool:
		return drift!=0. and (not is_instance_valid(source) or source.health.epoch!=epoch)

var touches: Array[Touch] = []
var hero: PlayerMotor
var bugs: Array[EnemyActor] = []
var ledges: Array[Rect2] = []
var fall := 0.

func watch(room, player: PlayerMotor, controller: PlayerController, data: Dictionary) -> void:
	process_physics_priority = 7
	hero = player
	for entity: Dictionary in data.entities.values():
		if entity.definition_id!="terrain.polygon": continue
		var points: Array = entity.properties.points
		for i in points.size():
			var a := FixedWorldProvider.point(points[i-1])
			var b := FixedWorldProvider.point(points[i])
			if a.x<b.x and a.y==b.y:
				ledges.append(Rect2(a,Vector2(b.x-a.x,1.)))
	controller.landed.connect(_land)
	controller.died.connect(_reset)
	controller.segment_returned.connect(_reset)
	hero.repositioned.connect(_reset)
	for bug: EnemyActor in room.enemies.values():
		bugs.append(bug)
		bug.damageable.damaged.connect(_hurt.bind(bug))

func _reset() -> void:
	touches.clear()
	fall = 0.

func _feet() -> Vector2:
	return to_local(hero.to_global(Vector2(0,18)))

func _sole(bug: EnemyActor) -> Vector2:
	return to_local(bug.motor.global_position)+Vector2(0,bug.definition.collision_size.y*.5)

func _land() -> void:
	if fall<118.: return
	touches.append(Touch.new(_feet(),clampf(fall/hero.tuning.max_normal_fall_speed,.15,1.)))

func _hurt(hit: Dictionary, bug: EnemyActor) -> void:
	var axis: Variant = hit.get("hit_direction",Vector2.ZERO)
	if not axis is Vector2 or not axis.is_finite(): return
	var impulse := Touch.new(_sole(bug),.58 if bug.health.terminal else .31)
	impulse.source = bug
	impulse.epoch = bug.health.epoch
	impulse.drift = signf(axis.x) if absf(axis.x)>.05 else -float(bug.brain.direction)
	touches.append(impulse)

func _physics_process(delta: float) -> void:
	if is_instance_valid(hero):
		fall = 0. if hero.grounded_contact() else maxf(hero.velocity.y,0.)
	for i in range(touches.size()-1,-1,-1):
		var tap := touches[i]
		tap.age += delta
		if tap.age>1.27 or tap.left_room():
			touches.remove_at(i)

func _draw() -> void:
	if is_instance_valid(hero) and hero.is_visible_in_tree() and hero.grounded_contact():
		_shadow(_feet(),12.,1.,true)
	for bug in bugs:
		if not is_instance_valid(bug) or not is_instance_valid(bug.motor): continue
		var foot := _sole(bug)
		var strength := 1.
		if bug.health.terminal:
			var remains := EnemyPresentationBinding.remains(bug.motor.get_node_or_null("Presentation"))
			if not remains or not remains.active or not remains.is_visible_in_tree(): continue
			foot = to_local(remains.global_position)
			strength = 1.-smoothstep(.81,1.57,remains.age)
		elif not bug.motor.is_visible_in_tree(): continue
		if strength>0.: _shadow(foot,bug.definition.collision_size.x*.55,strength,false)
	for tap in touches:
		if tap.age<.41 and view.grow(53.).has_point(tap.point):
			_dust(tap)
	marks.finish(self)

func _shadow(foot: Vector2, half: float, strength: float, boot: bool) -> void:
	if not view.grow(60.).has_point(foot): return
	for ledge in ledges:
		var y := ledge.position.y
		if absf(foot.y-y)>1.55: continue
		var lo := maxf(ledge.position.x,foot.x-half)
		var hi := minf(ledge.end.x,foot.x+half)
		if hi<=lo: continue
		# Even with only the back heel touching the lip, keep its reflection
		# on the supporting material instead of projecting it into the air.
		if boot:
			var color := WARM.lerp(COOL,smoothstep(250.,823.,y))
			var a := maxf(ledge.position.x,foot.x-44.)
			var b := minf(ledge.end.x,foot.x+44.)
			var pixels := halo.get_size()/88.
			var src := Rect2(Vector2(a-foot.x+44.,0)*pixels,Vector2(b-a,88.)*pixels)
			draw_texture_rect_region(halo,Rect2(a,y-4.,b-a,17.),src,Color(color,.46))
		var middle := Vector2((hi+lo)*.5,y+.66)
		light(middle,Vector2((hi-lo)*.5,4.),Color(INK,.94*strength))
		flick(Vector2(lo,y+.56),Vector2(hi,y+.56),1.79,Color(INK,.95*strength))
		return

func _dust(tap: Touch) -> void:
	var turf := absf(tap.point.y-270.)<1.
	var n := 6 if tap.drift!=0. else 4
	for i in n:
		var t := tap.age/(.235+.033*(i*3%6)+tap.power*.065)
		if t>=1.: continue
		var dir := (1. if i%2 else -1.) if tap.drift==0. else (tap.drift if i%3 else -tap.drift)
		var reach := (11.+(i*7%13)+tap.power*13.)*(1.-exp(-t*4.))
		var arc := (7.+(i*11%9))*(.55+.52*tap.power)
		var q := tap.point+Vector2(dir*(reach+5.),-4.*t*(1.-t)*arc)
		var tint := Color("fbdb81") if turf else Color("bde6ed").lerp(COOL,.41*(i%2))
		var v := Vector2.from_angle(dir*4.*t+i*1.37)*(3.6 if turf else 2.17)
		flick(q-v,q+v,.89-.41*t,Color(tint,.93*(1.-smoothstep(.37,1.,t))),.5)

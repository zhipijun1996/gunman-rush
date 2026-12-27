extends RefCounted
## The plate of each oat head catches the real, possibly clipped, wave.
## Keep a previous edge per projectile so a fast wave cannot skip a thin head.
class Reed:
	var foot: Vector2
	var height: float
	var seed: float
	var age := 10.0
	var push := 0.0
	var touched := -1

	func top(clock: float) -> Vector2:
		var bend := smoothstep(0,.14,age)*(1.0-smoothstep(.19,.84,age))
		var settle := .09*sin((age-.84)*17)*(1.0-smoothstep(.84,1.22,age)) if age>.84 and age<1.22 else 0.0
		var angle := .041+.04*sin(seed)+.038*sin(clock*1.8+foot.x*.04)+.026*sin(seed+clock*2.5)
		return foot+Vector2.UP.rotated(angle+push*(bend-settle))*height

var stems: Array[Reed] = []
var previous := {}
var clock := 0.0

func bunch(x: float, floor_y: float, height: float, count: int) -> void:
	for i: int in count:
		var reed := Reed.new()
		reed.foot = Vector2(x+4*i+1.5*sin(i+x),floor_y)
		reed.seed = x+2.4*i
		reed.height = height*(.85+.15*cos(i*2.3+x))
		stems.append(reed)

func tick(delta: float, ability: ShootAbility) -> void:
	clock += delta
	for reed in stems: reed.age += delta
	var next := {}
	for shot in ability.get_projectiles():
		if shot.tide_wave == null or shot.tide_wave.front.is_empty(): continue
		var front := shot.tide_wave.front
		var id := shot.get_instance_id()
		var old: PackedVector2Array = previous.get(id,front)
		next[id] = front
		var normal := Vector2(-shot.direction.y,shot.direction.x)
		for reed in stems:
			if reed.touched == id: continue
			var tip := reed.top(clock)
			var now := _offset(front,tip,normal)
			if not is_finite(now) or now < -3: continue
			if now>3 and _offset(old,tip,normal)>3: continue
			reed.touched = id
			reed.age = 0
			reed.push = shot.direction.x*(.96+.15*cos(reed.seed))
	previous = next

# Signed distance along the shot, linearly interpolated between two live
# samples. Outside the wing there is no sweep to join across the two ticks.
func _offset(front: PackedVector2Array, tip: Vector2, normal: Vector2) -> float:
	var below := (front[0]-tip).dot(normal)
	if below>0: return INF
	for k in range(1,front.size()):
		var above := (front[k]-tip).dot(normal)
		if above>=0:
			return (front[k-1].lerp(front[k],-below/(above-below))-tip).dot(normal.orthogonal())
		below = above
	return INF

func paint(canvas: Node2D) -> void:
	for reed in stems:
		var tip := reed.top(clock)
		var foot := reed.foot
		var stem := tip-foot
		var elbow := foot + stem*Vector2(.36,.56)+Vector2(-3,0)
		var top := (tip-elbow).normalized()
		var glow := maxf(0,1.0-reed.age*2.8)
		var gold := Color("d3903f").lerp(Color("ffdb76"),.52+.48*sin(reed.seed)).lerp(Color("baffef"),glow)
		canvas.draw_polyline([foot,elbow,tip],Color("ad9159").lerp(Color("94ffdd"),glow),1.4,true)
		var leaf := Vector2(10*sin(reed.seed),-minf(25,reed.height*.24))
		if absf(leaf.x)>.4:
			canvas.draw_colored_polygon([foot,foot+leaf,foot+leaf*Vector2(.24,.48)],Color("bf934a"))
		var size := clampf(reed.height*.14,6,17)
		var side := top.orthogonal()*size*.21
		canvas.draw_colored_polygon([tip+top*size*.6,tip+side,tip-top*size*.74,tip-side],gold)
		canvas.draw_line(tip-top*size*.16,tip+top*size*.76,Color("ffe9a3"),1.5)
		for i: int in [-1,1]:
			canvas.draw_line(tip-top*size*.32,tip+side*i*1.5+top*size*.35,gold,1.35)

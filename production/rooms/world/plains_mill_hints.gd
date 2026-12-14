extends Node2D
## Presentation only. Read accepted poses, including a stalled or retracting branch.
const Rig := preload("res://game/presentation/world/stepped_drum_rig.gd")
const SUN := Color("fff3a3")
const BRASS := Color("e5a745")
const SHADE := Color("49362e")
var hood: Vector2
var shelter: Vector2
var branch: WorldExtendingTerrain
var spring: WorldLauncher
var drive: WorldCounterweight
var arm: WorldMovingPlatform
var pivot: Vector2
var clock := 0.0

static func install(session: OrdinaryRoomSession, doc: Dictionary) -> void:
	var cue: Dictionary = doc.get("scenery",{}).get("mill_cues",{})
	if cue.is_empty(): return
	var effect = new()
	effect.name = "MillCues"
	effect.z_index = -1
	var nodes := session.room.element_runtime.nodes
	if cue.has("vent"):
		var vent := FixedWorldProvider.rect(doc.entities[cue.vent].properties.bounds)
		effect.hood = FixedWorldProvider.point(cue.hood_contact)
		effect.shelter = FixedWorldProvider.point(cue.shelter)
		if not vent.has_point(effect.hood): return
	elif cue.has("branch"):
		effect.branch = nodes[cue.branch]
		effect.spring = nodes[cue.spring]
	else:
		effect.drive = nodes[cue.drive]
		effect.arm = nodes[cue.arm]
		effect.pivot = FixedWorldProvider.point(cue.pivot)
	session.room_dressing.add_child(effect)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	if branch: draw_tether()
	elif arm: draw_mill()
	else: draw_seeds()

func seed_path(t: float) -> Vector2:
	if t < .5: return hood + Vector2(sin(t*TAU)*8, 245*(1-t*2))
	# Flatten against the stone before spilling into the shelter.
	return hood.bezier_interpolate(hood+Vector2(-62,-8),shelter+Vector2(-27,-72),shelter,(t-.5)*2)

func draw_seeds() -> void:
	for i in 7:
		var t := fposmod(clock/1.9-i*.029,1.0)
		var at := seed_path(t)+Vector2(sin(i*2.4)*6,0)
		var tail := seed_path(maxf(t-.022,0))-seed_path(t)
		var alpha := minf(1.0,minf(t,1-t)*12)
		draw_line(at,at+tail,Color("acf2db",alpha*.75),2)
		draw_circle(at,3,Color("3b887c",alpha))
		draw_circle(at,2,Color("fffed5",alpha))

func draw_tether() -> void:
	var amount := inverse_lerp(branch.initial_length,branch.max_length,branch.length_now)
	var tip := branch.position+branch.axis*branch.length_now
	var latch := spring.position - Vector2(0,spring.face_size.y*.5)
	var sag := lerpf(56,7,amount)
	var prev := tip
	for i in range(1,25):
		var t := i/24.0
		var at := tip.lerp(latch,t)+Vector2.DOWN*(4*t*(1-t)*sag)
		draw_line(prev,at,SHADE,4)
		draw_line(prev,at,Rig.HEMP.lerp(SUN,amount),2)
		if i%6==0: draw_circle(at,4,BRASS)
		prev = at
	# One travelling knot with a short rebound where the rope goes taut.
	if amount > 0 and branch.target_length > branch.initial_length:
		var knot := tip.lerp(latch,amount)+Vector2.DOWN*(4*amount*(1-amount)*sag)
		draw_circle(knot,7,BRASS)
		draw_circle(knot,4,SUN)
		var time := branch.age-(branch.max_length-branch.initial_length)/branch.growth_speed
		if amount >= .999 and time >= 0 and time < .46:
			var pulse := sin(time*TAU*5)*(1-time/.46)
			var end := Vector2.RIGHT*(spring.face_size.x*.5)
			var beam := latch+Vector2.UP*(5+4*pulse)
			draw_line(beam-end,beam+end,SUN,3)

func draw_mill() -> void:
	# The crank follows the accepted platform transform even when blocked.
	var pin := arm.position
	draw_line(pivot,pin,SHADE,17)
	draw_line(pivot,pin,Rig.IRON,12)
	draw_line(pivot,pin,Rig.HEMP,3)
	for point: Vector2 in [pivot,pin]:
		draw_circle(point,13,SHADE)
		draw_circle(point,10,BRASS)
		draw_circle(point,5,Rig.IRON)
	var east := drive.carriers[0]
	var west := drive.carriers[1]
	var empty := west.carries_player() and drive.progress <= .01
	if not empty and not east.carries_player(): return
	# Follow both existing falls over the common axle. A stalled west pan
	# sends a glint toward the load, loading the east pan reverses the flow.
	var radii := Rig.winding_radii(drive.stroke)
	var path := PackedVector2Array([west.position-Vector2(0,38),
		Vector2(west.position.x,drive.position.y-radii.y),drive.position,
		Vector2(east.position.x,drive.position.y-radii.x),east.position-Vector2(0,38)])
	for i in 5:
		var t := fposmod(clock*.65-i*.018,1.0)
		if not empty: t = 1-t
		var segment := int(t*4)
		var at := path[segment].lerp(path[segment+1],t*4-segment)
		draw_circle(at,6-i,BRASS)
		draw_circle(at,4-i*.7,SUN)

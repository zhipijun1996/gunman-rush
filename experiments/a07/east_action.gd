extends Node2D
## A pictogram, not a touch target. Only show the upstroke while grounded
## inside the encounter's own prompt. Restart from neutral on each approach.
const INK := Color("#16263a")
const MOSS := Color("#86f6d2")
const LIGHT := Color("#fff8dc")
const RIM := Color("#f2ba73")
const ORIGIN := Vector2.ZERO
var started := -1.0
var phase := 0.0

func present(s: OrdinaryRoomSession, fight: WorldRoomEncounter, time: float) -> void:
	visible = s.visible and s.controller.active and fight.arena.cleared and not fight.arena.failed \
		and fight.hint.visible and s.player.is_on_floor() and not s.controller.has_pending_damage() \
		and not s.state.has(fight.encounter.completion_flag)
	if not visible:
		started = -1.0
		return
	if started < 0: started = time
	global_position = fight.global_position + Vector2(-72,-59)
	phase = fmod(time-started,1.32)
	queue_redraw()

func _draw() -> void:
	var rise := smoothstep(.13,.59,phase)
	var lift := rise*(1.0-smoothstep(.95,1.21,phase))
	var ripple := smoothstep(.47,.94,phase)
	var cap := Vector2.UP*lift*15
	# Match the circular left pad. A neutral socket stays visible under the thumb.
	draw_circle(ORIGIN,19,Color(INK,.86),true,-1,true)
	draw_arc(ORIGIN,17.5,0,TAU,64,RIM,1.3,true)
	draw_arc(ORIGIN,14.5,.25,PI-.25,32,Color(MOSS,.52),1,true)
	for v: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
		draw_line(v*12,v*15,LIGHT,1.5,true)
	draw_circle(ORIGIN,6,Color(INK,.95),true,-1,true)
	draw_arc(ORIGIN,5,0,TAU,32,Color(MOSS,.62),1,true)
	draw_line(ORIGIN,cap,MOSS,2.5,true)
	draw_circle(cap,8,INK,true,-1,true)
	draw_circle(cap,6.6,MOSS,true,-1,true)
	draw_circle(cap+Vector2(0,-1.2),5,LIGHT,true,-1,true)
	if ripple > 0 and ripple < 1:
		draw_arc(cap,7+10*ripple,0,TAU,40,Color(MOSS,1-ripple),1.6,true)
	var tip := Vector2.UP*(26+3*lift)
	var arrow := PackedVector2Array([tip+Vector2(-7,6),tip,tip+Vector2(7,6)])
	draw_polyline(arrow,INK,6,true)
	draw_polyline(arrow,LIGHT.lerp(MOSS,lift),3,true)

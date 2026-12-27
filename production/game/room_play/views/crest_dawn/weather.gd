extends RefCounted
## Wind, illumination and the real shutter latches are observed on this
## single screen. A running integral keeps the sails turning through F6.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const SUN := Vector2(535,127)
const AXLE := Vector2(130,196)
const RADIUS := 194.
var origin: Vector2
var platforms: Array[Rect2]
var ground: Array[Rect2]
var jambs: Array[Rect2]
var travel := Vector2.ZERO
var bench: Vector2
var draft: Rect2
var flow: Vector2
var hero := Vector2.INF
var grounded := false
var sealed := false
var warning := 0.
var closing := false
var gale := Rect2()
var pressure := 0.
var clock := 0.
var gust_clock := 0.
var angle := -.43
var wind := 0.
var last := 0.
var clear := 0.

func build(doc: Dictionary) -> void:
	origin = Vector2(doc.bounds[0], doc.bounds[1])
	for id: String in ["west_perch","mid_perch","east_perch"]:
		platforms.append(_bounds(doc.entities[id].properties.rect))
	for id: String in ["west_roof","east_roof"]:
		var points: Array = doc.entities[id].properties.points
		var a := FixedWorldProvider.point(points[0])
		ground.append(Rect2(a-origin,FixedWorldProvider.point(points[2])-a))
	for id: String in ["west_wind_shutter","east_wind_shutter"]:
		jambs.append(_bounds(doc.entities[id].properties.bounds))
	bench = FixedWorldProvider.point(doc.entities.lee_bench.properties.position)-origin
	var crosswind: Dictionary = doc.entities.roof_crosswind.properties
	draft = _bounds(crosswind.bounds)
	flow = FixedWorldProvider.point(crosswind.wind_direction).normalized()

func _bounds(row: Array) -> Rect2:
	var bounds := FixedWorldProvider.rect(row)
	bounds.position -= origin
	return bounds

func sample(a: Vector2) -> float:
	return Wind.field(a.x,a.y,gust_clock)

func press(a: Vector2) -> float:
	if is_zero_approx(pressure) or not gale.has_point(a): return 0.
	var edge := (a-gale.position).min(gale.end-a)
	return pressure*smoothstep(0.,26.,minf(edge.x,edge.y))

func tick(delta: float, fight: WorldRoomEncounter, boss: WindkeeperPressureEncounter) -> void:
	var phase := 1
	var won := false
	var push := 0.
	if is_instance_valid(fight):
		var gate := fight.arena
		sealed = gate.screen_seal.collision_layer != 0
		closing = gate.started and not sealed and not gate.cleared
		for jamb in [gate.entry_gate,gate.exit_gate]:
			travel[0 if jamb.bounds.position.x<origin.x else 1] = jamb.portcullis.travel
		warning = 1.-gate.drop_warning/gate.warning_seconds if closing else 0.
		won = gate.cleared
	if is_instance_valid(boss) and boss.active and not boss.health.terminal:
		phase = boss.stage_phase
		if boss.mode == &"gust":
			gale = boss.wind_field_rect()
			gale.position += boss.motor.global_position-origin
			push = boss.locked_direction
	# A little drag in the individual reeds and cloth. The arena locks and
	# the pressure painted by the guardian still change on the real tick.
	pressure = move_toward(pressure,push,delta*8.2)
	wind = move_toward(wind,1. if phase>=2 else 0.,delta*.76)
	last = move_toward(last,1. if phase>=3 else 0.,delta*.68)
	clear = move_toward(clear,1. if won else 0.,delta*.8)
	clock += delta
	gust_clock += delta*(1.+.42*wind+.51*last+.19*warning)
	angle -= delta*(.116+.022*cos(.75*clock)+.074*wind+.048*last)

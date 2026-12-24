extends Node2D
## Open once per attempt on a committed occupied edge. Only the gate owns
## open/closed state. The step becomes solid at full extension.
var plate: WorldPressurePlate
var lid: WorldElementGate
var step := StaticBody2D.new()
var bounds: Rect2
var seconds: float
var travel := 0.0

static func error(config: Variant, rows: Dictionary, room: Rect2) -> String:
	if not config is Dictionary or config.size() != 4: return "invalid latch"
	var source: Dictionary = rows.get(config.get("plate",""),{})
	var target: Dictionary = rows.get(config.get("gate",""),{})
	if source.get("definition_id") != "switch.pressure" or target.get("definition_id") != "gate.masonry":
		return "latch requires pressure plate and gate"
	if target.properties.gate_mode != "signal" or target.properties.section_id != source.properties.section_id:
		return "incompatible latch gate"
	for row: Dictionary in rows.values():
		for link: Dictionary in row.properties.get("links",[]):
			if link.target == config.gate: return "multiple gate controls"
	if not WorldRoomValidation.number(config.get("seconds")) or config.seconds <= 0:
		return "invalid step duration"
	if not WorldRoomValidation.rectangle(config.get("step")): return "invalid step"
	var box := FixedWorldProvider.rect(config.step)
	if not box.has_area() or not room.encloses(box): return "invalid step geometry"
	return ""

func setup(config: Dictionary, devices: Dictionary) -> void:
	plate = devices[config.plate]
	lid = devices[config.gate]
	bounds = FixedWorldProvider.rect(config.step)
	seconds = config.seconds
	step.position = bounds.get_center()
	step.collision_layer = 0
	step.collision_mask = 0
	step.add_child(WorldHazardGeometry.rectangle_shape(bounds.size,true))
	step.add_to_group("one_way_platform")
	add_child(step)
	process_physics_priority = 1160

func propose(runtime: WorldElementRuntime, uid: String, changes: Dictionary) -> bool:
	if uid != plate.element_id or lid.active or not changes[uid].data.sent_occupied: return true
	if not lid.element_can_receive("set_active",true): return false
	var packet := runtime.packet(lid.element_id,lid.element_propose("set_active",true))
	if WorldElementCatalog.state_error(packet): return false
	changes[lid.element_id] = packet
	return true

func _physics_process(delta: float) -> void:
	if not lid.active:
		if travel == 0: return
		travel = 0
	elif travel < 1:
		if travel == 0: GameAudio.cue(self,&"boss_gate")
		travel = minf(1,travel+delta/seconds)
	else:
		return
	step.collision_layer = 1 if travel >= 1 else 0
	queue_redraw()

func _draw() -> void:
	var brass := Color("f4bd69")
	var dark := Color("3d3025")
	var tint := Color("a5efcc") if lid.active else brass
	var rim := plate.position - plate.plate_size*.5 - Vector2(0,1)
	var post := Vector2(rim.x+30,rim.y-16*travel)
	var bend := Vector2(post.x,lid.bounds.end.y+19)
	var hook := Vector2(lid.bounds.position.x-2,lid.bounds.end.y-14)
	var joint := Vector2(post.x,bounds.position.y+4)
	var line := PackedVector2Array([post,bend,Vector2(hook.x,bend.y),hook])
	draw_polyline(line,dark,6)
	draw_polyline(line,tint,2)
	for dot in [bend,joint,line[2],post]:
		draw_circle(dot,7,dark)
		draw_circle(dot,5,tint)
		draw_circle(dot,2,dark)
	draw_line(rim-Vector2.DOWN,rim+Vector2(plate.plate_size.x,-1),tint,3)
	if travel > 0:
		var deck := Rect2(bounds.position,bounds.size*Vector2(travel,1))
		draw_rect(deck,dark)
		draw_rect(deck,tint,false,2)
		draw_line(joint,Vector2(deck.position.x,joint.y),tint,3)
		for x in range(int(deck.position.x)+9,int(deck.end.x)-4,16):
			draw_line(Vector2(x,deck.position.y+6),Vector2(x+4,deck.position.y+3),brass,2)

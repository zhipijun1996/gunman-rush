extends Node2D
## Isolated presentation. All inputs, damage and room state stay with the host.
const FONT := DemoClockworkTheme.FONT
const INK := Color("#192b3b")
const LIGHT := Color("#fff0c6")
const GOLD := Color("#f3b566")
const JADE := Color("#9de3cf")

var visit: OrdinaryRoomSession
var fight: WorldRoomEncounter
var parts: Array[Node2D] = []
var strip := Node2D.new()
var clock := 0.0
var confirmed_at := -1.0
var native_hud: DemoGameHud
var saved_tints := {}
var east_cue: Node2D
var east_action: Node2D
var east_winch: Node2D
var rejected_at := -100.0
var east_notice: Label
var return_text := ""
var contact := Node2D.new()

# Atlas UVs can reverse when the player turns. Screen-space derivatives keep
# the thin glint facing the morning sky through turns and every body frame.
const MORNING := """
shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 left = dFdx(UV) * 2.0;
	vec2 up = dFdy(UV) * 2.0;
	float sky = texture(TEXTURE, UV - up - left * 0.6).a;
	float west = texture(TEXTURE, UV - left).a;
	float edge = (1.0 - (sky * 0.68 + west * 0.32));
	float flood = smoothstep(0.13, 0.83, dot(COLOR.rgb, vec3(0.25, 0.6, 0.15)));
	vec3 base = COLOR.rgb * mix(vec3(0.98, 1.02, 1.10), vec3(1.09, 1.02, 0.92), flood);
	COLOR.rgb = mix(base, vec3(1.0, 0.81, 0.48), edge * (0.71 + 0.21 * flood));
}
"""

func attach(s: OrdinaryRoomSession) -> void:
	visit = s
	fight = s.encounters[0]
	process_physics_priority = s.camera.process_physics_priority + 1
	z_index = 0
	s.room.self_modulate.a = 0
	s.get_node("PassageScenery").hide()
	if s.room_dressing:
		for piece in s.room_dressing.get_children():
			if piece is Sprite2D or piece is Polygon2D or piece.name == &"MillCues":
				piece.hide()
	for node in s.room.get_children():
		if node is TerrainComposer: node.hide()
	for node in s.room.element_runtime.nodes.values():
		if node is WorldElementGate or node is WorldCarrierSurface:
			node.modulate.a = 0
	# Alpha alone leaves the entire production touch surface and router live.
	if s.touch_controls: s.touch_controls.modulate.a = 0
	var ancestor := s.get_parent()
	while ancestor:
		var layer := ancestor.get_node_or_null("PlayHud")
		if layer:
			for item in layer.get_children():
				if item is DemoGameHud: native_hud = item
			break
		ancestor = ancestor.get_parent()
	var body := PlayerPresentationRuntime.current_body(s.player)
	if body:
		var light := ShaderMaterial.new()
		light.shader = Shader.new()
		light.shader.code = MORNING
		body.material = light
	var variant := OS.get_environment("A07")
	if variant in ["E","F","G"]:
		var host := s.get_parent() as WorldGameHost
		if host:
			host.crossing_finished.connect(_east_blocked.bind(host))
		if variant == "G":
			var release := preload("res://a07/touch_return.gd").new()
			add_child(release)
			release.attach(s)
		if variant in ["F","G"]:
			east_winch = load("res://a07/east_winch.gd").new()
			east_winch.z_index = -1
			add_child(east_winch)
			east_action = preload("res://a07/east_action.gd").new()
			add_child(east_action)
		else:
			east_cue = preload("res://a07/east_cue.gd").new()
			east_cue.z_index = -1
			add_child(east_cue)
		variant = "D"
	if variant not in ["A","B","C","D"]: variant = "A"
	for tag: String in ["vista", "deck", "beasts", "effects"]:
		var path := "res://a07/%s.gd" % tag
		if not ResourceLoader.exists(path): continue
		var script := load(path) as Script
		if not script or not script.can_instantiate(): continue
		var part := script.new() as Node2D
		part.name = tag.capitalize()
		add_child(part)
		part.call("attach",s,variant)
		parts.append(part)
	contact.z_index = -1
	contact.draw.connect(_shadow.bind(contact))
	add_child(contact)
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	hud.add_child(strip)
	strip.draw.connect(_status)
	# Read the encounter's live visibility without drawing its default label.
	fight.hint.self_modulate.a = 0

# Only replace the fallback on this specific rejected exit. The host still
# owns notice timing, locking, rollback and all other failure messages.
func _east_blocked(room_id: String, edge: String, ok: bool, host: WorldGameHost) -> void:
	if ok or room_id != "P07" or edge != "d007" or host.active != visit: return
	if host.last_error != "passage_requirements_unmet" or not fight.arena.cleared: return
	if visit.state.has(fight.encounter.completion_flag): return
	if host.notice.text != "入口暂不可通行。可离开门口，再走回来重试。": return
	if east_winch:
		rejected_at = clock
		host.notice.text = ""
		return
	east_notice = host.notice
	return_text = "先向左回到东台中央，确认胜利后再出发。"
	if visit.controller.router.current_device == &"touch":
		return_text = "松开左杆，向左回到东台中央，再上划确认。"
	east_notice.text = return_text

func _physics_process(delta: float) -> void:
	if not visit or not visit.lifetime.active:
		_restore_hud()
		strip.hide()
		if east_cue: east_cue.hide()
		if east_action: east_action.hide()
		return
	clock += delta
	for part in parts:
		part.call("present",clock)
	if east_winch:
		east_winch.call("present",visit,fight,clock,rejected_at)
		east_action.call("present",visit,fight,clock)
	if east_cue:
		east_cue.visible = visit.visible and visit.controller.active and fight.arena.cleared \
			and not fight.arena.failed and not visit.state.has(fight.encounter.completion_flag)
		if east_cue.visible: east_cue.call("present",fight,clock)
		if is_instance_valid(east_notice) and visit.state.has(fight.encounter.completion_flag):
			if east_notice.text == return_text: east_notice.text = ""
			east_notice = null
	contact.queue_redraw()
	if is_instance_valid(native_hud) and native_hud.session == visit:
		_compact_hud()
	else:
		_restore_hud()
	strip.queue_redraw()

# Only mute shared labels during this shot. Restore them on room handoff.
func _compact_hud() -> void:
	if not saved_tints.is_empty(): return
	for item: Control in [native_hud.map_card,native_hud.location,native_hud.money]:
		saved_tints[item] = item.modulate
		item.modulate.a = 0

func _restore_hud() -> void:
	for item in saved_tints:
		if is_instance_valid(item): item.modulate = saved_tints[item]
	saved_tints.clear()

func _exit_tree() -> void:
	_restore_hud()

func _shadow(canvas: Node2D) -> void:
	if not visit.player.is_on_floor() or not visit.player.visible: return
	var sole := to_local(visit.player.global_position) + Vector2(0,18)
	for i in 6:
		var r := float(i) / 5
		canvas.draw_set_transform(sole+Vector2(2.0+4*r,0.6),0,Vector2(8+11*r,1.2+1.7*r))
		canvas.draw_circle(Vector2.ZERO,1,Color(INK,.19-.11*r),true,-1,true)
	canvas.draw_set_transform(Vector2.ZERO)

func _status() -> void:
	if not visit.visible or not visit.lifetime.active or not visit.controller.active: return
	if not is_instance_valid(native_hud) or not native_hud.visible:
		var hp := visit.controller.actor_resources.health
		var text := "生命  %d / %d" % [hp.current,hp.capacity]
		strip.draw_string_outline(FONT,Vector2(30,45),text,HORIZONTAL_ALIGNMENT_LEFT,-1,22,5,INK)
		strip.draw_string(FONT,Vector2(30,45),text,HORIZONTAL_ALIGNMENT_LEFT,-1,22,LIGHT)
	if not saved_tints.is_empty() and native_hud.visible:
		var width := get_viewport_rect().size.x
		var coin := native_hud.money.text
		strip.draw_string_outline(FONT,Vector2(width-220,43),coin,HORIZONTAL_ALIGNMENT_RIGHT,190,20,5,INK)
		strip.draw_string(FONT,Vector2(width-220,43),coin,HORIZONTAL_ALIGNMENT_RIGHT,190,20,LIGHT)
	var arena := fight.arena
	if not arena.started or arena.failed: return
	var label := ""
	var tint := LIGHT
	var portion := 1.0
	if arena.cleared:
		if east_cue or east_winch: return
		tint = JADE
		if visit.state.has(fight.encounter.completion_flag):
			if confirmed_at < 0.0: confirmed_at = clock
			if clock - confirmed_at > 1.35: return
			label = "胜利已确认"
		elif fight.hint.visible:
			label = fight.hint.text
		else:
			label = "清场 · 前往东台"
	else:
		var warning := not arena.warning_points.is_empty()
		var wave := fight.next_wave + int(warning)
		label = "第 %d / %d 波" % [wave,fight.waves.size()]
		if warning:
			tint = GOLD
			portion = arena.remaining / arena.warning_seconds
	var x := roundf(get_viewport_rect().size.x*.5)
	var w := maxf(90,ceilf(FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x*.5)+30)
	var c := Vector2(x,36)
	var plate := PackedVector2Array()
	for p in [Vector2(-w,0),Vector2(-w+14,-18),Vector2(w-14,-18),Vector2(w,0),Vector2(w-14,18),Vector2(-w+14,18)]:
		plate.append(c+p)
	strip.draw_colored_polygon(plate,Color(INK,.93))
	strip.draw_line(c+Vector2(-w+14,18),c+Vector2((2*portion-1)*(w-14),18),tint,2)
	for side in [-1,1]:
		var pt := c+Vector2(side*(w-11),0)
		strip.draw_polyline(PackedVector2Array([pt+Vector2(-side*6,-8),pt,pt+Vector2(-side*6,8)]),GOLD,2,true)
	strip.draw_string(FONT,c+Vector2(-w,7),label,HORIZONTAL_ALIGNMENT_CENTER,2*w,22,tint)

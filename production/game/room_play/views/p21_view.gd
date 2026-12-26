extends "world_view.gd"
## The approved study and both Dawn drawings watch one YardRig and encounter.
const Patrol := preload("patrol_dawn/room.gd")
var patrol: Patrol
var native_layers: Array[CanvasItem] = []
var mount: WorldNativeBoss
var arrival: BossArrivalPresentation
var labels := YardLabels.new()

class YardLabels extends Node2D:
	var fight: WorldRoomEncounter
	var boss: BellstriderEncounter
	var location: Label
	var touch: RoomTouchControls
	var formal := false
	var concealed := false
	var original_alpha: float
	var original_touch: Material
	var reveal := ShaderMaterial.new()
	var caption := ""

	func attach(encounter: WorldRoomEncounter, actor: BellstriderEncounter) -> void:
		fight = encounter
		boss = actor
		location = (fight.session.get_parent() as WorldGameHost).game_hud.location
		touch = fight.session.touch_controls
		reveal.shader = preload("p21_heal.gdshader")
		name = "VictoryPrompt"
		fight.add_child(self)
		fight.hint.reparent(self,false)
		fight.session.visibility_changed.connect(_refresh)

	func select(enabled: bool) -> void:
		formal = enabled
		# The right stick's caption covers the confirmation below the grate.
		# The encounter still owns the prompt's range, text and visibility.
		position.y = -70.0 if formal else 0.0
		texture_filter = TEXTURE_FILTER_NEAREST if formal else TEXTURE_FILTER_PARENT_NODE
		_refresh()

	func _process(_delta: float) -> void:
		_refresh()

	# Measure the native label only when it changes. The full-width space
	# separates a cost or progress value from the action to its left.
	func _caption_rows() -> void:
		var text := touch.healing_label()
		if text == caption: return
		caption = text
		var parts := text.split("　",false,1)
		var rows := Vector3.ZERO
		if parts.size() == 2:
			var font := RoomTouchControls.FONT
			var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
			var first := font.get_string_size(parts[0],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
			var last := font.get_string_size(parts[1],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
			rows = Vector3(first-last,width-first,last-width)*.5
		reveal.set_shader_parameter("rows",rows)

	func _refresh() -> void:
		# The native location label sits directly across the ground wave.
		# Keep health, ammo, map, input capture and all button regions intact.
		var combat := formal and fight.is_visible_in_tree() and fight.battle_active()
		if combat != concealed:
			concealed = combat
			if concealed: original_alpha = location.self_modulate.a
			location.self_modulate.a = 0.0 if concealed else original_alpha
		if combat and touch.enabled and boss and boss.accepts_combat_damage():
			var view := boss.motor.get_global_transform_with_canvas()
			var center := view * boss.core_offset()
			var zoom := view.get_scale().x
			var box := touch.healing_button
			if box.grow(28.0 * zoom).has_point(center):
				if touch.material != reveal:
					original_touch = touch.material
					touch.material = reveal
				_caption_rows()
				reveal.set_shader_parameter("bell",center)
				reveal.set_shader_parameter("button",Vector4(box.position.x,box.position.y,box.size.x,box.size.y))
				reveal.set_shader_parameter("zoom",zoom)
				return
		if touch.material == reveal: touch.material = original_touch

	func _exit_tree() -> void:
		if concealed and is_instance_valid(location): location.self_modulate.a = original_alpha
		if is_instance_valid(touch) and touch.material == reveal: touch.material = original_touch

func attach(s: OrdinaryRoomSession, original: Node2D, options: Dictionary) -> void:
	super.attach(s,original,options)
	var fight := s.encounters[0]
	native_layers.append(fight.arena.entry_gate.portcullis)
	native_layers.append(fight.arena.exit_gate.portcullis)
	mount = fight.boss
	var boss: BellstriderEncounter
	if mount:
		boss = mount.encounter as BellstriderEncounter
		var native := boss.motor.get_node("Presentation") as BellstriderPresentation
		# Presentation drives the moving pose, audio and accepted hit particles.
		# The arrival wake owns its own visible flag during the introduction.
		native_layers.append(native.body)
		for part in boss.motor.get_children():
			if part is BossArrivalPresentation: arrival = part
		mount.child_entered_tree.connect(_native_effect)
	patrol = Patrol.new()
	patrol.name = "PatrolDawn"
	patrol.visible = options.view != "geometry"
	s.room.add_child(patrol)
	patrol.bind_yard(s,fight,boss)
	labels.attach(fight,boss)

func _native_effect(part: Node) -> void:
	# Projectiles and their short-lived launch, impact and dust effects are
	# children of this particular encounter mount, including late spawns.
	if part is BossProjectile or part is PlainsBossEffects:
		part.visible = study.visible

func select(geometry: bool) -> void:
	super.select(geometry)
	patrol.visible = not geometry
	labels.select(not geometry)
	for layer in native_layers: layer.visible = geometry
	if arrival: arrival.self_modulate.a = float(geometry)
	if mount:
		for part in mount.get_children(): _native_effect(part)

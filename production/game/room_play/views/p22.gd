extends "world_view.gd"
## A single native court owns the boss, shutters, wind, prompts and thorn bed.
## The geometry remains the stage's PlayGeometry, including its original actors.
const Keeper := preload("keeper_dawn/room.gd")
const Bed := preload("res://game/bosses/windkeeper/windcourt_floor.gd")
var court: FixedWorldRoom
var native_layers: Array[CanvasItem] = []
var keeper: Keeper
var challenge: Label
var callout := Node2D.new()
var labels := CourtLabels.new()

class CourtLabels extends Node2D:
	const SPRING := "wr20_equipment_B28"
	var sites: WorldContentSites
	var fight: WorldRoomEncounter
	var location: Label
	var formal := false
	var concealed := false
	var original_alpha: float

	func attach(s: OrdinaryRoomSession) -> void:
		sites = s.content_sites
		fight = s.encounters[0]
		location = (s.get_parent() as WorldGameHost).game_hud.location
		# The spring is the court's only site. The native prompt continues
		# to track range, input device and menus even when the prize is locked.
		name = "SpringPrompt"
		sites.add_child(self)
		sites.hint.reparent(self,false)
		s.state.committed.connect(_refresh.unbind(1))
		s.visibility_changed.connect(_update_location)

	func select(enabled: bool) -> void:
		formal = enabled
		_refresh()

	func _refresh() -> void:
		visible = not formal or (not sites.done(SPRING) and sites.eligible(sites.rows[SPRING].data))
		_update_location()

	func _process(_delta: float) -> void:
		_update_location()

	func _update_location() -> void:
		# The HUD owns visibility, including overlap with the touch stick.
		# Suppress only its location paint from warning through settlement.
		var hide_place := formal and fight.battle_active()
		if hide_place == concealed: return
		concealed = hide_place
		if concealed: original_alpha = location.self_modulate.a
		location.self_modulate.a = 0.0 if concealed else original_alpha

	func _exit_tree() -> void:
		if concealed and is_instance_valid(location): location.self_modulate.a = original_alpha

func attach(s: OrdinaryRoomSession, original: Node2D, options: Dictionary) -> void:
	super.attach(s,original,options)
	court = s.room
	labels.attach(s)
	var fight := s.encounters[0]
	challenge = fight.hint
	# The source label recomputes position, text and availability on every
	# tick. Offset its canvas only, placing it just above the raised pennants.
	callout.name = "ChallengePrompt"
	fight.add_child(callout)
	challenge.reparent(callout,false)
	# The arena changes gate visibility itself. Switch only its leaf drawings.
	native_layers.append(fight.arena.entry_gate.portcullis)
	native_layers.append(fight.arena.exit_gate.portcullis)
	for child in s.room.get_children():
		if child is WorldEnvironmentZone and child.mode == "wind":
			native_layers.append(child)
	var boss: WindkeeperPressureEncounter
	# A won return can still have an unclaimed spring but has no boss.
	if fight.boss: boss = fight.boss.encounter as WindkeeperPressureEncounter
	finished.bind_court(s,fight,boss)
	if boss:
		var native := boss.motor.get_node("Presentation") as WindkeeperPressurePresentation
		var bed: Bed
		for child in boss.get_children():
			if child is Bed: bed = child
		# The thorn art's own visible flag still follows growth and recovery.
		# Keep Presentation's attack, hit, pose and screen consumers running.
		native_layers.append(bed)
		native_layers.append(native.body)
		keeper = Keeper.new()
		keeper.name = "KeeperDawn"
		boss.motor.add_child(keeper)
		keeper.bind_court(s,fight,boss,native,bed)

func select(geometry: bool) -> void:
	super.select(geometry)
	labels.select(not geometry)
	# FixedWorldRoom draws the three one-way ledges on its own canvas.
	# Its children include the live arena and must stay visible.
	court.self_modulate.a = float(geometry)
	for layer in native_layers: layer.visible = geometry
	if keeper: keeper.visible = not geometry
	callout.z_index = 0 if geometry else 40
	callout.position = Vector2.ZERO if geometry else Vector2(-24,-190)
	callout.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE if geometry else CanvasItem.TEXTURE_FILTER_NEAREST

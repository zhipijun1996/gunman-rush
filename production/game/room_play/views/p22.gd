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

func attach(s: OrdinaryRoomSession, original: Node2D, options: Dictionary) -> void:
	super.attach(s,original,options)
	court = s.room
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
	# FixedWorldRoom draws the three one-way ledges on its own canvas.
	# Its children include the live arena and must stay visible.
	court.self_modulate.a = float(geometry)
	for layer in native_layers: layer.visible = geometry
	if keeper: keeper.visible = not geometry
	callout.z_index = 0 if geometry else 40
	callout.position = Vector2.ZERO if geometry else Vector2(-24,-190)
	callout.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE if geometry else CanvasItem.TEXTURE_FILTER_NEAREST

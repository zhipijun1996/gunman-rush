extends "world_view.gd"
## Keep the study observing real hits even when the player sees Dawn.
## Both instruments and the recorder consume the same committed sequence.
const Instruments := preload("diapason_dawn/room.gd")
const Workshop := preload("../stage/p18.gd")
var instruments: Instruments
var chime: ChimeTargetPresentation
var lift: WorldMovingPlatform
var room: FixedWorldRoom
var notice: Label
var home: Vector2
var hint: Label
var hint_filter: CanvasItem.TextureFilter

func attach(s: OrdinaryRoomSession, original: Node2D, options: Dictionary) -> void:
	super.attach(s,original,options)
	room = s.room
	var hopper: EnemyActor = room.enemies.hopper_workshop
	var sparring := hopper.attack_behavior as Workshop.Sparring
	art_selected.connect(sparring.pose.use_dawn)
	var bell: EnemyActor = room.enemies.test_bell
	chime = bell.motor.get_node("Presentation")
	lift = room.element_runtime.nodes.tuning_hoist
	instruments = Instruments.new()
	instruments.name = "DiapasonDawn"
	room.add_child(instruments)
	instruments.bind_workshop(s,study)
	hint = s.content_sites.hint
	hint_filter = hint.texture_filter
	notice = (s.get_parent() as WorldGameHost).notice
	home = notice.position
	finished.visibility_changed.connect(_position_notice)
	notice.visibility_changed.connect(_position_notice)

# When the unclaimed roof exit returns the player, another jump passes
# straight through the native caption. Leave the middle of the shaft clear.
# Hiding this visit also restores the host's shared notice before departure.
func _position_notice() -> void:
	if not is_instance_valid(notice) or not is_instance_valid(finished): return
	var shift := notice.visible and finished.is_visible_in_tree()
	notice.offset_left = home.x + 500 if shift else home.x
	notice.position.y = home.y + 140 if shift else home.y

func select(geometry: bool) -> void:
	super.select(geometry)
	instruments.visible = not geometry
	chime.visible = geometry
	hint.texture_filter = hint_filter if geometry else CanvasItem.TEXTURE_FILTER_NEAREST
	if not geometry:
		finished._update_layers(finished.get_canvas_transform().affine_inverse()*finished.get_viewport_rect())
	# FixedWorldRoom draws the timber itself. Mask only the native paint,
	# leaving its children and the carrier's enabled flag untouched.
	room.self_modulate.a = float(geometry)
	lift.self_modulate.a = float(geometry)

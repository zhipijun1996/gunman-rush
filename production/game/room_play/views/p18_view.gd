extends "world_view.gd"
## Keep the study observing real hits even when the player sees Dawn.
## Both instruments and the recorder consume the same committed sequence.
const Instruments := preload("diapason_dawn/room.gd")
const Workshop := preload("../stage/p18.gd")
const PULSE := WorldContentSites.INTRO_PULSE
var instruments: Instruments
var chime: ChimeTargetPresentation
var lift: WorldMovingPlatform
var room: FixedWorldRoom
var notice: Label
var home: Vector2
var sites: WorldContentSites
var hint: Label
var review: Label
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
	sites = s.content_sites
	hint = sites.hint
	hint_filter = hint.texture_filter
	# The site writes its own title every tick. Inherit that label's range,
	# style and motion, and change the action only after a committed pickup.
	review = hint.duplicate() as Label
	review.z_index = 0
	hint.add_child(review)
	hint.minimum_size_changed.connect(_review)
	s.controller.router.device_changed.connect(_review.unbind(1))
	s.acquisition.finished.connect(_review)
	s.acquisition.started.connect(_directions.unbind(2))
	sites.menu.panel.visibility_changed.connect(_directions)
	notice = (s.get_parent() as WorldGameHost).notice
	home = notice.position
	finished.visibility_changed.connect(_position_notice)
	notice.visibility_changed.connect(_position_notice)

func _review() -> void:
	review.visible = finished.visible and sites.done(PULSE)
	hint.self_modulate.a = float(not review.visible)
	if not review.visible: return
	review.text = sites.session.controller.router.interact_prompt("查看共鸣脉冲")
	review.position = Vector2((hint.get_minimum_size().x-review.get_minimum_size().x)*.5,0)

# Opening either panel pauses the tree. F6 must update the same live label
# without regenerating its input binding or disturbing a failed transaction.
func _directions() -> void:
	var award := sites.session.acquisition
	var label: Label
	var original: String
	if award.active and is_instance_valid(award.presentation):
		label = award.presentation.caption
		original = "瞄准右下练习铃，"
	elif sites.menu.visible_panel() and sites.done(PULSE) \
			and sites.menu.heading.text == WorldContentSites.title(sites.rows[PULSE].data):
		label = sites.menu.message
		original = "瞄准右下方的练习铃，"
	else: return
	const AIM := "瞄准练习铃，"
	label.text = label.text.replace(original,AIM) if finished.visible else label.text.replace(AIM,original)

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
	_review()
	_directions()
	if not geometry:
		finished._update_layers(finished.get_canvas_transform().affine_inverse()*finished.get_viewport_rect())
	# FixedWorldRoom draws the timber itself. Mask only the native paint,
	# leaving its children and the carrier's enabled flag untouched.
	room.self_modulate.a = float(geometry)
	lift.self_modulate.a = float(geometry)

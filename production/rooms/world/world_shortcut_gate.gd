extends Node2D
## A registered one-way latch has one interior handle and a barrier on both sides.
const Arch := preload("res://rooms/world/shortcut_arch.gd")
var arch: Arch
var lintel: StaticBody2D
var travel := 0.0
const POST := "res://rooms/world/p02_connections/forest_gate_post.png"
const LEAF := "res://rooms/world/p02_connections/forest_gate_leaf.png"
var session: OrdinaryRoomSession
var row: Dictionary
var latch := Vector2.INF
var wall := StaticBody2D.new()
var leaf: Sprite2D
var hint := Label.new()
var opened := false
var failed := false

static func mount(owner_session: OrdinaryRoomSession, doc: Dictionary, door: Dictionary) -> void:
	var gate := new()
	gate.name = "ForestShortcutGate" if door.id == "d223" else "Latch_" + str(door.id)
	gate.session = owner_session
	gate.row = door
	if doc.room_id == gate.row.one_way_from:
		gate.latch = FixedWorldProvider.point(doc.sites[door.id].at)
	var opening: Dictionary = doc.exits[door.id]
	var normal := FixedWorldProvider.point(opening.direction)
	var inset := Arch.WIDTH * .5 if normal.y == 0 else (19.0 if gate.latch.is_finite() else 43.0)
	gate.position = FixedWorldProvider.point(opening.point) - normal*inset
	if normal.y == 0:
		gate.position += Vector2.DOWN*18
		gate.arch = Arch.new()
		gate.arch.scale.x = -normal.x
		gate.arch.position.x = normal.x * inset
		gate.arch.height = ceili(gate.position.y - float(doc.bounds[1]))
		gate.arch.handle = gate.latch.is_finite()
		gate.arch.forest = door.id == "d223"
	else:
		gate.rotation = normal.y*PI*.5
		gate.position.x -= normal.y*50.0
	owner_session.room.add_child(gate)

func _ready() -> void:
	session.controller.router.set_meta(&"world_up_interaction",true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1 if arch else 3
	if arch:
		# Fill the complete strip between the room edge and the inside face.
		# The lintel stays solid even when the sliding grille is raised.
		lintel = StaticBody2D.new()
		_block(lintel,Arch.WIDTH,arch.height-Arch.CLEAR,Arch.CLEAR)
		_block(wall,Arch.WIDTH,Arch.CLEAR,0)
		add_child(arch)
	else:
		_block(wall,32,100,0)
		_mount_hatch()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -310
	hint.offset_right = 310
	hint.offset_top = -88
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font",EquipmentMenu.UI_FONT)
	hint.add_theme_font_size_override("font_size",22)
	hint.add_theme_constant_override("outline_size",5)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.hide()
	session.state.committed.connect(_refresh)
	session.controller.interact_requested.connect(_interact)
	_refresh(session.state.revision)

func _block(body: StaticBody2D, width: float, height: float, above: float) -> void:
	body.collision_mask = 0
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width,height)
	collision.shape = shape
	collision.position.y = -above-height*.5
	body.add_child(collision)
	add_child(body)

func _mount_hatch() -> void:
	var hardware: Dictionary = WorldElementCatalog.catalog().mechanism_regions.get(session.room.region_id,{}).get("shortcut_gate",{})
	var post := Sprite2D.new()
	post.texture = load(hardware.get("post",POST))
	post.centered = false
	post.position = Vector2(-20,-108)
	add_child(post)
	leaf = Sprite2D.new()
	leaf.texture = load(hardware.get("leaf",LEAF))
	leaf.centered = false
	leaf.position = Vector2(-16,-100)
	add_child(leaf)

func _refresh(_revision: int) -> void:
	var unlocked := session.state.has(row.unlock_flag)
	if arch:
		if not unlocked or not opened:
			travel = 0.0 if not unlocked or hint.visible else 1.0
			_pose()
		opened = unlocked
		hint.hide()
		return
	wall.collision_layer = 0 if unlocked else 1
	if unlocked and not opened and Engine.get_physics_frames() > 0 and hint.visible:
		var swing := create_tween()
		swing.tween_property(leaf,"scale:x",.12,.20).set_trans(Tween.TRANS_SINE)
	else:
		leaf.scale.x = .12 if unlocked else 1.0
	opened = unlocked
	hint.visible = false

func _at_latch() -> bool:
	return latch.is_finite() and session.player.position.distance_squared_to(latch)<=50.0*50.0

func _pose() -> void:
	arch.lever = smoothstep(0,.24,travel)
	arch.lift = roundi(Arch.CLEAR*smoothstep(.18,1.0,travel))
	wall.position.y = -arch.lift
	wall.collision_layer = 0 if travel>=1.0 else 1
	arch.queue_redraw()

func _physics_process(delta: float) -> void:
	if arch and opened and travel<1.0:
		travel = minf(1.0,travel+delta/.4)
		_pose()
	hint.hide()
	if opened or not session.lifetime.active or not session.controller.active: return
	if not _at_latch() and session.player.position.distance_squared_to(position+Vector2.UP*18)>92.0*92.0:
		failed = false
		return
	if _at_latch():
		hint.text = session.controller.router.interact_prompt("再试门闩" if failed else "打开门闩")
	elif not latch.is_finite():
		hint.text = "森林捷径 · 从森林侧开闩" if row.id == "d223" else "东街捷径 · 从工厂侧开闩" if row.id == "d008" else "横闩在另一侧。"
	else:
		return
	hint.show()

func _interact() -> void:
	if opened or not _at_latch() or not session.player.is_on_floor(): return
	if not session.lifetime.active or not session.controller.active or session.controller.has_pending_damage(): return
	var next := session.content_catalog.shortcut_candidate(session.state,session.room.room_id,row.id)
	if next.is_empty(): return
	failed = not session.state.commit(next,session.state.revision)
	if not failed: GameAudio.cue(self,&"door")

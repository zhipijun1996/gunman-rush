class_name WorldAcquisitionPresentation
extends Node2D
## The acquisition sequence owns the clock. This node only shows its accepted result.
const POSES := preload("res://assets/world_interactions/major_acquisition/raise.png")
const ABILITY_ICONS := preload("res://assets/world_interactions/major_acquisition/ability_relics.png")
const PULSE := preload("res://assets/world_traversal/native/pulse_diaphragm.png")
const GEAR := preload("res://assets/plains_v07/native/time_gear.png")
const ABILITIES := ["W","H","D","Q"]
const POSE_RECT := Rect2(-44,-50,80,80)
const HANDS_LOW := Vector2(11,-2)
const HANDS_HIGH := Vector2(6,-24)

var held_texture: Texture2D
var held_region := Rect2()
var caption: Label
var layer: CanvasLayer
var body: UnderworldPlayer
var body_was_visible := false
var direction := 1.0
var progress := 0.0
var closed := false

static func show_for(session: OrdinaryRoomSession,kind: StringName,item_id: String,display_name: String,art_path: String = "") -> WorldAcquisitionPresentation:
	var view := WorldAcquisitionPresentation.new()
	view.name = "AcquisitionPresentation"
	view.set_item(session,kind,item_id,art_path)
	view.body = PlayerPresentationRuntime.current_body(session.player)
	if is_instance_valid(view.body):
		view.direction = view.body.facing
		view.body_was_visible = view.body.visible
		view.body.hide()
	view.z_index = 35
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	session.player.add_child(view)
	view.make_caption(display_name)
	view.present(0.0)
	GameAudio.cue_acquisition(view)
	return view

func set_item(session: OrdinaryRoomSession,kind: StringName,id: String,path: String) -> void:
	if not path.is_empty() and ResourceLoader.exists(path,"Texture2D"):
		held_texture = load(path) as Texture2D
	elif kind==&"gear":
		held_texture = GEAR
		held_region = Rect2(8,12,32,32)
	elif kind==&"equipment":
		held_texture = EquipmentCatalog.ICONS.get(id)
	elif kind==&"ability" and id=="intro_active_skill":
		held_texture = PULSE
	elif kind==&"ability" and id in ["B","weapon_shuriken"]:
		var catalog := session.controller.shoot_ability.behavior().art_catalog()
		var slot := 3 if id=="B" else 1
		held_texture = PlainsActorAssets.region_texture(catalog.texture,catalog.regions[slot])
	elif kind==&"ability" and id in ABILITIES:
		held_texture = ABILITY_ICONS
		held_region = Rect2(36*ABILITIES.find(id),0,36,36)
	if held_texture!=null and not held_region.has_area():
		held_region = Rect2(Vector2.ZERO,held_texture.get_size())

func make_caption(title: String) -> void:
	layer = CanvasLayer.new()
	layer.layer = 42
	add_child(layer)
	var screen := Control.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption = Label.new()
	caption.text = "获得了"+title
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_override("font",EquipmentMenu.UI_FONT)
	caption.add_theme_font_size_override("font_size",30)
	caption.add_theme_constant_override("outline_size",7)
	caption.add_theme_color_override("font_color",Color("#ffedbd"))
	caption.add_theme_color_override("font_outline_color",Color("#211a20"))
	screen.add_child(caption)
	caption.anchor_left = .12
	caption.anchor_right = .88
	caption.anchor_top = .73
	caption.anchor_bottom = .85

func present(value: float) -> void:
	if closed: return
	progress = clampf(value,0,1)
	if caption!=null:
		caption.modulate.a = smoothstep(.075,.23,progress)*(1.0-smoothstep(.86,1,progress))
	queue_redraw()

func set_suspended(suspended: bool) -> void:
	var audio := GameAudio.for_origin(self) as GameAudio
	if audio!=null: audio.pause_origin(self,suspended)

func finish() -> void:
	if closed: return
	restore()
	queue_free()

func restore() -> void:
	closed = true
	hide()
	if is_instance_valid(layer): layer.hide()
	if is_instance_valid(body): body.visible = body_was_visible
	GameAudio.stop_origin(self,false)

func _exit_tree() -> void:
	if not closed: restore()

func _draw() -> void:
	if closed: return
	var lifted := progress>=.15
	var hand := HANDS_HIGH if lifted else HANDS_LOW
	hand.x *= direction
	var size_factor := lerpf(.43,1.0,smoothstep(.08,.22,progress))
	var dimensions := held_region.size*32.0/maxf(held_region.size.x,held_region.size.y) if held_region.has_area() else Vector2.ZERO
	dimensions *= size_factor
	var center := (hand-Vector2(0,dimensions.y*.45)).round()
	var light := smoothstep(.10,.26,progress)*(1.0-smoothstep(.83,1,progress))
	if light>0.0:
		light_disc(center,light)
	draw_set_transform(Vector2.ZERO,0,Vector2(direction,1))
	draw_texture_rect_region(POSES,POSE_RECT,Rect2(80 if lifted else 0,0,80,80))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if held_texture!=null:
		draw_texture_rect_region(held_texture,Rect2(center-dimensions*.5,dimensions),held_region)

func light_disc(center: Vector2,strength: float) -> void:
	for radius in [30,24,18]:
		draw_circle(center,radius,Color(.98,.66,.24,.065*strength))
	var pulse := sin(progress*TAU*1.5)
	for i in 8:
		var axis := Vector2.from_angle(i*TAU/8.0-.20)
		var tangent := axis.orthogonal()
		var distance := (21.0 if i%2==0 else 26.0)+pulse
		var length := 3.5 if i%2==0 else 2.0
		var at := center+axis*distance
		draw_colored_polygon(PackedVector2Array([at-axis*length,at+tangent,at+axis*length,at-tangent]),Color(1,.83,.48,strength*.90))

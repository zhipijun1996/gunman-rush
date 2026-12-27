extends Node2D
## Both axles sit behind the roadside bank. Only the patrols' footprints
## live on this side of the haze, at the motors' unshifted world coordinates.
const HUB := Vector2(1190,400)
const MILL := Vector2(344,390)
var works := preload("works.gd").new()
var mill := preload("mill.gd").new()
var soil := preload("chaff.gd").new()

func observe(room,_player,_controller,_data) -> void:
	z_index = 30
	add_child(mill)
	var tower := _print(mill.Tower.new(),Rect2(-30,-29,60,116))
	tower.show_behind_parent = true
	mill.add_child(tower)
	add_child(works)
	works.build(_print(works.Cast.new(),Rect2(-216,-216,432,432)))
	soil.z_index = 64
	add_child(soil)
	soil.observe(room)

func sample(rect: Rect2,time: float,travel: Vector2) -> void:
	works.position = HUB+travel*Vector2(.12,.08)
	works.visible = rect.grow(224).has_point(works.position)
	if works.visible: works.advance(time)
	mill.position = MILL+travel*Vector2(.19,.09)
	mill.visible = rect.grow(88).has_point(mill.position)
	if mill.visible: mill.advance(time,MILL)
	soil.view = rect.grow(32)
	soil.queue_redraw()

# The wheel faces share a single print. The mill has its own small fixed
# plate so the cloth can cross the windows and cast shadows independently.
func _print(paint: Node2D,crop: Rect2) -> Node2D:
	if get_meta("nocache",false): return paint
	var page := SubViewport.new()
	page.disable_3d = true
	page.transparent_bg = true
	page.size = Vector2i(crop.size*2)
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(page)
	page.canvas_transform = Transform2D(0,Vector2(2,2),0,-crop.position*2)
	page.add_child(paint)
	var plate := Sprite2D.new()
	plate.texture = page.get_texture()
	plate.texture_filter = TEXTURE_FILTER_LINEAR
	plate.centered = false
	plate.offset = crop.position*2
	plate.scale = Vector2(.5,.5)
	var pigment := CanvasItemMaterial.new()
	pigment.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	plate.material = pigment
	return plate

extends Node2D
## A second skin over the existing rig, including its front drawings during yaw.
## No second pose solver. The presentation updates its hidden bones in _draw.
const Finish = preload("dawn.gdshader")
enum Cut { WOOD, SHADOW, CLOAK, BELL, MAST, HAUBERK }

var layers: Array[ShaderMaterial] = []
var pieces: Array[Node2D] = []
var parts: Array[Sprite2D] = []
var bones: Array[Bone2D] = []
var rotor: Node2D
var spindle: Bone2D

func cut_from(rig: PlainsBossRig, rotor_art: Node2D) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rotor = rotor_art
	spindle = rig.bones.Rotor
	for i in Cut.size():
		var dye := ShaderMaterial.new()
		dye.shader = Finish
		dye.set_shader_parameter("skin",i)
		layers.append(dye)
	for name_key: String in rig.bones:
		if name_key == "Rotor": continue
		var bone: Bone2D = rig.bones[name_key]
		for source in bone.get_children():
			if not source is Sprite2D: continue
			var cut := Cut.WOOD
			match name_key:
				"Cape": cut = Cut.CLOAK
				"Torso": if source.name == &"Art": cut = Cut.HAUBERK
				"Pole": cut = Cut.MAST
				"Core": cut = Cut.BELL
				_:
					if source.modulate.r < .9: cut = Cut.SHADOW
			var piece: Node2D
			if cut == Cut.CLOAK:
				piece = _canvas(source.texture)
			else:
				var spr := Sprite2D.new()
				spr.centered = source.centered
				spr.texture = source.texture
				spr.region_rect = source.region_rect
				spr.region_enabled = source.region_enabled
				piece = spr
			piece.material = layers[cut]
			piece.z_as_relative = false
			piece.name = name_key + source.name
			add_child(piece)
			pieces.append(piece)
			parts.append(source)
			bones.append(bone)

# The two inked diagonals and woven trim follow a common tessellated cut.
func _canvas(texture: Texture2D) -> MeshInstance2D:
	const COUNT := 12
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var triangles := PackedInt32Array()
	for j in COUNT+1:
		for i in COUNT+1:
			var u := Vector2(i,j)/COUNT
			vertices.append(u*texture.get_size())
			uv.append(u)
			if i == COUNT or j == COUNT: continue
			var a := j*(COUNT+1)+i
			var b := a + COUNT + 1
			triangles.append_array([a,a+1,b,b,a+1,b+1])
	var fabric := MeshInstance2D.new()
	var sheet := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = triangles
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	fabric.mesh = sheet
	fabric.texture = texture
	return fabric

func dress(player: Vector2, hit: float, recovery: float, storm: float, rest: float, cloth: Vector4, unfurl: float) -> void:
	for surface in layers:
		surface.set_shader_parameter("player",player)
		surface.set_shader_parameter("hit",hit)
		surface.set_shader_parameter("rest",rest)
	layers[Cut.BELL].set_shader_parameter("open",recovery)
	layers[Cut.CLOAK].set_shader_parameter("storm",storm)
	layers[Cut.CLOAK].set_shader_parameter("cloth",cloth)
	layers[Cut.MAST].set_shader_parameter("unfurl",unfurl)

# After the original pose write, before submission. Never touch the absolute Z
# of a native bone, which can change halfway through a turn.
func fit() -> void:
	if not is_instance_valid(spindle): return
	for i in pieces.size():
		var source := parts[i]
		var piece := pieces[i]
		piece.visible = source.visible and bones[i].visible
		if piece.visible:
			piece.global_transform = source.global_transform
			piece.z_index = -6 + mini(bones[i].z_index,5)
	rotor.global_transform = spindle.global_transform

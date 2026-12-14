extends Node2D
## The seam is x=0. The parent mirrors this space for right-hand exits.
const WIDTH := 54
const CLEAR := 116
const TIMBER := preload("res://assets/scenery/plains_trail/mill_timber_bent.png")
const TRUNK := preload("res://assets/scenery/forest/old_trunk.png")
const LIMB := preload("res://assets/scenery/forest/stem_limb.png")
const PODS := preload("res://assets/scenery/forest/thorn_forest_v2_seed_pods.png")
const BELL := preload("res://assets/scenery/plains_trail/hanging_chime.png")
const MOSS := preload("res://assets/scenery/plains_trail/bank_moss.png")
const EAVES := preload("res://assets/scenery/p08/east_workshop.webp")
const PIER := preload("res://assets/scenery/p09/factory_loading_door.webp")
const GRILLE := preload("res://assets/scenery/gear_city/shortcut_leaf.png")
const PALING := preload("res://rooms/world/p02_connections/forest_gate_leaf.png")
const GEAR := preload("res://assets/plains_v07/native/mill_gear.png")
const SWITCH := preload("res://assets/plains_v07/native/pulley_switch.png")

var forest := false
var handle := false
var height := 0
var lift := 0
var lever := 0.0

func _draw() -> void:
	# The lower edge follows the moving collider. The housing hides the raised leaf.
	if lift < CLEAR:
		var leaf := PALING if forest else GRILLE
		# Discard transparent margins and the pointed fence tips under the lintel.
		var source := Rect2(0,14,32,83) if forest else Rect2(2,9,35,93)
		var hidden := source.size.y * lift / CLEAR
		source.position.y += hidden
		source.size.y -= hidden
		draw_texture_rect_region(leaf,Rect2(-2,-CLEAR,WIDTH+5,CLEAR-lift),source)
		if not forest:
			for band in [9,59]:
				if band + lift < CLEAR:
					var strip := mini(12,CLEAR-band-lift)
					draw_texture_rect_region(TIMBER,Rect2(-2,-band-lift-strip,58,strip),Rect2(34,39-strip,58,strip))
	if forest:
		_tree()
	elif handle:
		_foundry()
	else:
		_workshop()
	# Shared drive hardware connects the two faces of each shortcut.
	draw_texture_rect_region(TIMBER,Rect2(-4,-138,68,24),Rect2(29,24,128,14))
	draw_set_transform(Vector2(31,-145),-float(lift)/20.0)
	draw_texture_rect(GEAR,Rect2(-20,-20,40,40),false)
	draw_set_transform(Vector2.ZERO)
	if forest:
		draw_texture(MOSS,Vector2(-36,-142))
	if handle:
		# Mirror the switch atlas so the grip points into the playable room.
		# A fixed jamb and flared stone foot carry the winch even with the leaf raised.
		draw_texture_rect_region(TIMBER,Rect2(21,-122,47,122),Rect2(0,95,47,122))
		draw_texture_rect_region(TIMBER,Rect2(18,-42,51,12),Rect2(32,25,51,12))
		draw_set_transform(Vector2(86,-94),0,Vector2(-1,1))
		draw_texture_rect_region(SWITCH,Rect2(0,0,64,64),Rect2(64*roundi(lever*5),0,64,64))

func _tree() -> void:
	for bottom in range(-CLEAR,-height,-184):
		draw_texture_rect_region(TRUNK,Rect2(-10,bottom-184,65,184),Rect2(83,110,65,184))
	draw_texture_rect(LIMB,Rect2(18,-211,111,49),false)
	draw_texture_rect(TRUNK,Rect2(-89,-421,152,294),false)
	if handle:
		draw_texture(PODS,Vector2(39,-187))
	else:
		draw_texture(MOSS,Vector2(42,-200))

func _workshop() -> void:
	for bottom in range(-CLEAR,-height,-96):
		draw_texture_rect_region(EAVES,Rect2(-2,bottom-96,54,96),Rect2(368,100,54,96))
		draw_texture_rect_region(TIMBER,Rect2(29,bottom-96,25,96),Rect2(11,65,25,96))
	draw_texture_rect_region(BELL,Rect2(70,-162,17,46),Rect2(20,0,17,46))
	draw_texture_rect_region(EAVES,Rect2(-2,-210,105,70),Rect2(400,0,147,98))

func _foundry() -> void:
	for bottom in range(-CLEAR,-height,-232):
		draw_texture_rect_region(PIER,Rect2(-6,bottom-232,66,232),Rect2(412,10,96,334))

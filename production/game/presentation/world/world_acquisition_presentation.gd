class_name WorldAcquisitionPresentation
extends Node2D
## The acquisition sequence owns the clock. This node only shows its accepted result.
const POSES := preload("res://assets/world_interactions/major_acquisition/raise.png")
const ABILITY_ICONS := preload("res://assets/world_interactions/major_acquisition/ability_relics.png")
const PULSE := preload("res://assets/world_traversal/native/pulse_diaphragm.png")
const GEAR := preload("res://assets/plains_v07/native/time_gear.png")
const VISIBLE_BOUNDS := preload("res://assets/world_interactions/major_acquisition/visible_bounds.json")
const ABILITIES := ["W","H","D","Q"]
const COLLECTION := preload("res://assets/world_interactions/major_acquisition/collection_items.png")
const HEALTH_SHARD := preload("res://assets/plains_v07/native/health_shard.png")
const RESONANCE_SHARD := preload("res://assets/plains_v07/native/resonance_shard.png")
const MACHINE_GUN := preload("res://assets/actor_actions/machine_gun.png")
const WORKSHOP := ["capacity_upgrades","attack_alloy","skill_core","part_triple","part_laser","part_fan","part_boomerang","part_magnetic","part_singularity"]
const QUEST := ["qi_harbor_rubbing","qi_mine_notice","qi_root_water_sketch","qi_shift_connector","qi37_reed_heart","qi37_forest_fiber","qi37_quiet_quartz","qi37_frost_oil","qi37_annealed_shell"]
const KEEPSAKES := ["castle_key","TOOL_WAYFARER_CLOCK","GEAR_EPILOGUE","time_energy"]
const COLLECTION_ROWS := [WORKSHOP,QUEST,KEEPSAKES]
const COUNTER_ICONS := {&"equipment_capacity_collectible":"capacity_upgrades",&"attack_alloy":"attack_alloy",&"skill_core":"skill_core",&"attack_upgrade":"attack_alloy",&"skill_upgrade":"skill_core"}
const INVENTORY_KINDS := {"health_shard":&"health_fragment","resonance_shard":&"resonance_fragment","capacity_upgrades":&"equipment_capacity_collectible","attack_alloy":&"attack_alloy","skill_core":&"skill_core","notes":&"resource","castle_key":&"key","TOOL_WAYFARER_CLOCK":&"exploration_tool","GEAR_EPILOGUE":&"gear_epilogue"}
const NAMES := {
	&"health_fragment":"生命碎片", &"resonance_fragment":"共鸣碎片", &"equipment_capacity_collectible":"装备容量扣",
	&"attack_alloy":"恒时合金", &"skill_core":"共鸣技能芯", &"key":"古堡钥匙", &"exploration_tool":"旅人怀表",
	&"gear_epilogue":"齿轮回礼 · 终章", &"attack_upgrade":"共享攻击强化", &"skill_upgrade":"共享武器技能强化"
}
const GOODS := {
	"gun":"脉冲枪","intro_active_skill":"共鸣脉冲","B":"反冲炸弹","weapon_shuriken":"影步手里剑",
	"part_triple":"三联机芯","part_laser":"恒流晶匣","part_fan":"散华刃胚","part_boomerang":"回旋轮轴",
	"part_magnetic":"磁轨引信","part_singularity":"坍缩线圈","qi_harbor_rubbing":"饭铃刻线拓片",
	"qi_mine_notice":"矿班撤离条","qi_root_water_sketch":"根碗水痕拓片","qi_shift_connector":"交班接线片",
	"qi37_reed_heart":"空心芦芯","qi37_forest_fiber":"落枝韧纤","qi37_quiet_quartz":"不鸣石芯",
	"qi37_frost_oil":"霜封轴油","qi37_annealed_shell":"退火壳片","note":"音符","notes":"音符",
	"health":"生命补给","time_energy":"时能补给","resonance":"共鸣补给"
}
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

static func inventory_kind(id: String) -> StringName:
	if INVENTORY_KINDS.has(id): return INVENTORY_KINDS[id]
	if id in QUEST: return &"quest_item"
	if id in WORKSHOP: return &"branch_material"
	if EquipmentCatalog.ICONS.has(id): return &"equipment"
	return &""

static func item_title(kind: StringName,id: String,catalog_name: String) -> String:
	var title := catalog_name.strip_edges()
	# Several shop and exchange rows give a stock code instead of a display name.
	# Authored titles, equipment levels and quantities are kept when supplied.
	if not title.is_empty() and title!=id and title!="<null>":
		return title
	if kind==&"inventory_item": kind = inventory_kind(id)
	if kind==&"equipment": return str(EquipmentCatalog.item(id).get("name",title))
	if kind==&"weapon_branch" and WorldWeaponWorkshop.PRIMARY.has(id):
		return WorldWeaponWorkshop.PRIMARY[id].display_name
	return GOODS.get(id,NAMES.get(kind,title))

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
	var title := item_title(kind,item_id,display_name)
	if kind == &"ability" and item_id == WorldContentSites.INTRO_PULSE:
		title += "\n瞄准右下练习铃，%s。" % session.controller.router.weapon_skill_prompt("脉冲")
	if kind == &"equipment" and session.services.ledger().owned.get(item_id) == 1 and not session.services.active(item_id):
		title += "\n负荷 %d · 到充电站旁装上" % EquipmentCatalog.item(item_id).load
	view.make_caption(title)
	view.present(0.0)
	GameAudio.cue_acquisition(view)
	return view

func set_item(session: OrdinaryRoomSession,kind: StringName,id: String,path: String) -> void:
	if kind==&"inventory_item": kind = inventory_kind(id)
	if not path.is_empty() and ResourceLoader.exists(path,"Texture2D"):
		held_texture = load(path) as Texture2D
	elif kind==&"gear":
		held_texture = GEAR
		held_region = Rect2(8,12,32,32)
	elif kind==&"equipment":
		held_texture = EquipmentCatalog.ICONS.get(id)
	elif id=="gun" and kind in [&"ability",&"weapon_unlock"]:
		held_texture = PlainsOpening.GUN
		held_region = PlainsOpening.GUN_ART
	elif kind==&"ability" and id=="intro_active_skill":
		held_texture = PULSE
	elif kind==&"ability" and id in ["B","weapon_shuriken"]:
		set_weapon(session,WeaponDefinition.Mode.BOMB if id=="B" else WeaponDefinition.Mode.SHURIKEN)
	elif kind==&"ability" and id in ABILITIES:
		held_texture = ABILITY_ICONS
		held_region = Rect2(36*ABILITIES.find(id),0,36,36)
	elif kind==&"weapon_branch" and WorldWeaponWorkshop.PRIMARY.has(id):
		set_weapon(session,WorldWeaponWorkshop.PRIMARY[id].mode)
	elif kind==&"health_fragment":
		held_texture = HEALTH_SHARD
		held_region = Rect2(13,17,22,27)
	elif kind==&"resonance_fragment" or (kind==&"resource" and id=="resonance"):
		held_texture = RESONANCE_SHARD
		held_region = Rect2(8,13,32,30)
	elif kind==&"resource" and id in ["notes","note"]:
		held_texture = PlainsRefreshAssets.OBJECTS
		held_region = PlainsRefreshAssets.REGIONS[&"note"]
	elif kind==&"resource" and id=="health":
		held_texture = UnderworldActors.icon_texture(&"heart")
	else:
		var key: String = COUNTER_ICONS.get(kind,id)
		for sheet_row in COLLECTION_ROWS.size():
			var column: int = COLLECTION_ROWS[sheet_row].find(key)
			if column<0: continue
			held_texture = COLLECTION
			held_region = Rect2(column*36,sheet_row*36,36,36)
			break
	if held_texture==null: return
	if not held_region.has_area(): held_region = Rect2(Vector2.ZERO,held_texture.get_size())
	align_to_ink()

func align_to_ink() -> void:
	var source := held_texture
	var offset := Vector2.ZERO
	if held_texture is AtlasTexture:
		var atlas := held_texture as AtlasTexture
		source = atlas.atlas
		offset = atlas.region.position
	var rect := Rect2i(held_region.position+offset,held_region.size)
	var key := "%d,%d,%d,%d" % [rect.position.x,rect.position.y,rect.size.x,rect.size.y]
	var boxes: Dictionary = VISIBLE_BOUNDS.data.get(source.resource_path,{})
	if boxes.has(key):
		var box: Array = boxes[key]
		held_region = Rect2(Vector2(box[0],box[1])-offset,Vector2(box[2],box[3]))

func set_weapon(session: OrdinaryRoomSession,mode: int) -> void:
	if mode==WeaponDefinition.Mode.MACHINE:
		held_texture = MACHINE_GUN
		return
	var catalog := session.controller.shoot_ability.behavior().art_catalog()
	var weapon: Dictionary = catalog.held[str(mode)]
	held_texture = PlainsActorAssets.region_texture(weapon.texture,weapon.region)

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

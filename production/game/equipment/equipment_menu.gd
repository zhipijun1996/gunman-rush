class_name EquipmentMenu
extends CanvasLayer

const CLOCK := preload("res://game/presentation/ui/demo_ui_01/clockwork_theme.gd")
const UI_FONT := CLOCK.FONT
const SCROLL_TOUCH := preload("res://game/presentation/ui/menu_scroll_touch_adapter.gd")
var session: OrdinaryRoomSession
var mode := ""
var smith_npc := ""
var shortcut := Button.new()
var station := Button.new()
var shade := ColorRect.new()
var panel := PanelContainer.new()
var list := ItemList.new()
var detail := Label.new()
var portrait := TextureRect.new()
var item_name := Label.new()
var ledger_summary := Label.new()
var title := Label.new()
var preview := Label.new()
var hint := Label.new()
var apply := Button.new()
var rest := Button.new()
var quick := Button.new()
var close_button := Button.new()
var weapons := OptionButton.new()
var selected := ""
var quote := 0
var _return_menu := Callable()
var _detail_scroll := ScrollContainer.new()
var _detail_touch := SCROLL_TOUCH.new()
var _slots := HBoxContainer.new()
var _list_finger := -1
var _list_start := Vector2.ZERO
var _list_offset := 0.0
var _dragged := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	var theme := CLOCK.create_theme()
	theme.default_font_size = 21
	shortcut.theme = theme
	shortcut.text = "装备"
	shortcut.position = Vector2(12,12)
	add_child(shortcut)
	shortcut.pressed.connect(func(): open("select"))
	shortcut.focus_mode = Control.FOCUS_NONE
	station.theme = theme
	station.text = "休息与装配"
	station.focus_mode = Control.FOCUS_NONE
	station.hide()
	add_child(station)
	station.pressed.connect(func(): if at_station(): open("rest"))

	shade.color = Color(.025,.045,.046,.72)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.hide()
	panel.theme = theme
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(panel)
	panel.hide()
	get_viewport().size_changed.connect(_fit)
	_fit()
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",14)
	panel.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",16)
	layout.add_child(header)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size",30)
	title.add_theme_color_override("font_color",CLOCK.BRASS)
	header.add_child(title)
	header.add_child(weapons)
	weapons.item_selected.connect(func(index: int): session.select_world_weapon(weapons.get_item_metadata(index),quote); refresh())
	header.add_child(ledger_summary)
	_slots.add_theme_constant_override("separation",6)
	layout.add_child(_slots)
	for i in int(EquipmentCatalog.DATA.data.maximum_capacity):
		var slot := ColorRect.new()
		slot.custom_minimum_size.y = 10
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_slots.add_child(slot)
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",24)
	layout.add_child(content)
	list.custom_minimum_size.x = 350
	list.fixed_icon_size = Vector2i(48,48)
	list.add_theme_constant_override("v_separation",12)
	list.add_theme_constant_override("icon_margin",10)
	list.add_theme_color_override("font_color",CLOCK.PAPER)
	list.add_theme_color_override("font_selected_color",CLOCK.PAPER)
	list.add_theme_stylebox_override("panel",CLOCK.plate(CLOCK.INK,CLOCK.EDGE,10))
	list.add_theme_stylebox_override("selected",CLOCK.plate(CLOCK.RAISED,CLOCK.BRASS,0))
	list.add_theme_stylebox_override("selected_focus",list.get_theme_stylebox("selected"))
	content.add_child(list)
	list.item_selected.connect(_choose)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation",12)
	content.add_child(info)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation",16)
	info.add_child(heading)
	portrait.custom_minimum_size = Vector2(72,72)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(portrait)
	item_name.add_theme_font_size_override("font_size",26)
	item_name.add_theme_color_override("font_color",CLOCK.BRASS)
	heading.add_child(item_name)
	info.add_child(preview)
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info.add_child(_detail_scroll)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_scroll.add_child(detail)
	_detail_touch.scroll = _detail_scroll
	_detail_scroll.add_child(_detail_touch)
	layout.add_child(hint)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",16)
	layout.add_child(actions)
	actions.add_child(rest)
	rest.text = "休息并恢复"
	rest.pressed.connect(func(): submit("rest",""))
	actions.add_spacer(false)
	actions.add_child(quick)
	quick.pressed.connect(func(): submit("select",selected))
	actions.add_child(apply)
	apply.custom_minimum_size.x = 156
	apply.theme_type_variation = &"PrimaryButton"
	apply.pressed.connect(accept)
	close_button.text = "返回"
	close_button.custom_minimum_size.x = 120
	actions.add_child(close_button)
	close_button.pressed.connect(back)

func _fit() -> void:
	var safe := DemoUiModalMetrics.safe_rect(get_viewport())
	panel.size = (Vector2(1000,560) if list.visible else Vector2(800,400)).min(safe.size-Vector2(36,36))
	panel.position = (safe.get_center()-panel.size*.5).round()
	station.position = Vector2(safe.get_center().x-station.size.x*.5,safe.position.y+20).round()

func at_station() -> bool:
	return session.services.can_access.call("equip","")

func pause_label() -> String:
	var current := EquipmentCatalog.load_used(session.services.ledger().equipped)
	return "%s    负荷 %d / %d" % ["装卸装备" if at_station() else "装备背包",current,session.services.capacity()]

func _process(_delta: float) -> void:
	if session.room.station_animation == null: return
	var nearby := not get_tree().paused and session.lifetime.active and at_station()
	if nearby == station.visible: return
	station.visible = nearby
	if nearby: _fit()

# Mobile suspension may omit both the release and the canceled touch.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_cancel_touches()

func _cancel_touches() -> void:
	_list_finger = -1
	_dragged = false
	_detail_touch.cancel()

# ItemList's native pointer selection happens on press. Wait for lift on a
# touchscreen so a vertical swipe can browse a full bag without changing gear.
func _list_touch(event: InputEvent) -> bool:
	if not list.visible or not (event is InputEventScreenTouch or event is InputEventScreenDrag): return false
	var point: Vector2 = list.get_global_transform_with_canvas().affine_inverse()*event.position
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if not Rect2(Vector2.ZERO,list.size).has_point(point): return false
		if _list_finger == -1:
			_list_finger = event.index
			_list_start = point
			_list_offset = list.get_v_scroll_bar().value
			_dragged = false
		return true
	if event.index != _list_finger: return false
	if event is InputEventScreenDrag:
		if point.distance_to(_list_start) > 12: _dragged = true
		if _dragged: list.get_v_scroll_bar().value = _list_offset + _list_start.y-point.y
	else:
		_list_finger = -1
		if not _dragged and not event.canceled and Rect2(Vector2.ZERO,list.size).has_point(point):
			var index := list.get_item_at_position(point,true)
			if index >= 0:
				list.select(index)
				_choose(index)
	return true

func _choose(index: int) -> void:
	selected = str(list.get_item_metadata(index))
	show_detail()

func _input(event: InputEvent) -> void:
	var toggle: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I
	if panel.visible and (toggle or event.is_action_pressed("ui_cancel")):
		back()
	elif toggle and not get_tree().paused:
		open("select")
	elif not panel.visible or not _list_touch(event):
		return
	get_viewport().set_input_as_handled()

func open(context: String, npc := "", return_menu := Callable()) -> void:
	if not session.controller.active or (get_tree().paused and not panel.visible): return
	if context == "smith" and session.content_catalog != null and session.content_catalog.assigns_upgrade_owners():
		if session.content_sites == null or not session.content_sites.equipment_smith_here(npc): return
	smith_npc = npc if context == "smith" else ""
	mode = context if context == "smith" else ("rest" if at_station() else "select")
	_return_menu = return_menu
	station.hide()
	shade.show()
	panel.show()
	session.controller.router.clear("equipment")
	get_tree().paused = true
	refresh()
	_fit()
	if list.visible: list.grab_focus()
	elif rest.visible: rest.grab_focus()
	else: close_button.grab_focus()

# Returning to pause is intentional navigation. Starting rest or an award must
# instead close the panel and give the existing sequence exclusive pause control.
func back() -> void:
	var callback := _return_menu
	close()
	if callback.is_valid(): callback.call()

func close() -> void:
	if not panel.visible: return
	_return_menu = Callable()
	_cancel_touches()
	panel.hide()
	shade.hide()
	get_tree().paused = false
	session.controller.router.clear("equipment")

func refresh() -> void:
	var services := session.services
	var gear := services.ledger()
	quote = session.state.revision
	title.text = {"smith":"装备强化","rest":"充电站 · 装卸装备","select":"装备背包"}[mode]
	var current := EquipmentCatalog.load_used(gear.equipped)
	ledger_summary.text = "已装 %d 件    负荷 %d / %d    金币 %d" % [gear.equipped.size(),current,services.capacity(),gear.gold]
	for slot: ColorRect in _slots.get_children():
		slot.visible = slot.get_index() < services.capacity()
		slot.color = CLOCK.BRASS if slot.get_index() < current else CLOCK.RAISED
	weapons.clear()
	if session.content_catalog!=null:
		var available:=session.world_weapon_loadouts()
		for flag: String in available:
			var definition: WeaponDefinition=available[flag]
			weapons.add_item(definition.display_name)
			weapons.set_item_metadata(weapons.item_count-1,flag)
			if definition==session.controller.shoot_ability.weapon: weapons.select(weapons.item_count-1)
	weapons.visible=weapons.item_count>1
	var remembered := selected
	list.clear()
	selected = ""
	for id: String in EquipmentCatalog.DATA.data.items:
		if not gear.owned.has(id): continue
		if mode == "smith" and session.content_catalog != null and not session.content_catalog.upgrade_owned_by(id,smith_npc): continue
		var item := EquipmentCatalog.item(id)
		var level := " Lv%d" % gear.owned[id] if mode == "smith" and item.max_level > 1 else ""
		var status := "快捷" if gear.selected == id else ("已装" if services.active(id) else "未装")
		var label: String = item.name + level if mode == "smith" else "%s  %s  ·  %d" % [status,item.name,item.load]
		var index := list.add_item(label,EquipmentCatalog.ICONS[id])
		list.set_item_metadata(index,id)
		if services.active(id): list.set_item_custom_fg_color(index,CLOCK.TEAL)
		if selected == "" or remembered == id:
			list.select(index)
			selected = id
	list.visible = not selected.is_empty()
	if list.visible: list.ensure_current_is_visible.call_deferred()
	rest.visible = mode == "rest"
	show_detail()

func show_detail() -> void:
	_detail_scroll.scroll_vertical = 0
	portrait.visible = not selected.is_empty()
	preview.visible = mode != "smith" and not selected.is_empty()
	hint.text = ""
	hint.add_theme_color_override("font_color",CLOCK.MUTED)
	quick.hide()
	apply.hide()
	if selected.is_empty():
		portrait.texture = null
		item_name.text = "暂无可强化的装备" if mode == "smith" else "还没有装备"
		detail.text = "这位工匠只能强化指定装备。" if mode == "smith" else "探索支路或在商店购买装备。"
		if mode != "smith" and session.room.region_id == "windchime_plains":
			detail.text = "折返旧路的地洞里藏着一件装备。\n也可以去钟外小镇的米拉铃铺购买。"
		if mode == "select": hint.text = _station_hint()
		return
	var gear := session.services.ledger()
	var item := EquipmentCatalog.item(selected)
	var level := int(gear.owned[selected])
	portrait.texture = EquipmentCatalog.ICONS[selected]
	item_name.text = item.name
	detail.text = "%s\n\n%s" % [item.description,item.bounds]
	if selected == "G05": detail.text += "\n钟卫 HP %d / 6    冷却 %.1f 秒" % [session.equipment.fx.guard_hp,session.equipment.fx.cooldowns.get("G05",0)]
	apply.disabled = false
	if mode == "smith":
		_upgrade(item,level)
		return
	var equipped := session.services.active(selected)
	var capacity := session.services.capacity()
	var projected := EquipmentCatalog.load_used(gear.equipped) + (-1 if equipped else 1)*int(item.load)
	var over := projected > capacity
	var effect := "主动" if item.get("active",false) else "被动"
	if item.max_level > 1: effect += " Lv%d" % level
	preview.text = "%s · 负荷 %d     %s %d / %d" % [effect,item.load,"卸下后" if equipped else "装上后",projected,capacity]
	preview.add_theme_color_override("font_color",CLOCK.CORAL if over else CLOCK.TEAL)
	quick.visible = equipped and item.get("active",false)
	quick.text = "已设为快捷" if selected == gear.selected else "设为快捷"
	quick.disabled = selected == gear.selected
	apply.visible = mode == "rest"
	apply.text = "卸下" if equipped else "装上"
	if mode == "select": hint.text = _station_hint()
	if not equipped and not EquipmentCatalog.legal_loadout(gear.owned,gear.equipped + [selected],capacity):
		apply.disabled = true
		hint.add_theme_color_override("font_color",Color("ffa68c"))
		var issue := "超出负荷 %d，先卸下其他装备" % (projected-capacity) if over else ""
		for id: String in gear.equipped:
			var other := EquipmentCatalog.item(id)
			if not item.get("exclusive_group","").is_empty() and item.exclusive_group == other.get("exclusive_group",""):
				issue = "先卸下「%s」" % other.name
				if over: issue += " · 超出负荷 %d" % (projected-capacity)
				break
		hint.text = issue + (" · 仅充电站可装卸" if mode == "select" else "")

func _station_hint() -> String:
	return "到充电站旁装卸装备（钟外小镇 · 西驿休息室）" if session.room.region_id == "windchime_plains" else "到充电站旁装卸装备"

func _upgrade(item: Dictionary, level: int) -> void:
	if item.max_level == 1:
		detail.text += "\n固定效果"
		return
	if level >= item.max_level:
		detail.text += "\n已强化至最高等级"
		return
	apply.show()
	var upgrade_quote := session.services.equipment_upgrade_quote(selected, level + 1)
	if not upgrade_quote.get("ok", false):
		apply.text = "强化不可用"
		apply.disabled = true
		detail.text += "\n当前装备的强化报价不可用。"
		return
	apply.text = "强化至 Lv%d · %d 金币" % [level+1,int(upgrade_quote.price)]
	apply.disabled = session.services.ledger().gold < int(upgrade_quote.price)
	var effects := PackedStringArray()
	for key: String in item.parameters:
		var values: Variant = item.parameters[key]
		if values is Array:
			effects.append("%s → %s" % [values[level-1],values[level]])
	detail.text += "\nLv%d → Lv%d   %s" % [level,level+1,"  /  ".join(effects)]

func accept() -> void:
	if not apply.visible or apply.disabled: return
	var kind := "upgrade" if mode == "smith" else ("unequip" if session.services.active(selected) else "equip")
	submit(kind,selected)

func submit(kind: String, id: String) -> void:
	if kind == "rest":
		if not session.begin_station_rest(quote): detail.text = "请在充电站旁站稳后休息。"
		return
	var accepted := session.equipment_transaction(kind,id,quote,smith_npc)
	refresh()
	if panel.visible and list.visible and get_viewport().gui_get_focus_owner() == null: list.grab_focus()
	if not accepted:
		hint.text = "未能保存更改，请重试。"
		hint.add_theme_color_override("font_color",Color("ffa68c"))

func _exit_tree() -> void:
	if panel.visible and is_inside_tree(): get_tree().paused = false

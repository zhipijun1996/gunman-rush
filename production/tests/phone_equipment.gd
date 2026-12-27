extends SceneTree
## Unified shell, isolated native profile, viewport fingers. Skip the roads
## between P01, P17 and P08. The pickup and trip into the station use the
## live controller. Only the final limits/shortcut test seeds inventory.
const Stage = preload("res://game/room_play/stage/host.gd")
const Touch = preload("res://tests/plains_touch_driver.gd")
var touch := Touch.new()
var slot := Stage.Profile.new()
var shell: WorldShell
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)
	return ok

func ticks(n: int) -> void:
	for i in n: await physics_frame

func tap(point: Vector2) -> void:
	touch.finger(Touch.USE,point,true)
	await process_frame
	touch.lift(Touch.USE)
	await ticks(4)

func menu_button(id: String) -> Button:
	return shell.page_host.find_child(id,true,false) as Button

func press(button: Button) -> bool:
	if not check(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled,"available button"): return false
	var bounds := button.get_global_rect()
	if not check(root.get_visible_rect().encloses(bounds) and bounds.size.y >= 48,"on-screen touch target "+button.text): return false
	await tap(bounds.get_center())
	return true

func pause_bag() -> bool:
	var bag := shell.world.active.equipment_menu
	await tap(touch.controls.pause_button.get_center())
	if not check(shell.page == &"pause" and paused and "负荷" in menu_button("Equipment").text,"pause reports load"): return false
	if not await press(menu_button("Equipment")): return false
	return check(paused and bag.panel.visible and not bag.station.visible,"one modal, no station tap behind panel")

func walk(x: float) -> void:
	var s := shell.world.active
	var delta := x-s.player.position.x
	touch.move(signf(delta))
	await ticks(roundi(absf(delta)*60/s.player.tuning.ground_speed))
	touch.move(0)
	await ticks(42)

func pickup() -> bool:
	if not await press(menu_button("BeginAdventure")): return false
	var host := shell.world as Stage
	touch.attach(host.active)
	await ticks(120)
	touch.move(1)
	await ticks(17)
	touch.jump(true)
	await ticks(33)
	touch.jump(false)
	await ticks(35)
	touch.move(0)
	await ticks(27)
	touch.interact()
	await ticks(139)
	print("P01 ",host.active.player.position," ",host.active.state.value.flags)
	if not check(host.active.state.has("gun") and not paused,"ordinary P01 pickup"): return false
	if not await pause_bag(): return false
	var bag := host.active.equipment_menu
	if not check(bag.list.item_count == 0 and "0 / 8" in bag.ledger_summary.text and "折返旧路" in bag.detail.text,"gun does not give equipment"): return false
	if not await press(bag.close_button) or not await press(menu_button("Resume")): return false
	host.enter_room("P17","d010")
	await ticks(10)
	var s := host.active
	if not check(s.room.room_id == "P17" and s.services.ledger().owned.is_empty(),"empty-handed P17 landing"): return false
	touch.attach(s)
	touch.move(1)
	await ticks(140)
	touch.move(0)
	await ticks(8)
	touch.move(1)
	touch.jump(true)
	await ticks(12)
	touch.jump(false)
	touch.fire(Vector2.LEFT)
	await ticks(35)
	touch.move(0)
	await ticks(20)
	await walk(1656)
	await walk(1436)
	if not check(s.content_sites.near("wr_P17_primary"),"reach the lower alcove"): return false
	touch.interact()
	await ticks(4)
	if not check(s.acquisition.active and "负荷 1" in s.acquisition.presentation.caption.text and
		"充电站" in s.acquisition.presentation.caption.text and s.state.value.receipts.has("wr_P17_primary") and
		s.services.ledger().owned == {"G02":1} and not s.services.active("G02"),"one saved G02, first acquisition guidance"): return false
	print("P17 ",s.player.position," ",s.acquisition.presentation.caption.text)
	await s.acquisition.finished
	if not await pause_bag(): return false
	bag = s.equipment_menu
	if not check(bag.mode == "select" and not bag.apply.visible and "装上后 1 / 8" in bag.preview.text
		and "充电站" in bag.hint.text and not s.equipment_transaction("equip","G02",s.state.revision),"field bag previews, cannot equip"): return false
	for down: bool in [true,false]:
		var b := InputEventJoypadButton.new()
		b.button_index = JOY_BUTTON_B
		b.pressed = down
		root.push_input(b,true)
		await ticks(2)
	if not check(shell.page == &"pause" and paused and not bag.panel.visible,"gamepad back returns to pause"): return false
	return await press(menu_button("Resume"))

func fitting() -> bool:
	var host := shell.world
	host.enter_room("P08","d007")
	await ticks(10)
	touch.attach(host.active)
	await walk(345)
	touch.interact()
	await ticks(100)
	var s := host.active
	if not check(s.interior_id == "west_station","enter west station on foot"): return false
	touch.attach(s)
	await walk(504)
	var bag := s.equipment_menu
	if not check(bag.station.is_visible_in_tree() and bag.at_station(),"charging station offers touch action"): return false
	if not await pause_bag(): return false
	if not check(bag.mode == "rest" and bag.apply.text == "装上" and bag.rest.visible,"pause permits fitting at station"): return false
	var revision := s.state.revision
	var cycle := int(s.state.value.cycle)
	var saved := FileAccess.get_file_as_bytes(slot.path)
	slot.blocked = true
	var clicked := await press(bag.apply)
	slot.blocked = false
	if not clicked or not check(revision == s.state.revision and not s.services.active("G02") and
		saved == FileAccess.get_file_as_bytes(slot.path) and "未能保存" in bag.hint.text,"write rejection leaves state and disk intact"): return false
	if not await press(bag.apply): return false
	if not check(s.services.active("G02") and "1 / 8" in bag.ledger_summary.text and "卸下后 0 / 8" in bag.preview.text and
		bag.apply.text == "卸下" and slot.load_profile().payload.services.equipped == ["G02"],"one tap equips and saves"): return false
	if not await press(bag.apply) or not check(not s.services.active("G02") and "0 / 8" in bag.ledger_summary.text,"unload"): return false
	if not await press(bag.close_button) or not await press(menu_button("Resume")): return false
	if not await press(bag.station) or not await press(bag.apply) or not await press(bag.close_button): return false
	if not check(not paused and s.services.active("G02") and s.state.value.cycle == cycle,"station shortcut equips without resting"): return false
	print("P08 ",s.player.position," ",bag.ledger_summary.text," revision ",s.state.revision)
	await tap(touch.controls.pause_button.get_center())
	if not await press(menu_button("SaveAndTitle")): return false
	var before := FileAccess.get_file_as_bytes(slot.path)
	if not await press(menu_button("ContinueAdventure")): return false
	await ticks(12)
	s = shell.world.active
	touch.attach(s)
	return check(s.interior_id == "west_station" and s.services.active("G02") and s.state.value.receipts.has("wr_P17_primary")
		and before == FileAccess.get_file_as_bytes(slot.path),"read-only title restart restores receipt and load")

func select_row(bag: EquipmentMenu,id: String) -> bool:
	var list := bag.list
	for y in range(18,int(list.size.y)-12,12):
		var point := Vector2(list.size.x*.5,y)
		var index := list.get_item_at_position(point,true)
		if index >= 0 and list.get_item_metadata(index) == id:
			await tap(list.get_global_transform_with_canvas()*point)
			return check(bag.selected == id,"touch list row "+id)
	return check(false,"missing row "+id)

func swipe(bag: EquipmentMenu,direction: int) -> void:
	var center := bag.list.get_global_rect().get_center()
	var distance := Vector2(0,direction*90)
	var old := bag.selected
	touch.finger(Touch.USE,center-distance,true)
	touch.drag(Touch.USE,center+distance)
	touch.lift(Touch.USE)
	await ticks(4)
	check(old == bag.selected,"swipe retains selection")

func interrupted_touches(bag: EquipmentMenu) -> void:
	var revision := bag.session.state.revision
	var list := bag.list
	for pair in [[Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_FOCUS_IN],
			[Node.NOTIFICATION_APPLICATION_PAUSED,Node.NOTIFICATION_APPLICATION_RESUMED]]:
		var old := bag.selected
		var target := 1 if old == list.get_item_metadata(0) else 0
		var row := list.get_global_transform_with_canvas()*list.get_item_rect(target,true).get_center()
		var canceled := InputEventScreenTouch.new()
		canceled.index = 7
		canceled.position = row
		canceled.canceled = true
		touch.finger(7,row,true)
		root.push_input(canceled,true)
		check(bag.selected == old and bag._list_finger == -1,"canceled press does not select")
		touch.finger(7,row,true)
		bag.propagate_notification(pair[0])
		bag.propagate_notification(pair[1])
		# Finger 7's old release may arrive after a different finger starts.
		touch.finger(0,row,true)
		touch.lift(7)
		check(bag.selected == old,"late release does not select")
		touch.lift(0)
		check(bag.selected == list.get_item_metadata(target),"new finger selects after interruption")
		var center := list.get_global_rect().get_center()
		touch.finger(0,center,true)
		touch.drag(0,center-Vector2(0,80))
		touch.lift(0)
		check(list.get_v_scroll_bar().value > 0 and bag.selected == list.get_item_metadata(target),"new finger scrolls list")
		list.get_v_scroll_bar().value = 0
		bag.detail.text = "scroll test\n".repeat(24)
		await ticks(4)
		center = bag._detail_scroll.get_global_rect().get_center()
		touch.finger(7,center,true)
		bag.propagate_notification(pair[0])
		bag.propagate_notification(pair[1])
		touch.finger(0,center,true)
		touch.drag(0,center-Vector2(0,60))
		touch.lift(0)
		touch.lift(7)
		check(bag._detail_scroll.scroll_vertical > 0,"new finger scrolls details after interruption")
		bag.show_detail()
	check(bag.panel.visible and paused and revision == bag.session.state.revision,"interruption never applies equipment")

func limits() -> bool:
	var s := shell.world.active
	await walk(504)
	var seed := s.state.candidate()
	for id in ["103","104","117","P26","B01"]: seed.services.owned[id] = 1
	seed.services.equipped = ["G02","117","103","P26"]
	seed.services.selected = "103"
	if not check(s.state.commit(seed,s.state.revision),"fixture with full load and two active choices"): return false
	touch.interact()
	await ticks(8)
	var bag := s.equipment_menu
	if not check(bag.mode == "rest" and bag.panel.visible,"up gesture opens same station menu"): return false
	await interrupted_touches(bag)
	await swipe(bag,-1)
	if not await select_row(bag,"B01"): return false
	var saved := FileAccess.get_file_as_bytes(slot.path)
	var revision := s.state.revision
	await tap(bag.apply.get_global_rect().get_center())
	print("Full-load fixture ",bag.preview.text," ",bag.hint.text)
	if not check(bag.apply.disabled and "9 / 8" in bag.preview.text and "超出负荷 1" in bag.hint.text and
		not s.equipment_transaction("equip","B01",revision) and s.state.revision == revision and saved == FileAccess.get_file_as_bytes(slot.path),"overload rejected by UI and ledger"): return false
	await swipe(bag,1)
	if not await select_row(bag,"104") or not check(bag.apply.disabled and "逐时弹芯" in bag.hint.text,"conflicting core identified"): return false
	if not await select_row(bag,"117") or not await press(bag.quick) or not check(s.services.ledger().selected == "117","station quick slot"): return false
	if not await press(bag.close_button): return false
	await walk(320)
	if not await pause_bag() or not await select_row(bag,"103") or not await press(bag.quick): return false
	return check(not bag.apply.visible and s.services.ledger().selected == "103" and
		slot.load_profile().payload.services.selected == "103","field quick slot saves without permitting fitting")

func run() -> void:
	slot.configure_plains("phone_gear_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	shell = preload("res://game/application/world_shell.tscn").instantiate()
	shell.storage = slot
	root.add_child(shell)
	touch.viewport = root
	await ticks(6)
	if await pickup() and await fitting(): await limits()
	await preload("res://tests/world_audio_cleanup.gd").drain(shell)
	shell.free()
	await process_frame
	for suffix in ["",".backup",".tmp",".corrupt"]:
		if FileAccess.file_exists(slot.path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot.path+suffix))
	print("PHONE EQUIPMENT checks=",checks," failures=",failures)
	quit(1 if failures else 0)

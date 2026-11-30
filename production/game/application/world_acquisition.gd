class_name WorldAcquisition
extends Node
## Observes completed reward receipts. Restoration and level upgrades never replay a pickup.
signal started(kind: StringName, id: String)
signal finished

const DURATION := 1.8
const EASE_SECONDS := 0.34
const ABILITY_NAMES := {"intro_active_skill":"共鸣脉冲","W":"壁攀装置","H":"钩索","D":"二段跳","Q":"反冲保护"}
var session: OrdinaryRoomSession
var active := false
var elapsed := 0.0
var menu_suspended := false
var accepted_revision := -1
var presentation: WorldAcquisitionPresentation
var _source_rows: Dictionary = {}
var _previous: Dictionary
var _pending: Array[Dictionary] = []
var _center: Vector2
var _zoom: Vector2
var _suspended := false

func install(host: OrdinaryRoomSession) -> void:
	session = host
	process_mode = PROCESS_MODE_ALWAYS
	set_physics_process(false)
	if session.content_catalog != null:
		for row: Dictionary in session.content_context.get("rewards",[]):
			if row.reward_kind in ["equipment","movement_ability","active_skill","lost_gear","weapon_unlock"]:
				_source_rows[row.id] = row
	_previous = session.state.value
	session.state.committed.connect(_committed)

func _committed(revision: int) -> void:
	var current := session.state.value
	var before := _previous
	_previous = current
	for key: String in current.receipts:
		if before.receipts.has(key) or int(current.receipts[key].revision) != revision: continue
		var row: Dictionary = _source_rows.get(key,{})
		var item := ""
		var kind: StringName
		var title := ""
		match str(row.get("reward_kind","")):
			"equipment":
				kind = &"equipment"
				item = row.catalog_id
			"movement_ability","active_skill","weapon_unlock":
				kind = &"ability"
				item = row.existing_world_event
				if item in before.flags or item not in current.flags: continue
				title = ABILITY_NAMES.get(item,row.get("display_name",""))
			"lost_gear":
				kind = &"gear"
				item = row.formal_item_id
			_:
				# Ordinary rooms can also use authored local equipment sources or physical gear actions.
				if current.receipts[key].has("action"):
					var action := session.state.content.action(current.receipts[key].action)
					if action.get("type") == "time_gear":
						item = action.reward_id
						kind = &"gear"
				elif key.begins_with("equipment:"):
					for source: String in current.services.claimed:
						if not before.services.claimed.has(source):
							item = EquipmentCatalog.REWARDS.data[source]
							kind = &"equipment"
		if item.is_empty(): continue
		if kind == &"equipment":
			if before.services.owned.has(item) or not current.services.owned.has(item): continue
			title = EquipmentCatalog.item(item).name
		elif kind == &"gear":
			if item in before.gear_ids.carried or item in before.gear_ids.delivered or item not in current.gear_ids.carried: continue
			title = "失步齿轮 "+item
		_pending.append({"kind":kind,"id":item,"title":title})
		accepted_revision = revision
	if not active and not _pending.is_empty(): _begin()

func _begin() -> void:
	var reward: Dictionary = _pending.pop_front()
	active = true
	elapsed = 0.0
	if session.content_sites != null and is_instance_valid(session.content_sites.menu):
		session.content_sites.menu.close()
		session.content_sites.hint.hide()
	session.controller.router.clear("acquisition")
	session.controller.air_focus_ability.stop()
	session.controller.active = false
	_center = session.camera.global_position
	_zoom = session.camera.zoom
	presentation = WorldAcquisitionPresentation.show_for(session,reward.kind,reward.id,reward.title)
	get_tree().paused = true
	set_physics_process(true)
	started.emit(reward.kind,reward.id)

func suspend_menu(value: bool) -> void:
	menu_suspended = value
	_update_suspension()

func _update_suspension() -> void:
	var value := menu_suspended or not session.controller.router.has_application_focus
	if value != _suspended and is_instance_valid(presentation):
		_suspended = value
		presentation.set_suspended(value)

func _physics_process(delta: float) -> void:
	if not active: return
	_update_suspension()
	if _suspended: return
	elapsed = minf(elapsed+delta,DURATION)
	var weight := smoothstep(0,EASE_SECONDS,elapsed)*(1.0-smoothstep(DURATION-EASE_SECONDS,DURATION,elapsed))
	session.camera.frame_acquisition(_center,_zoom,weight)
	presentation.present(elapsed/DURATION)
	if elapsed >= DURATION:
		_finish()
		if not _pending.is_empty(): _begin()

func _finish() -> void:
	active = false
	set_physics_process(false)
	presentation.finish()
	presentation = null
	session.camera.frame_acquisition(_center,_zoom,0)
	session.controller.router.clear("acquisition_finished")
	var keyboard := session.player.get_node_or_null("KeyboardMouseAdapter") as KeyboardMouseAdapter
	if keyboard != null: keyboard.observe_current_key_neutral()
	session.controller.active = not session.controller.actor_resources.health.terminal
	get_tree().paused = menu_suspended
	finished.emit()

func _exit_tree() -> void:
	if active:
		active = false
		if is_instance_valid(presentation): presentation.finish()
		get_tree().paused = menu_suspended

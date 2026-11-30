extends SceneTree
## Committed pickups use the same ceremony in the actual shell, even with a hostile alive.
var failures := 0
var shown: Array = []
var finished_frames: Array = []

class Slot extends PlayableWorldSave:
	var reject := false
	func commit(data: Dictionary, revision: int) -> bool:
		return not reject and super.commit(data,revision)

func _initialize() -> void: run.call_deferred()
func ticks(count: int) -> void:
	for frame in count: await physics_frame
func check(result: bool, description: String) -> void:
	if not result:
		failures += 1
		printerr("FAIL important pickup ",description)

func run() -> void:
	var slot := Slot.new()
	slot.configure_world("user://acquisition_test_%d.json"%OS.get_process_id(),false)
	var shell := WorldShell.new()
	shell.storage = slot
	root.add_child(shell)
	shell.request_new_game()
	var host := shell.world
	host.enter_room("P03","d002")
	await ticks(10)
	var room := host.active
	var source := "wr_TG02"
	var prior := room.state.candidate()
	prior.flags.append("W")
	check(room.state.commit(prior,room.state.revision) and shown.is_empty(),"prepare the eastern alcove's prior wall-climb right")
	var site := room.room_dressing as WorldRoomDressing
	var enemy: EnemyActor = room.room.enemies.ravine_floor_grub
	var gear: WorldSpriteAnimation = site.objects[source].get_child(0)
	check(gear.scale.x>1.4 and gear.is_visible_in_tree(),"the unclaimed gear uses enlarged native artwork")
	room.acquisition.started.connect(func(kind: StringName,id: String): shown.append([kind,id]))
	room.acquisition.finished.connect(func(): finished_frames.append([room.camera.zoom,room.camera.global_position]))
	room.player.reset_at(site.points[source])
	await ticks(20)
	check(room.player.is_on_floor() and shown.is_empty() and site.in_reach(source),"standing inside the collection radius leaves the gear untouched")
	slot.reject=true
	room.controller.router.request_action(&"interact")
	await ticks(4)
	check(shown.is_empty() and gear.is_visible_in_tree() and not room.state.value.receipts.has(source),"a failed write leaves the gear on its plinth and allows a retry")
	slot.reject=false
	room.controller.router.request_action(&"interact")
	await ticks(3)
	if not room.acquisition.active:
		check(false,"normal grounded input starts the gear ceremony")
	else:
		var zoom_before:=room.acquisition._zoom
		var center_before:=room.acquisition._center
		var before:=room.player.position
		var hostile:=enemy.motor.position
		var shots: Array=[]
		room.controller.shoot_ability.shot_fired.connect(func(_aim: Vector2,_packet: int):shots.append(true))
		check(shown==[[&"gear","TG02"]] and not gear.is_visible_in_tree() and slot.load_profile().payload.receipts.has(source),"receipt, ground object and a single presentation agree")
		check(not room.controller.active and paused,"gameplay is locked during the accepted reward")
		room.controller.router.set_move_axis(1)
		room.controller.router.request_action(&"shoot_release",Vector2.RIGHT)
		host.transfer("d017","P13")
		await ticks(32)
		check(not host.crossing and host.active==room and enemy.motor.position==hostile and room.player.position==before and shots.is_empty(),"a roaming enemy, a pending shot, the player and passage stay frozen")
		check(room.camera.zoom.x>zoom_before.x*1.1 and root.get_visible_rect().has_point(room.player.get_global_transform_with_canvas().origin),"the active camera zooms in without losing the player")
		shell.handle_back()
		var held:=room.acquisition.elapsed
		await ticks(30)
		check(shell.page==&"pause" and room.acquisition.elapsed==held,"opening pause holds the actual presentation clock")
		shell.handle_back()
		check(shell.page==&"play" and paused and room.acquisition.active,"returning from pause resumes only the ceremony")
		await room.acquisition.finished
		check(finished_frames==[[zoom_before,center_before]] and room.controller.active and not paused,"normal framing and the controller return together")
		await ticks(10)
		check(room.player.position.distance_to(before)<1 and shots.is_empty() and enemy.motor.position!=hostile,"hostile movement restarts without replaying input acquired during the ceremony")
		room.controller.router.request_action(&"interact")
		await ticks(4)
		check(shown.size()==1 and room.state.value.gear_ids.carried.count("TG02")==1,"repeat interaction has no second reward or ceremony")
	host.enter_room("P17","d010")
	await ticks(10)
	room=host.active
	room.acquisition.started.connect(func(kind: StringName,id: String):shown.append([kind,id]))
	var id:="wr_P17_primary"
	room.player.reset_at(room.content_sites.positions[id])
	await ticks(12)
	room.controller.router.request_action(&"interact")
	await ticks(4)
	check(room.acquisition.active and shown.back()==[&"equipment","G02"] and not room.content_sites.menu.visible_panel(),"the actual equipment pickup uses the same sequence without an extra dialogue")
	shell.handle_back()
	shell.return_title()
	check(shell.page==&"title" and not paused and shell.world==null,"save and title can tear down a suspended ceremony")
	shell.continue_game()
	await ticks(12)
	room=shell.world.active
	check(room.room.room_id=="P17" and not room.acquisition.active and room.controller.active and not paused and room.state.value.services.owned.has("G02") and "TG02" in room.state.value.gear_ids.carried,"continue restores both receipts without replay")
	await room.audio_service.shutdown()
	shell.free()
	for suffix: String in ["",".backup",".tmp"]:
		if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
	print("IMPORTANT ACQUISITION failures=",failures)
	quit(1 if failures else 0)

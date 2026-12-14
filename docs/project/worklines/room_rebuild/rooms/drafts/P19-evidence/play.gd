extends SceneTree
const Touch := preload("res://tests/plains_touch_driver.gd")
const ROOM := "P19"
const DR := "res://../docs/project/worklines/room_rebuild/rooms/drafts/"
class Candidate extends FieldTerracePilot:
	func read_destination(id: String) -> Dictionary:
		if id == ROOM: return WorldRoomDocument.read(DR+ROOM+"-candidate.json")
		return super(id)
var host := Candidate.new()
var touch := Touch.new()
var checks := 0
var failures := 0
var frames := 0
var capturing := false
var frame_dir := OS.get_environment("CAPTURE_DIR")
var mode := ""
var trace: Node
func _initialize() -> void: run.call_deferred()
func set_recording(on: bool) -> void:
	if frame_dir.is_empty(): return
	capturing=on
	RenderingServer.render_loop_enabled=on

func record_frame() -> void:
	if not capturing or Engine.get_physics_frames()%2!=0: return
	var image:=root.get_texture().get_image()
	image.resize(800,450,Image.INTERPOLATE_NEAREST)
	image.save_jpg(frame_dir.path_join("%04d.jpg"%frames),.87)
	frames+=1

func ticks(count: int) -> void:
	for i in count: await physics_frame

func rebind(_id: String) -> void:
	touch.attach(host.active)

func verify(ok: bool, label: String) -> bool:
	checks += 1
	if not ok: failures += 1
	var body := "unknown"
	if host.active != null: body = host.active.room.room_id + " " + str(host.active.player.position)
	print("PASS " if ok else "FAIL ",label," @ ",body," ",host.last_error)
	return ok

func walk(x: float, room := "", limit := 180) -> bool:
	var session := host.active
	var side := signf(x-session.player.position.x)
	touch.move(side)
	for frame in limit:
		if host.active != session:
			touch.move(0)
			return not room.is_empty() and host.active.room.room_id == room
		if (x-session.player.position.x)*side<=1:
			touch.move(0)
			return true
		await physics_frame
	touch.move(0)
	return false

func stand(y: float, count := 110) -> bool:
	for frame in count:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y - y) < 2.5: return true
		await physics_frame
	return false

func cross(id: String, door: String, limit := 130) -> bool:
	for frame in limit:
		if host.active.room.room_id == id and not host.crossing:
			touch.move(0)
			touch.jump(false)
			return host.active.state.value.entry == door
		await physics_frame
	return false

func jump_mark(x: float, y: float) -> bool:
	var side := signf(x-host.active.player.position.x)
	touch.move(side)
	touch.jump(true)
	var moved := await walk(x)
	var landed := await stand(y)
	touch.jump(false)
	await ticks(5)
	return moved and landed

func clear_enemy(id: String) -> bool:
	var enemy: EnemyActor = host.active.room.enemies[id]
	for i in 9:
		if enemy.health.terminal: return true
		touch.fire(host.active.player.position.direction_to(enemy.motor.position))
		await ticks(32)
	return enemy.health.terminal

func arm_trace(entry: String, departure: String) -> bool:
	var path := OS.get_environment("TRACE_FILE")
	if path.is_empty(): return true
	trace = load(ProjectSettings.globalize_path("res://../tools/room_review/candidate_route_trace.gd").simplify_path()).new()
	root.add_child(trace)
	return trace.arm(host,ROOM,entry,ProjectSettings.globalize_path(DR+ROOM+"-candidate.json").simplify_path(),path,departure)==OK
func snap(id: String) -> void:
	var folder := OS.get_environment("SNAP_DIR")
	if folder.is_empty():return
	await RenderingServer.frame_post_draw
	var picture := host.get_viewport().get_texture().get_image()
	picture.save_webp(folder.path_join(id+".webp"),false,.91)
func recoil(x: float, y: float) -> bool:
	touch.jump(true)
	await ticks(21)
	touch.fire(Vector2.DOWN)
	await ticks(4)
	var moved := await walk(x)
	var landed := await stand(y)
	touch.jump(false)
	await ticks(5)
	return moved and landed
func bell_at(target: Vector2, high: bool) -> bool:
	var basin: WorldWaterLevel = host.active.room.element_runtime.nodes.spillway_basin
	var start := basin.high
	var count := 0
	while basin.high == start and count < 3:
		touch.fire(host.active.player.position.direction_to(target))
		await ticks(38)
		count += 1
	await ticks(95)
	print("WATER y=",basin.actual_surface_y," float=",host.active.room.element_runtime.nodes.weighing_pontoon.position.y)
	return basin.high==high and is_equal_approx(basin.actual_surface_y,721.0 if high else 857.0)

func exercise() -> void:
	if mode=="reverse":
		host.enter_room("P20","d331")
		await ticks(10)
		if not verify(arm_trace("d331","d330"),"arm P20 approach"):return
		touch.jump(true)
		if not verify(await cross("P19","d331") and await stand(1092),"return through the paired outlet from P20"):return
		set_recording(true)
		await snap("return")
		if not verify(await walk(441) and await jump_mark(655,1092),"jump the grate teeth on the dry floor of the lower gallery"):return
		if not verify(await jump_mark(873,1092),"cross over the moving scour wheel to the eastern access rack"):return
		if not verify(await walk(919) and await jump_mark(951,966) and await jump_mark(944,839),"climb inside the former filled lower abutment"):return
		if not verify(await recoil(993,696),"emerge from the lower access at the east monitoring berth"):return
		if not verify(await clear_enemy("silt_channel_scout"),"defeat the patrolling east-bank runner from the upper side"):return
		if not verify(await bell_at(Vector2(1001,558),false) and await bell_at(Vector2(1001,558),true),"lower then raise the real pontoon from the upstream side"):return
		if not verify(await walk(918) and await jump_mark(702,682) and await walk(596) and await jump_mark(405,631),"cross the raised float to west crown"):return
		if not verify(await walk(368) and await recoil(370,409),"ascend the open west inspection well from the weir crown"):return
		if not verify(await recoil(368,246),"use the underside of the upper gallery to climb from the west"):return
		if not verify(await walk(576),"line up underneath the visible intake hatch"):return
		touch.jump(true)
		await ticks(21)
		touch.fire(Vector2.DOWN)
		if not verify(await cross("P02","d330"),"recoil directly out through the actual upper intake into P02"):return
	else:
		host.enter_room("P02","d330")
		await ticks(15)
		if not verify(arm_trace("d330","d331"),"arm P02 approach"):return
		if not verify(await walk(1600,"P19") and await cross("P19","d330") and await stand(60),"P02 to P19 through actual upper hatch"):return
		set_recording(true)
		await snap("arrival")
		if not verify(await walk(679) and await stand(246),"drop into the upper inspection well"):return
		if not verify(await jump_mark(888,233),"cross the well to the eastern gauge gallery above the water"):return
		if mode in ["high","flood","west"]:
			if not verify(await walk(813) and await stand(476),"drop from the outer lip to the braced inspection walk"):return
			if not verify(await walk(681) and await stand(682),"steer from the catwalk onto the high pontoon"):return
			if not verify(await walk(595) and await jump_mark(405,631),"use the water-height shortcut to the western crown"):return
			await snap("deck")
			if mode=="west":
				if not verify(await walk(351) and await stand(631),"stand clear of the west bell"):return
				var basin: WorldWaterLevel = host.active.room.element_runtime.nodes.spillway_basin
				var target := Vector2(419,611)
				touch.fire(host.active.player.position.direction_to(target))
				await ticks(110)
				var deck: Node2D = host.active.room.element_runtime.nodes.weighing_pontoon
				print("WATER y=",basin.actual_surface_y," float=",deck.position.y)
				if not verify(not basin.high and is_equal_approx(basin.actual_surface_y,857.0) and is_equal_approx(deck.position.y,845.0),"one west shot drains the basin and lowers the pontoon"):return
			if mode=="flood":
				var health:float=host.active.controller.actor_resources.health.current
				await walk(511)
				await ticks(100)
				if not verify(await stand(631) and absf(host.active.player.position.x-360)<3 and host.active.controller.actor_resources.health.current==health-1,"miss the high pontoon, lose one health to the live water volume and recover on the west crown"):return
			if not verify(not host.active.room.enemies.silt_channel_scout.health.terminal,"leave the eastern bank patrol untouched"):return
			if not verify(await walk(87) and await stand(837) and await walk(170) and await stand(968),"descend the outlet from the dry crown"):return
			if not verify(await walk(212,"P20") and await cross("P20","d331"),"reach P20 via the west outlet"):return
		else:
			if not verify(await walk(912) and await clear_enemy("dry_bank_grub"),"clear the patrol over the bank bell"):return
			if not verify(await walk(814) and await stand(476) and await walk(1028) and await stand(696),"descend the braced catwalk into the east monitoring berth"):return
			if not verify(await clear_enemy("silt_channel_scout"),"deal with the five-coin sluice runner"):return
			if not verify(await walk(997) and await bell_at(Vector2(1001,558),false),"shoot the east bell; water drains and the floating deck goes down"):return
			if not verify(await walk(882) and await stand(839),"step into the newly dry sluice"):return
			if not verify(await walk(853) and await stand(1092),"drop through the drained opening into the excavated service gallery"):return
			await snap("dry")
			if not verify(await jump_mark(642,1092),"clear the moving scouring wheel underneath the basin"):return
			if not verify(await walk(622) and await jump_mark(426,1092),"jump from the firing pocket over the flush bed of thorns"):return
			if not verify(await walk(210,"P20") and await cross("P20","d331"),"continue under the crown to the actual P20 outlet"):return
	set_recording(false)
func run() -> void:
	var args := OS.get_cmdline_user_args()
	mode = args[0] if not args.is_empty() else "dry"
	if not frame_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(frame_dir)
		RenderingServer.frame_post_draw.connect(record_frame)
		RenderingServer.render_loop_enabled=false
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)
	if verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"take actual field gun"):
		await exercise()
	if is_instance_valid(trace): verify(trace.status=="complete","paired door trace finished: "+trace.status)
	if is_instance_valid(host.active): await host.active.audio_service.shutdown()
	if is_instance_valid(trace): trace.free()
	host.free()
	await ticks(3)
	print("CHECKS ",checks," failures=",failures)
	quit(1 if failures else 0)

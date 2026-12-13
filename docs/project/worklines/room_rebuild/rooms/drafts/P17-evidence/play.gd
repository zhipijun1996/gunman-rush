extends SceneTree
const Touch := preload("res://tests/plains_touch_driver.gd")
const ROOM := "P17"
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

func use() -> void:
	touch.tap(touch.controls.interact_center)
	await ticks(9)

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

func collect_corner(id: String, at: Vector2, amount: int) -> bool:
	var before: int = host.active.services.ledger().gold
	if not verify(await walk(at.x) and await stand(at.y), "reach " + id):
		return false
	await snap(id)
	await use()
	if not verify(host.active.room.physical_action(id).opened(), "open " + id):
		return false
	await ticks(70)
	if not await walk(at.x + 42) or not await walk(at.x - 42) or not await walk(at.x):
		return verify(false, "reach the dropped coins at " + id)
	return verify(host.active.services.ledger().gold == before + amount,
		"%s paid %d coins on pickup" % [id, amount])

func exercise() -> void:
	host.enter_room("P04", "d004")
	await ticks(10)
	var before := await walk(480) and await walk(1140) and await stand(774)
	var founded := before and await walk(1070) and await stand(858) and await walk(990) and await stand(940)
	var revealed := founded and await walk(907) and await stand(1030) and await walk(920)
	if not verify(revealed and host.active.state.has("discover_p04_old_road_niche"), "find the quiet door through P04 observation detector"): return
	if not verify(await walk(980) and await stand(1124) and await walk(898) and await stand(1176) and await walk(928) and await stand(1247), "walk original d010 receiving banks"): return
	if not verify(arm_trace("d010","d010"),"arm P04 entry trace"):return
	if not verify(await walk(1002,"P17") and await cross("P17","d010") and await stand(60), "P04 to P17 through physical d010"): return

	set_recording(true)
	await ticks(15)
	await snap("arrival")
	var cash: int=host.active.services.ledger().gold
	if mode != "low":
		if not verify(await walk(590) and await stand(200),"drop to the upper sorting gallery from above"): return
		if not verify(await walk(730) and await jump_mark(842,200),"land on the central cracking parcel bridge"):return
		if not verify(await jump_mark(1001,215),"jump off before the bridge gives way"):return
		if not verify(await walk(1275) and await jump_mark(1458,276),"cross the open freight yard into the eastern meeting loft"):return
		if not verify(await walk(1577),"reach the travellers' seat"):return
		await use()
		if not verify(host.active.state.value.receipts.has("wr_P17_primary"),"receive the traveller echo before opening the chest"):return
		if host.active.acquisition.active:await host.active.acquisition.finished
		await snap("seat")
		if not verify(await walk(1392) and await stand(440),"drop from the meeting loft to the east handcart"):return
		if mode == "sweep":
			if not verify(await jump_mark(1565, 452), "jump from handcart to the east locker ledge"):
				return
			if not await collect_corner("east_locker_cache", Vector2(1768, 452), 2):
				return
		if not verify(await walk(1441) and await stand(630),"drop into the luggage yard alongside the lower box"):return
	else:
		if not verify(await walk(590) and await stand(200) and await walk(727) and await jump_mark(841,200),"set foot on the packing slats overlooking the suspended sling"):return
		await ticks(85)
		if not verify(await stand(440),"a late jump turns into a safe catch on the lower parcel sling"):return
		await snap("catch")
		if not verify(await walk(1001) and await stand(630),"step off the sling into the lower yard"):return
		if not verify(await walk(1031) and await jump_mark(1247,630),"clear the eastern burr bed in the freight yard"):return
	var before_luggage: int = host.active.services.ledger().gold
	if not verify(await walk(1692) and await stand(630),"reach the original luggage chest below the upper seats"):return
	await use()
	await ticks(70)
	if not verify(await walk(1735) and await walk(1635) and await walk(1692),"sweep up the released coins"):return
	if not verify(host.active.services.ledger().gold == before_luggage + 7,"all seven coins reached the wallet"):return
	if mode == "low":
		if not verify(await walk(1554) and await recoil(1569,452),"use the hollow eastern abutment to recoil onto its lower shoulder"):return
		if not await collect_corner("east_locker_cache", Vector2(1768, 452), 2):
			return
		if not verify(await walk(1569) and await recoil(1576,276),"recoil back onto the upper loft from below"):return
		await use()
		if not verify(host.active.state.value.receipts.has("wr_P17_primary"),"receive the equipment after collecting the lower box"):return
		if host.active.acquisition.active:await host.active.acquisition.finished
		await snap("seat")
		if not verify(await walk(1448) and await jump_mark(1270,215),"cut left from the loft onto the upper sorting bridge"):return
		if not verify(await walk(997) and await jump_mark(850,200) and await jump_mark(720,200),"return across the slats without waiting for collapse"):return
	else:
		if not verify(await walk(1230) and await jump_mark(1027,630),"return below the upper bridge and jump the eastern burr bed"):return
		if not verify(await walk(622) and await jump_mark(420,630),"clear the western burr bed on the way home"):return
		if not await collect_corner("west_barrel_cache", Vector2(144, 630), 3):
			return
		if not verify(await walk(261) and await recoil(179,438),"recoil onto the broad western retaining shelf"):return
		if not verify(await jump_mark(310,337) and await jump_mark(422,200),"use the rack above the western receiving bay to return to the gallery"):return
	if not verify(await walk(528) and await jump_mark(475,60),"return through the opening in the old hatch deck"):return
	await snap("return")
	touch.jump(true)
	if not verify(await cross("P04","d010"),"leave through the same physical d010 into P04"):return
	set_recording(false)
	if not verify(await walk(1002,"P17") and await cross("P17","d010") and await stand(60),"revisit by the physical entrance"):return
	verify(host.active.room.physical_action("scatter22_P17").opened() and not host.active.content_sites.markers["wr_P17_primary"].visible,"both independent rewards persist")
	verify(host.active.room.physical_action("west_barrel_cache").opened() == (mode != "low"),
		"west barrel chest remembers its own opening")
	verify(host.active.room.physical_action("east_locker_cache").opened() == (mode != "high"),
		"east locker chest remembers its own opening")
	var earned := {"high": 10, "low": 9, "sweep": 12}
	verify(host.active.services.ledger().gold == cash + earned[mode],
		"original chest plus detour kept on return")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	mode = args[0] if not args.is_empty() else "high"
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

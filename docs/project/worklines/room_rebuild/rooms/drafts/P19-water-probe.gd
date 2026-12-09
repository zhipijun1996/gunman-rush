extends SceneTree

const Touch := preload("res://tests/plains_touch_driver.gd")
class Candidate extends FieldTerracePilot:
	func read_destination(id: String) -> Dictionary:
		if id == "P19":
			var candidates := ProjectSettings.globalize_path("res://../docs/project/worklines/room_rebuild/rooms/drafts")
			return WorldRoomDocument.read(candidates.path_join("P19-candidate.json").simplify_path())
		return super(id)

var host := Candidate.new()
var touch := Touch.new()
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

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

func jump_mark(x: float, y: float, shot := Vector2.ZERO, frame := 24) -> bool:
	var side := signf(x-host.active.player.position.x)
	touch.move(side)
	touch.jump(true)
	if not shot.is_zero_approx():
		await ticks(frame)
		touch.fire(shot)
	var moved := await walk(x)
	var landed := await stand(y)
	touch.jump(false)
	await ticks(5)
	return moved and landed

func clear_enemy(id: String) -> bool:
	var enemy: EnemyActor = host.active.room.enemies[id]
	for i in 9:
		if enemy.health.terminal: return true
		print("SHOT ",id," shooter=",host.active.player.position," target=",enemy.motor.position," hp=",enemy.health.current)
		touch.fire(host.active.player.position.direction_to(enemy.motor.position))
		await ticks(32)
	return enemy.health.terminal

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

func p19() -> void:
	host.enter_room("P02","d330")
	await ticks(15)
	if not verify(await walk(1600,"P19") and await cross("P19","d330") and await stand(60),"P02 upper drain receives on real P19 bank"): return
	if not verify(await walk(679) and await stand(246),"drop onto the quarry shoulder beneath the source"): return
	if not verify(await jump_mark(839,476),"leap across the intake to the braced bell walkway"): return
	var branch_high := "high" in OS.get_cmdline_user_args()
	if branch_high:
		if not verify(await walk(681) and await stand(682),"steer off the inspection walk and land directly on the high pontoon"): return
		if not verify(await walk(595) and await jump_mark(405,631),"leave raised pontoon and jump onto western crown without shooting"): return
		if not verify(not host.active.room.enemies.silt_channel_scout.health.terminal,"high crossing leaves the dry-shore runner and its reward behind"): return
		var lives_before: float = host.active.controller.actor_resources.health.current
		await walk(511)
		await ticks(102)
		if not verify(await stand(631) and absf(host.active.player.position.x-360)<3 and host.active.controller.actor_resources.health.current==lives_before-1,"miss raised float, take actual water damage and regain the west lip"): return
	else:
		if not verify(await walk(939) and await clear_enemy("dry_bank_grub"),"clear the inspection walk patrol"): return
		if not verify(await stand(696),"drop onto the broad eastern sluice shore"): return
		if not verify(await clear_enemy("silt_channel_scout"),"deal with the five-coin runner on the dry bank above flood height"): return
		if not verify(await walk(997) and await stand(696),"reach the bell sill above the full basin"): return
		if not verify(await bell_at(Vector2(1001,558),false),"shoot the bank bell to drain the full basin and expose the dry bed"): return
		if not verify(await walk(829) and await stand(839),"walk into the drained basin at full depth"): return
		if not verify(await jump_mark(641,818),"clear the grounded pontoon while the bed is drained"): return
		if not verify(await walk(450) and await stand(839),"drained channel leads to the weir base"): return
		touch.move(-1)
		touch.jump(true)
		await ticks(69)
		touch.jump(false)
		touch.move(0)
		if not verify(await stand(839),"ordinary low-bed jump fails at the headwall"): return
		if not verify(await jump_mark(380,631,Vector2(.28,1),22),"recoil from the dry bed onto the crown"): return
	if not verify(await walk(63) and await stand(837) and await walk(170) and await stand(968),"west cut descends to service hatch"): return
	if not verify(await walk(212,"P20") and await cross("P20","d331") and await stand(60),"enter P20 through the paired door"): return
	touch.jump(true)
	if not verify(await cross("P19","d331") and await stand(1092),"return from P20 into lower east jamb"): return
	if not verify(await walk(254) and await jump_mark(168,968),"jump onto west jamb"): return
	touch.move(0)
	touch.jump(true)
	await ticks(19)
	var left_shelf := await walk(102) and await stand(837)
	touch.jump(false)
	await ticks(4)
	if not verify(left_shelf and await walk(131),"reach the western firing shelf"): return
	touch.move(0)
	touch.jump(true)
	await ticks(22)
	touch.fire(Vector2.DOWN)
	await ticks(12)
	var western := await walk(226) and await stand(631)
	touch.jump(false)
	await ticks(4)
	if not verify(western and await walk(397),"return recoil reaches the high west berm"): return
	var water: WorldWaterLevel = host.active.room.element_runtime.nodes.spillway_basin
	if water.high:
		if not verify(await bell_at(Vector2(419,611),false),"west access bell opens the same drain"): return
	if not verify(await bell_at(Vector2(419,611),true),"close drain from west berth to raise the pontoon"): return
	if not verify(await walk(412) and await jump_mark(604,682),"west departure crosses onto raised pontoon"): return
	if branch_high:
		if not verify(await walk(718) and await clear_enemy("silt_channel_scout"),"on the reverse crossing use the raised berth to cover the defended landing"): return
	if not verify(await walk(718) and await jump_mark(943,696),"cross from pontoon to east rim before heading upstream"): return
	if not verify(await walk(1100) and await stand(696),"climb from low sill to side bank"): return
	touch.move(0)
	touch.jump(true)
	await ticks(20)
	touch.fire(Vector2(.38,1.0))
	var dock := await walk(979) and await stand(476)
	touch.jump(false)
	await ticks(5)
	if not verify(dock and await walk(782),"return by recoil to high inspection walk"): return
	touch.move(0)
	touch.jump(true)
	await ticks(22)
	touch.fire(Vector2(.28,1))
	var notch := await walk(686) and await stand(246)
	touch.jump(false)
	await ticks(4)
	if not verify(notch,"rise outside rim then cut left onto upper intake lip"): return
	touch.move(0)
	touch.jump(true)
	await ticks(22)
	touch.fire(Vector2(.85,.60))
	var upper := await walk(599) and await stand(60)
	touch.jump(false)
	await ticks(5)
	if not verify(upper,"recoil from quarry lip onto original well center"): return
	touch.jump(true)
	verify(await cross("P02","d330"),"exit back to P02 at the real top door")

func run() -> void:
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)
	if verify(await preload("res://tests/plains_start_input.gd").take_ground_gun(host), "collect the initial sidearm with input"):
		await p19()
	if is_instance_valid(host.active): await host.active.audio_service.shutdown()
	host.free()
	await ticks(3)
	print("FRESH BRANCH CHECKS ",checks," failures=",failures)
	quit(1 if failures else 0)

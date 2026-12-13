extends "res://tests/plains_p08.gd"
## A fresh isolated profile uses real movement, world gates and touch controls.
const DOC := "res://../docs/project/worklines/room_rebuild/rooms/drafts/P08-candidate.json"
var trace: Node
var clips := ""

class Village extends WorldGameHost:
	func read_destination(id: String) -> Dictionary:
		if id=="P08": return WorldRoomDocument.read(DOC)
		return super(id)
func start_host() -> void:
	var store := PlayableWorldSave.new()
	store.configure_world(slot,false)
	host=Village.new()
	host.storage=store
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)
func run() -> void:
	print("P08 candidate ", FileAccess.get_sha256(DOC))
	await start_host()
	if host.active:
		await market()
	else:
		failures+=1
	await stop_host()
	for suffix in ["", ".backup", ".tmp"]:
		if FileAccess.file_exists(slot + suffix): DirAccess.remove_absolute(slot + suffix)
	print("P08 MILL checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func record(segment: String) -> void:
	if clips.is_empty(): return
	capturing = not segment.is_empty()
	RenderingServer.render_loop_enabled = capturing
	if capturing:
		capture_dir = clips.path_join(segment)
		DirAccess.make_dir_recursive_absolute(capture_dir)
		saved_frames = 0

func use_vertical_door(destination: String, edge: String) -> bool:
	if destination=="P12" and edge=="d016":record("")
	if destination=="P08" and edge=="d016":
		var path:=OS.get_environment("TRACE_FILE")
		if not path.is_empty():
			trace=load(ProjectSettings.globalize_path("res://../tools/room_review/candidate_route_trace.gd").simplify_path()).new()
			root.add_child(trace)
			if not proof(trace.arm(host,"P08","d016",ProjectSettings.globalize_path(DOC).simplify_path(),path,"d400")==OK,"start continuous return trace"):return false
		record("yard")
	return await super(destination,edge)

func note(msg: String) -> void:
	print(msg," ",host.active.room.room_id," ",host.active.player.position," floor=",host.active.player.is_on_floor()," ",host.last_error," frame=",Engine.get_physics_frames())
func drop_well() -> bool:
	if not proof(await walk(1230) and await stand(1042), "near the wheel gallery"):return false
	if not await walk(1000):return false
	for i in 240:
		if host.crossing or host.active.room.room_id!="P08" or host.last_error=="passage_requirements_unmet":break
		if host.active.player.is_on_floor():
			note("foot")
			await descend()
		else:await physics_frame
		if not host.crossing and host.active.room.room_id=="P08":
			var dx:=1000.0-host.active.player.position.x
			touch.move(0 if absf(dx)<3 else signf(dx))
	touch.move(0)
	await ticks(45)
	note("well")
	return true
func return_home() -> bool:
	if not proof(await walk(1118) and await stand(1659),"leave the hatch for the axle"):return false
	var member:WorldMovingPlatform
	for i in 600:
		for j in 4:
			var car:=host.active.room.element_runtime.nodes.get("wheel/carrier_"+str(j)) as WorldMovingPlatform
			if car and car.position.y>1570 and car.position.x>1167 and car.position.x<1180:member=car
		if member:break
		await physics_frame
	if not proof(member!=null,"carrier approaches"):return false
	note("launch")
	touch.jump(true)
	await ticks(20)
	touch.jump(false)
	for i in 70:
		if member.carries_player():break
		await physics_frame
	note("carrier")
	if not proof(member.carries_player(),"catch rising carrier at the bottom"):return false
	for i in 350:
		if member.position.y<1185:break
		if not member.carries_player():note("lost");return false
		await physics_frame
	note("up")
	for i in 90:
		if member.position.x >= 1102:break
		await physics_frame
	note("transfer")
	if not proof(await jump(1230,1042),"step off the turn onto the open end of the table gallery"):return false
	note("dock")
	if not proof(await jump(1260,850,Vector2.DOWN,18),"use downward recoil to regain the street through the west boards"):return false
	note("street")
	return true
func market() -> void:
	working_room="P08"
	configure_capture()
	clips=capture_dir
	if not proof(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"pick up the service gun"):return
	host.enter_room("P08","d007")
	if not proof(host.active.room.room_id=="P08" and await stand(850),"start at west door"):return
	record("street")
	if not proof(await walk(300) and await use_site("tp_P08"),"ring at the station"):return
	if not proof(await walk(570) and await stand(850),"west station doorstep"):return
	await ticks(22)
	if not proof(await walk(1480) and await stand(850) and await use_site("town_arrival"),"speak to Mira at the counter"):return
	if not proof(await walk(1830) and await stand(850) and host.active.state.has("town_arrival"),"reach the shop entrance"):return
	await ticks(18)
	if not proof(await walk(2480) and await stand(850),"visit workshop"):return
	if not proof(await walk(1725) and await stand(850),"stop at the eastern pennant"):return
	record("well")
	await descend()
	if not proof(await stand(1042) and await walk(1610),"visit the downstairs table"):return
	if not await drop_well():failures+=1;return
	if not proof(host.active.room.room_id=="P08" and host.last_error=="passage_requirements_unmet" and await stand(1659),"stay on the well lip"):return
	record("wheel")
	if not proof(await walk(1322) and await stand(1659),"step out to see the bronze brake bell"):return
	var drive := host.active.room.element_runtime.nodes.get("wheel/drive") as WorldOrbitDrive
	var bell := host.active.room.element_runtime.nodes.get("wheel/bell") as Node2D
	for expected:bool in [false,true]:
		touch.fire(bell.position-host.active.player.position)
		await ticks(49)
		if not proof(drive.motion_running==expected,"ring the brake running="+str(expected)):return
		var mark := drive.motion_clock
		await ticks(20)
		if not proof((drive.motion_clock>mark)==expected,"all carriers obey the brake"):return
	if not await return_home():failures+=1;return
	record("lift")
	if not await inspect_clock_from_town():failures+=1;return
	if not proof(await leave_north_apron(),"step from the upper dock to the market"):return
	if not proof(await walk(1240),"walk to the short hatch"):return
	await descend()
	if not await drop_well():failures+=1;return
	if not proof(host.active.room.room_id=="P21","drop through the same well after inspection"):return
	if not proof(await use_vertical_door("P08","d400") and await stand(1659),"from the yard back onto the well lip"):return
	record("")
	if not await return_home():failures+=1;return
	if trace!=null: proof(trace.status=="complete","trace reaches the P21 receiver")
	proof(host.active.state.has("heart_inspected"),"retain the inspection record after the round trip")

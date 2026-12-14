extends "res://tests/plains_p07.gd"
## Exercise both original neighbors. Use the P07 test up to its disk reload.
const DOC := "res://../docs/project/worklines/room_rebuild/rooms/drafts/P08-candidate.json"
class Village extends WorldGameHost:
	func read_destination(id: String) -> Dictionary:
		if id=="P08": return WorldRoomDocument.read(DOC)
		return super(id)

func mark(_key: String) -> void:
	pass

func run() -> void:
	var slot := "user://p08_borders_%s.json" % Time.get_ticks_usec()
	host=Village.new()
	host.storage=PlayableWorldSave.new()
	host.storage.configure_world(slot,false)
	root.add_child(host)
	await ticks(8)
	print("P08 candidate ",FileAccess.get_sha256(DOC))
	if check(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"take initial gun"):
		await west_gate()
		if physics_frame.is_connected(clock_arena):physics_frame.disconnect(clock_arena)
		if not failures:await east_gate()
	host.queue_free()
	await ticks(4)
	for suffix in ["", ".backup", ".tmp"]:
		if FileAccess.file_exists(slot + suffix): DirAccess.remove_absolute(slot + suffix)
	print("P08 BORDERS failures=",failures)
	quit(int(failures>0))

func east_gate() -> void:
	host.enter_room("P09","d008")
	await ticks(12)
	t.attach(host.active)
	if not check(host.active.room.room_id=="P09" and await walk(94) and await land(368),"reach town latch from P09"):return
	if not check(not host.active.state.has("town_east_wicket_open"),"east wicket starts closed"):return
	t.tap(t.controls.interact_center)
	await ticks(12)
	if not check(host.active.state.has("town_east_wicket_open") and await cross("P08",-1,"d008") and await land(868) and await walk(2470),"open east wicket and approach the smithy"):return
	check(await walk(2740) and await cross("P09",1,"d008") and await land(368),"return to P09 through the same wicket")

func west_gate() -> void:
	if not await start_at_p06():return
	physics_frame.connect(clock_arena)
	host.active.policy.batch_resolved.connect(record_damage)
	if not await begin_fight():return
	await mark("lock")
	if not check(await press_gate(west,-1),"actually push west against the entry gate while both exits remain sealed"):return
	await mark("west_blocked")
	if not check(await wait_wave(1),"bell warning followed by the first live group"):return
	await mark("first_wave")
	if not await take_wave_one():return
	if not check(await wait_wave(2) and wave_gap>0 and gap_leaks==0,"both gates stay closed throughout the between-wave interval"):return
	await mark("second_wave")
	if not await take_wave_two():return
	await ticks(12)
	var s:=host.active
	if not check(raised() and not s.state.has("encounter_P07_clear") and s.services.ledger().gold==0,"arena opens before the separate victory confirmation and payment"):return
	await mark("arena_open")
	if not check(await walk(1864) and await land(578),"walk through the raised east shutter toward the signal bell"):return
	await mark("confirm");await ticks(18)
	t.tap(t.controls.interact_center);await ticks(18)
	if not check(s.state.has("encounter_P07_clear") and s.services.ledger().gold==35,"confirm the fixed 35-coin encounter purse"):return
	t.tap(t.controls.interact_center);await ticks(10)
	if not check(s.services.ledger().gold==35,"repeated interaction issues no second purse"):return
	await mark("cleared")
	if not check(await walk(1930) and await vault(2017,550) and await vault(2124,518),"climb the two short station benches toward P08"):return
	if not check(await cross("P08",1,"d007") and await land(868) and await walk(135),"enter the quiet P08 station"):return
	await mark("station");await ticks(16)
	if not check(await cross("P07",-1,"d007") and await land(518),"return over the town seam"):return
	fight=host.active.encounters.front() if not host.active.encounters.is_empty() else null
	west=host.active.room.element_runtime.nodes[host.active_doc.sites.enc_P07.arena.entry_gate]
	east=host.active.room.element_runtime.nodes[host.active_doc.sites.enc_P07.arena.exit_gate]
	if not check(raised() and host.active.room.enemies.is_empty() and host.active.services.ledger().gold==35,"returning to the cleared yard preserves both open gates, empty formation and purse"):return

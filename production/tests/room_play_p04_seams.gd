extends "res://tests/room_play_world_seams.gd"
## Godot --headless --fixed-fps 60. Fixtures set only the approach.
## The motor must cross, the ordinary host must validate and land, and
## fresh input must move the player again without a second transition.
# Plane, outward sign, locked span, physical sill, upper jamb depth.
const SIDE := {
	"P03:d003":[0, -1, 50, 450, 268, 24],
	"P04:d003":[3450, 1, 725, 1125, 943, 24],
	"P04:d004":[0, -1, 225, 625, 625, 24],
	"P05:d004":[1900, 1, 500, 900, 900, 120],
}

func control(axis: float) -> void:
	var s := host.active
	var at := s.player.position
	var before := host.passage_attempts
	s.controller.router.set_move_axis(axis)
	await ticks(6)
	s.controller.router.set_move_axis(0)
	var delta := s.player.position.x-at.x
	print("  control ",axis," ",at," -> ",s.player.position)
	check(delta*axis>16 and host.passage_attempts==before and not host.crossing
		and s.controller.active and s.camera.is_current() and not host.curtain.visible,"control restored")

func cross_plane(edge: String, target: String, motion: String, reason := "") -> bool:
	var s := host.active
	var before := host.passage_attempts
	var gate: Dictionary = host.active_doc.exits[edge]
	var src := s.room.room_id
	var hp := s.controller.actor_resources.health.current
	var rev := s.state.revision
	var step := Vector2.INF
	var sample := Vector2.INF
	print(src," ",edge," ",motion," from ",s.player.position)
	for frame in 135:
		await physics_frame
		if host.passage_attempts==before:
			step = host.previous_center
			continue
		if not sample.is_finite(): sample = s.player.position
		if not host.crossing: break
	var next := host.active
	var landed := next.player.position
	print("  plane ",step," -> ",sample," -> ",next.room.room_id," landed ",landed," ",host.last_error)
	if not check(host.passage_attempts==before+1 and not host.crossing and next.player.is_on_floor()
		and WorldPassage.crossed(gate,step,sample)
		and next.controller.actor_resources.health.current==hp and host.last_error==reason,"crossing "+motion): return false
	if not reason.is_empty():
		check(next==s and next.state.revision==rev and next.lifetime.active and
			landed.distance_to(FixedWorldProvider.point(gate.spawn))<1,"refused on safe apron")
		await control(-float(gate.direction[0]))
		return true
	if not check(next!=s and next.room.room_id==target and next.state.value.entry==edge
		and host.entry_trace.size()>1 and not next.state.has("W"),"ordinary visit "+target): return false
	var receiving: Dictionary = host.active_doc.exits[edge]
	var mapped := FixedWorldProvider.point(receiving.point)+sample-FixedWorldProvider.point(gate.point)
	var trace := host.entry_trace
	print("  received ",trace[0]," steps=",trace.size()-1," hp=",hp)
	if edge=="d010":
		check(trace[0].distance_to(mapped)<.1 and landed.distance_to(trace.back())<1
			and landed.distance_to(Vector2(mapped.x,150))<1,"vertical offset and grass bank landing")
		await control(1.0)
		return true
	var low := float(SIDE[target+":"+edge][4])-18
	if motion=="jump": check(sample.y<gate.point[1]-20,"jump above landing line")
	check(trace[0].distance_to(mapped)<.1 and landed.distance_to(trace.back())<1
		and (absf(landed.y-low)<1 or (edge=="d004" and absf(landed.y-low+120)<1)),"mapped offset and landing")
	await control(float(gate.direction[0]))
	return true

func blocked(edge: String) -> void:
	var s := host.active
	var p := s.player
	var spec: Array = SIDE[s.room.room_id+":"+edge]
	var x: float = spec[0]
	var sign_x: float = spec[1]
	var gate: Dictionary = host.active_doc.exits[edge]
	check(FixedWorldProvider.point(gate.span)==Vector2(spec[2],spec[3]) and gate.point[0]==x and gate.direction[0]==sign_x,"registered side")
	var tries := host.passage_attempts
	# Jamb has an exposed vertical face. The sill is solid throughout
	# the approach, so press down into it rather than start in solid rock.
	p.reset_at(Vector2(x-sign_x*(spec[5]+46),spec[2]-5))
	p.start_shot_burst(Vector2(sign_x,0))
	await ticks(6)
	print(s.room.room_id," ",edge," upper outside ",p.position)
	check(absf(x-p.position.x-sign_x*(spec[5]+12))<1 and host.passage_attempts==tries,"upper jamb")
	p.reset_at(Vector2(x-sign_x*17,spec[4]-54))
	p.start_shot_burst(Vector2.DOWN)
	await ticks(10)
	print("  lower blocked ",p.position)
	check(absf(p.position.y-spec[4]+18)<1 and host.passage_attempts==tries and not host.crossing,"lower sill")
	await control(-sign_x)

func sides(edge: String, neighbor: String) -> void:
	await boot("P04",edge)
	if not host.active: return
	for motion: String in ["save blocked","jump","center","high","low" if edge=="d004" else "mid"]:
		for target: String in [neighbor,"P04"]:
			var s := host.active
			var spec: Array = SIDE[s.room.room_id+":"+edge]
			var gate: Dictionary = host.active_doc.exits[edge]
			var sign_x: float = spec[1]
			if motion=="save blocked":
				await blocked(edge)
				# The ordinary 0.1 px clearance check refuses a scrape
				# against the ceiling. Contrast the clear horizontal shot.
				s.player.reset_at(Vector2(spec[0]-sign_x*19,spec[2]+19))
				s.player.start_shot_burst(Vector2(sign_x,-.2))
				if not await cross_plane(edge,target,"ceiling","arrival_body_obstructed"): return
				var file := Stage.Profile.new()
				file.configure_plains("blocked_%d"%OS.get_process_id())
				file.blocked = true
				s.state.storage = file
				s.player.reset_at(FixedWorldProvider.point(gate.spawn))
				s.controller.router.set_move_axis(sign_x)
				if not await cross_plane(edge,target,motion,"room_transition_save_failed"): return
				s.state.storage = OrdinaryRoomSession.RoomMemory.new()
				s.controller.router.set_move_axis(sign_x)
				if not await cross_plane(edge,target,"retry"): return
				continue
			if motion=="jump":
				s.player.reset_at(FixedWorldProvider.point(gate.spawn))
				s.controller.router.set_move_axis(sign_x)
				await ticks(3)
				s.controller.router.request_action(&"jump")
			else:
				var y := float(spec[2])+200
				if motion=="high": y = spec[2]+19
				# d003's center is exactly the grounded center. The
				# lower half is rock. Also exercise a second airborne line.
				if motion=="low": y = spec[4]-18
				if motion=="mid": y = spec[2]+109
				s.player.reset_at(Vector2(spec[0]-sign_x*19,y))
				s.player.start_shot_burst(Vector2(sign_x,0))
			if not await cross_plane(edge,target,motion): return

func well() -> void:
	await boot("P04","d010")
	if not host.active: return
	var gate: Dictionary = host.active_doc.exits.d010
	check(host.has_room("P17") and FixedWorldProvider.point(gate.point)==Vector2(1000,1325)
		and FixedWorldProvider.point(gate.span)==Vector2(800,1200),"registered d010")
	for x: float in [941,1059]:
		host.active.player.reset_at(Vector2(x,1210))
		host.active.player.normal_velocity = Vector2.DOWN*650
		await ticks(10)
		print("d010 shoulder ",x," blocked ",host.active.player.position)
		check(host.active.player.is_on_floor() and absf(host.active.player.position.y-1247)<1 and
			host.passage_attempts==0,"narrow throat")
	for x: float in [952.5,1000,1047.5]:
		if host.active.room.room_id!="P04":
			await close()
			await boot("P04","d010")
			if not host.active: return
		host.active.player.reset_at(Vector2(x,1210))
		host.active.player.normal_velocity = Vector2.DOWN*650
		if not await cross_plane("d010","P17","fall"): return

func run() -> void:
	await well()
	await close()
	for edge in ["d003","d004"]:
		await sides(edge,"P03" if edge=="d003" else "P05")
		await close()
	print("P04 SEAMS checks=",checks," failures=",failures)
	quit(int(failures>0))

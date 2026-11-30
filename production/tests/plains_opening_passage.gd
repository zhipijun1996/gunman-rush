extends SceneTree
## An external Android-pack probe. One fresh save first takes the ditch without
## a gun, returns through d001 for the weapon, and clears the same ditch above it.
const Fingers := preload("plains_touch_driver.gd")
var fingers := Fingers.new()
var host := WorldGameHost.new()
var slot := PlayableWorldSave.new()
var outgoing: Array[WeakRef] = []
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(result: bool, message: String) -> bool:
	if not result:
		failures += 1
		printerr("FAIL opening passage ",message)
	return result

func ticks(count: int) -> void:
	for frame in count: await physics_frame

func walk_to(x: float) -> bool:
	var room := host.active
	var side := signf(x-room.player.position.x)
	fingers.move(side)
	for frame in 400:
		await physics_frame
		if host.active != room: break
		if (x-room.player.position.x)*side<=1:
			fingers.move(0)
			return true
	fingers.move(0)
	return false

func ground_at(x: float) -> Vector2:
	if not await walk_to(x): return Vector2.INF
	for frame in 45:
		await physics_frame
		var body := host.active.player
		if not body.is_on_floor(): continue
		var ray := PhysicsRayQueryParameters2D.create(body.position,body.position+Vector2.DOWN*32,1,[body.get_rid()])
		var hit := body.get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty(): return hit.position
	return Vector2.INF

func walk_through(side: float, destination: String) -> bool:
	fingers.move(side)
	for frame in 400:
		await physics_frame
		if not host.crossing and host.active.room.room_id==destination:
			fingers.move(0)
			return host.active.player.is_on_floor() and host.active.state.value.entry=="d001"
	fingers.move(0)
	return false

func try_paths() -> void:
	for frame in 180:
		await physics_frame
		if host.active.controller.active and host.active.player.is_on_floor(): break
	if not check(host.active.room.room_id=="P01" and host.active.controller.active and host.active.player.is_on_floor() and not host.active.state.has("gun"),"a newly awakened player is unarmed"): return
	var props: Dictionary = host.active_doc.entities
	if not check(props.has("dry_furrow") and props.has("east_crest") and props.has("practice_loft"),"the real opening has a training deck, dry channel and far bank"): return
	var deck := FixedWorldProvider.rect(props.practice_loft.properties.rect)
	var crown := FixedWorldProvider.rect(props.east_crest.properties.rect)
	var channel: Array = props.dry_furrow.properties.points
	# The deepest walkable tread is the lowest surface between the two banks.
	var deepest: float = -INF
	var bottom_x := 0.0
	for index in channel.size():
		var a := FixedWorldProvider.point(channel[index])
		var b := FixedWorldProvider.point(channel[(index+1)%channel.size()])
		if a.y == b.y and b.x>a.x and a.y>deepest:
			deepest = a.y
			bottom_x = (a.x+b.x)*.5
	var low := await ground_at(bottom_x)
	if not check(low.is_finite() and absf(low.y-deepest)<1 and low.y>crown.position.y,"unarmed walking reaches the real bottom below the eastern bank"): return
	fingers.move(1)
	for frame in 150:
		await physics_frame
		if host.active.player.is_on_wall(): break
	fingers.move(0)
	if not check(host.active.player.is_on_wall() and host.active.player.position.x<crown.position.x,"holding right cannot walk straight up the east lip"): return
	if not check(await walk_to(crown.position.x-70),"back up on the dry bed for the ordinary jump"): return
	fingers.move(1)
	fingers.jump(true)
	for frame in 80:
		await physics_frame
		if host.active.player.position.x>crown.position.x+14 and host.active.player.is_on_floor(): break
	fingers.jump(false)
	var east := await ground_at(crown.get_center().x)
	if not check(east.is_finite() and absf(east.y-crown.position.y)<1,"the low road climbs onto the east bank"): return
	if not check(await walk_through(1,"P02") and not host.active.state.has("gun"),"the low road enters P02 without claiming the gun"): return
	if not check(await walk_through(-1,"P01"),"walking back through d001 restores a supported P01 entry"): return
	var returning := await ground_at(bottom_x)
	if not check(returning.is_finite() and absf(returning.y-low.y)<1,"the returning player can use the same ditch floor westward"): return
	if not check(await walk_to(host.active.opening.position.x),"reach the original sidearm on the return journey"): return
	fingers.tap(fingers.controls.interact_center)
	await ticks(8)
	if not check(host.active.state.has("gun") and host.active.controller.shoot_ability.enabled,"the original sidearm still unlocks on a return visit"): return
	if host.active.acquisition.active: await host.active.acquisition.finished
	if not check(await walk_to(deck.get_center().x),"reach the ground below the training deck"): return
	fingers.jump(true)
	await ticks(7)
	fingers.fire(Vector2.DOWN)
	await ticks(32)
	fingers.jump(false)
	var launch := await ground_at(deck.end.x-13)
	if not check(launch.is_finite() and absf(launch.y-deck.position.y)<1,"a downward shot reaches the training deck"): return
	fingers.move(1)
	fingers.jump(true)
	var airborne := false
	var landing := Vector2.INF
	for frame in 120:
		await physics_frame
		var body := host.active.player
		if not body.is_on_floor(): airborne = true
		elif airborne:
			landing = body.position
			break
	fingers.jump(false)
	fingers.move(0)
	if not check(landing.is_finite() and landing.x>=crown.position.x and landing.x<=crown.end.x,"the first landing from the deck is on the far bank, across the entire low route"): return
	var landed := await ground_at(landing.x)
	if not check(landed.is_finite() and absf(landed.y-east.y)<1,"both routes rejoin on the same physical crest"): return
	check(await walk_through(1,"P02") and host.active.state.has("gun"),"the upper route reaches P02 with the acquired weapon")

func run() -> void:
	node_removed.connect(func(node: Node):
		if node is GameAudio or node is GameAmbience: outgoing.append_array(node._playbacks))
	slot.configure_world("user://opening_paths_%d.json"%OS.get_process_id(),false,"opening_paths")
	host.storage = slot
	host.room_changed.connect(func(_id: String): fingers.attach(host.active))
	root.add_child(host)
	if check(host.active!=null,"open the registered world"): await try_paths()
	if host.active!=null: check(await host.active.audio_service.shutdown(),"active audio releases")
	host.free()
	var deadline := Time.get_ticks_msec()+2000
	while outgoing.any(func(voice: WeakRef) -> bool: return voice.get_ref()!=null) and Time.get_ticks_msec()<deadline:
		await process_frame
	check(not outgoing.any(func(voice: WeakRef) -> bool: return voice.get_ref()!=null),"previous room audio releases")
	for suffix: String in ["",".backup",".tmp",".corrupt"]: DirAccess.remove_absolute(slot.path+suffix)
	print("PLAINS OPENING PASSAGE failures=",failures)
	quit(1 if failures else 0)

extends SceneTree
## Shared real-input routes on the production world host. Heights are standing body centers.
const Touch := preload("res://tests/plains_touch_driver.gd")
var host: WorldGameHost
var slot := "user://plains_route_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var touch := Touch.new()
var checks := 0
var failures := 0

func ticks(n: int) -> void:
	for i in n: await physics_frame

func rebind(_id: String) -> void:
	touch.attach(host.active)

func walk(x: float) -> bool:
	var s:=host.active
	var side:=signf(x-s.player.position.x)
	touch.move(side)
	for frame in 330:
		if host.active!=s: return false
		if side*(x-s.player.position.x)<=1:
			touch.move(0)
			return true
		await physics_frame
	touch.move(0)
	return false

func stand(y: float) -> bool:
	for frame in 110:
		if host.active.player.is_on_floor() and absf(host.active.player.position.y-y)<2: return true
		await physics_frame
	return false

func cross(room_id: String, door: String) -> bool:
	for frame in 160:
		await physics_frame
		if host.active.room.room_id==room_id and not host.crossing:
			touch.move(0)
			touch.jump(false)
			return host.active.state.value.entry==door and host.last_error.is_empty()
	return false

func jump(x: float, y: float, shot:=Vector2.ZERO, delay:=11) -> bool:
	touch.move(signf(x-host.active.player.position.x))
	touch.jump(true)
	await ticks(delay)
	if not shot.is_zero_approx(): touch.fire(shot)
	var moved:=await walk(x)
	touch.jump(false)
	return moved and await stand(y)

func side(room_id: String, door: String, direction: int) -> bool:
	touch.move(direction)
	return await cross(room_id,door)

func use_chest() -> void:
	touch.interact()
	await ticks(12)

func start_host() -> void:
	var store:=PlayableWorldSave.new()
	store.configure_world(slot,false)
	host=WorldGameHost.new()
	host.storage=store
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)

func stop_host() -> void:
	if host.active!=null: await host.active.audio_service.shutdown()
	# The spatial room cues (including the reunion duet) live outside GameAudio.
	# Two simulated ticks may finish before the mixer releases their playbacks.
	var pending: Array[WeakRef] = []
	for voice: AudioStreamPlayer2D in host.find_children("*", "AudioStreamPlayer2D", true, false):
		if voice.has_stream_playback():
			pending.append(weakref(voice.get_stream_playback()))
		voice.stop()
		voice.stream = null
	host.free()
	await ticks(2)
	var deadline := Time.get_ticks_msec() + 1000
	while pending.any(func(ref: WeakRef) -> bool: return ref.get_ref() != null):
		if Time.get_ticks_msec() >= deadline:
			push_error("Spatial room audio still active after host shutdown")
			break
		await process_frame

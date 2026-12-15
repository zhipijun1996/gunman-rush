extends SceneTree
var body
var hand=preload("res://tests/plains_touch_driver.gd").new()
var faults=0
func _initialize():
	call_deferred("run")
func expect(ok,label):
	if not ok:
		faults+=1
		printerr("FAIL ",label," ",body.player.position," ",body.now)
	else:print("OK ",label)
func wait(n):
	for j in n:await physics_frame
func go(x):
	var side=signf(x-body.player.position.x)
	hand.move(side)
	for j in 340:
		if side*(x-body.player.position.x)<2:break
		await physics_frame
	hand.move(0)
func leap(x):
	hand.jump(true)
	await go(x)
	hand.jump(false)
	for j in 90:
		if body.player.is_on_floor():break
		await physics_frame
func run():
	body=load("res://bell/main.tscn").instantiate()
	root.add_child(body)
	await wait(8)
	hand.attach(body.session)
	await wait(4)
	var pad=body.input
	hand.tap(pad.map_button.get_center())
	await process_frame
	expect(paused and body.menu==2,"map")
	hand.tap(Vector2(620,250))
	await process_frame
	expect(not paused,"resume map")
	hand.tap(pad.pause_button.get_center())
	await process_frame
	expect(paused and body.menu==1,"pause")
	hand.tap(Vector2(620,250))
	hand.tap(pad.healing_button.get_center())
	await wait(6)
	expect(not paused and body.now=="wheat","resume")
	await go(665)
	await wait(24)
	expect(body.now=="sluice","drain")
	await go(841)
	await leap(1023)
	expect(body.now=="bed","spike timing")
	await go(1141)
	await leap(1300)
	await go(1510)
	await leap(1730)
	expect(body.now=="porch","outdoor approach")
	await go(2260)
	await wait(24)
	expect(body.now=="bins","fall to mill")
	await go(2396)
	await leap(2601)
	await go(2707)
	await leap(2890)
	await go(3132)
	await wait(24)
	expect(body.now=="drive" and not body.has(1),"passing by leaves clutch alone")
	hand.interact()
	await wait(141)
	expect(body.has(1) and body.lift>.99,"up gesture lowers hoist")
	await go(2820)
	await leap(2624)
	await wait(65)
	expect(body.now=="hoist" and body.lift<.96,"ride with actual touch")
	hand.move(1)
	await wait(41)
	hand.move(0)
	await wait(340)
	print("RECALL ",body.hold," ",body.lift)
	expect(body.lift>.99 and body.hold==0,"missed lift returns")
	body.recover()
	await wait(15)
	expect(body.now=="drive" and body.has(1),"checkpoint after mistake")
	var n=body.shots
	hand.fire(Vector2.LEFT)
	await wait(18)
	expect(body.shots==n+1,"right stick release")
	hand.move(0)
	await wait(100)
	await body.session.audio_service.shutdown()
	for channel in body.music.get_children():channel.stop()
	await wait(8)
	body.queue_free()
	# Allow the audio thread to drain even with a fixed, accelerated simulation.
	for j in 12:
		OS.delay_msec(12)
		await process_frame
	await wait(3)
	print("WIND TOUCH failures=",faults)
	quit(0 if faults==0 else 1)

extends "res://tests/plains_p08.gd"

## Establish the predecessor's encounter in a separate save, then use the
## registered destination and ordinary touch controls for the entire room.
class FieldArrival extends WorldGameHost:
	func startup_destination()->Dictionary:
		return {"ok":true,"room":"P18"}

func run()->void:
	var store:=PlayableWorldSave.new()
	store.configure_world(slot,false)
	host=FieldArrival.new()
	host.storage=store
	host.room_changed.connect(rebind)
	root.add_child(host)
	if not host.active:
		printerr("OPEN ",host.last_error)
		quit(1)
		return
	await ticks(10)
	var ok:=await tune_and_climb(not OS.get_cmdline_user_args().has("--clip"))
	print("P18 TUNING checks=",checks," failures=",failures)
	await stop_host()
	remove_route_save()
	quit(0 if ok and failures==0 else 1)

func check_position(ok:bool,label:String)->bool:
	print(label," ",ok," at ",host.active.player.position)
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL P18 ",label," ",host.active.player.position)
	return ok

func leap(x:float,y:float)->bool:
	touch.jump(true)
	var moved:=await walk(x)
	await ticks(22)
	touch.jump(false)
	return moved and await stand(y)

func tune_and_climb(check_courtyard_gate := false)->bool:
	var c:=host.active.state.candidate()
	c.flags.append("gun")
	c.flags.append("encounter_P21_clear")
	if not verify(host.active.state.commit(c,host.active.state.revision),"restore the cleared P21 predecessor"):return false
	if check_courtyard_gate:
		if not check_position(await side("P21","d401",-1),"return to the cleared elite courtyard through its physical gate"):return false
		if not check_position(await side("P18","d401",1),"walk back into the workshop from P21"):return false
	if not check_position(await walk(425) and await stand(544),"approach the bench on foot"):return false
	if not verify(not host.active.state.has("intro_active_skill"),"approach leaves the tuning pulse unclaimed"):return false
	if not check_position(await use_site("intro_active_skill") and host.active.state.has("intro_active_skill"),"take pulse by touching the workbench"):return false
	if host.active.acquisition.active:await host.active.acquisition.finished
	if not check_position(await walk(710) and await stand(647),"choose a firing position on the practice floor"):return false
	var bell:EnemyActor=host.active.room.enemies.test_bell
	var damage: Array=[]
	bell.health.changed.connect(func(res: ActorResourceResult):
		if res.operation==&"damage" and res.amount_applied<0:damage.append(res.amount_applied))
	var aim_point:Vector2=touch.controls.right_center
	touch.finger(touch.AIM,aim_point,true)
	touch.drag(touch.AIM,aim_point+(bell.motor.global_position-host.active.player.global_position).normalized()*touch.controls.radius)
	await ticks(2)
	touch.tap(touch.controls.skill_center)
	await ticks(4)
	if not verify(host.active.controller.shoot_ability.behavior().phase==&"intro_pulse","the touch skill charges the pulse"):return false
	await ticks(54)
	if not check_position(not damage.is_empty(),"pulse hits the target before the normal firing finger releases"):return false
	touch.drag(touch.AIM,aim_point)
	touch.lift(touch.AIM)
	await ticks(22)
	if not await walk(663) or not check_position(await leap(607,595),"ordinary jump out of the practice lane"):return false
	if not await walk(552) or not check_position(await leap(500,544),"return to the tuning bench"):return false
	for step:Vector2 in [Vector2(476,423),Vector2(484,309),Vector2(464,193),Vector2(451,62)]:
		if not check_position(await leap(step.x,step.y),"climb a supported workshop gallery"):return false
	return true

func remove_route_save() -> void:
	for suffix in ["", ".backup"]:
		if FileAccess.file_exists(slot + suffix):
			DirAccess.remove_absolute(slot + suffix)

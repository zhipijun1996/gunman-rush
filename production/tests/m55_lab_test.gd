extends SceneTree
## --fixed-fps 60 --script res://tests/m55_lab_test.gd [-- --capture]
const Scene := preload("res://tests/m55_lab.tscn")
const OUT := "res://../build/m55/lab/"
var lab
var p: PlayerMotor
var b
var touch := preload("res://tests/plains_touch_driver.gd").new()
var checks := 0
var failures := 0
var frame := 0
var capture := false
var phases := []
var trial := ""
var trace: FileAccess

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",trial," ",frame," ",label," ",status())
		failures += 1

func status() -> String:
	return str(p.position," ",p.grounded_contact()," ",b.state if b else "empty"," ",lab.beetle.motor.position if b else "-"," ",b.pinned if b else "-")

func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		frame += 1
		if b and (phases.is_empty() or phases.back() != b.state):
			phases.append(b.state)
			print(trial," ",frame," ",status())
		if trace: trace.store_line(str(trial," ",frame," ",status()," ",touch.contacts))

func photo(id: String) -> void:
	if not capture: return
	var img := root.get_texture().get_image()
	check(img.save_png(OUT + id + ".png") == OK,"save "+id)
	print("PHOTO ",id," ",trial," ",frame," ",status())

func start(label: String, basin := false, recalled := false) -> bool:
	if lab:
		await lab.audio_service.shutdown()
		lab.free()
	lab = Scene.instantiate()
	trial = label
	frame = 0
	phases.clear()
	lab.basin = basin
	lab.front = trial in ["front","hit"]
	lab.empty = trial == "control"
	lab.recalled = recalled
	root.add_child(lab)
	if not lab.error.is_empty():
		printerr(lab.error)
		return false
	p = lab.player
	b = lab.behavior
	touch.attach(lab)
	await ticks(12)
	return true

func jump_right(duration: int) -> void:
	touch.move(1)
	touch.jump(true)
	await ticks(duration)
	touch.jump(false)
	touch.move(0)
	await ticks(32)

func ridge() -> void:
	if b: photo("01")
	touch.move(1)
	await ticks(55)
	touch.move(0)
	await ticks(8)
	if b: photo("02")
	await ticks(60)
	print("Ridge start ",status())
	check(p.grounded_contact() and absf(p.position.y-(260 if b else 302))<1,"entry height")
	if b:
		check(b.pinned and lab.beetle.motor.position==lab.RIDGE.foot,"pinned at perch")
		photo("03")
	await jump_right(29)
	print("Ridge end ",status())
	check(p.grounded_contact() and absf(p.position.y-(126 if b else 398))<1,"high shelf needs shell")
	if b: photo("04")

func basin() -> void:
	var hp: float = lab.controller.actor_resources.health.current
	touch.move(1)
	await ticks(36)
	touch.move(0)
	var landing := p.position
	await ticks(18)
	photo("05")
	for phase: StringName in [&"run",&"hop",&"dash",&"drop",&"rest"]:
		for i in 90:
			if b.state == phase: break
			await ticks(1)
		check(b.state==phase,"reached "+phase)
		await ticks(9)
		photo("%02d" % (4+phases.find(phase)))
		check(landing.distance_to(p.position)<1,"no push during "+phase)
	check(phases==[&"watch",&"rear",&"run",&"hop",&"dash",&"drop",&"rest"],"two descending leaps")
	check(lab.commits==1 and lab.beetle.motor.position==Vector2(250,464),"one receipt")
	check(hp==lab.controller.actor_resources.health.current,"no contact damage")
	await ticks(45)
	touch.jump(true)
	await ticks(20)
	touch.jump(false)
	await ticks(45)
	check(p.grounded_contact() and absf(p.position.y-404)<1,"jump through settled shell from below")
	photo("11")
	await ticks(90)
	check(p.grounded_contact() and absf(p.position.y-404)<1 and b.state==&"rest","stable resting support")
	# Dropping through a shell immediately above solid ground must not
	# leave the player's platform exception latched on the next jump.
	touch.finger(touch.MOVE,touch.controls.left_center,true)
	touch.drag(touch.MOVE,touch.controls.left_center+Vector2.DOWN*touch.controls.radius)
	await ticks(3)
	touch.jump(true)
	await ticks(5)
	touch.move(0)
	touch.jump(false)
	await ticks(60)
	check(p.grounded_contact() and absf(p.position.y-446)<1,"drop to the floor inside the settled shell")
	touch.jump(true)
	await ticks(20)
	touch.jump(false)
	await ticks(50)
	check(p.grounded_contact() and absf(p.position.y-404)<1,"reboard the same shell after dropping")
	await jump_right(29)
	check(p.grounded_contact() and absf(p.position.y-270)<1,"climb back using the resting shell")
	photo("12")

func front() -> void:
	await ticks(66)
	var at: Vector2 = lab.beetle.motor.position
	check(b.pinned and at.x>432 and at.x<=478,"brake before overlap")
	photo("13")
	await ticks(60)
	check(b.pinned and at==lab.beetle.motor.position and p.position.distance_to(Vector2(512,302))<1,"no displacement")
	touch.jump(true)
	await ticks(15)
	touch.jump(false)
	check(not b.pinned and lab.beetle.motor.position.x>at.x,"resume once cleared")
	await ticks(110)
	check(b.state==&"rest","escape complete")

func rejected_hit() -> void:
	var actor: EnemyActor = lab.beetle
	var hp := actor.health.current
	var receiver := actor.damageable
	var event := {"event_id":"lab-pulse","source_faction":&"player","amount":hp,
		"target_actor_id":receiver.actor_id,"target_epoch":receiver.damage_epoch}
	check(not receiver.receive_damage(event) and not receiver.can_receive_effects(),"reject lethal packet and status")
	check(not actor.motor.is_in_group(&"grapple_target"),"no grapple latch")
	var gun: ShootAbility = lab.controller.shoot_ability
	var equipment: Dictionary = lab.state.candidate()
	equipment.flags.append("gun")
	check(lab.state.commit(equipment,lab.state.revision) and gun.enabled,"fixture owns pulse gun")
	var fired := []
	var impacts := []
	gun.projectile_impacted.connect(func(point: Vector2,_direction: Vector2): impacts.append(point))
	gun.shot_fired.connect(func(dir: Vector2,id: int): fired.append([dir,id]))
	var energy: float = lab.controller.combat_energy.current
	touch.fire((actor.motor.position-Vector2(0,20)-p.position).normalized())
	await ticks(30)
	check(not impacts.is_empty() and Rect2(451,278,8,42).has_point(impacts[0]),"pulse strikes right edge of shell")
	check(fired.size()>0 and hp==actor.health.current and not actor.health.terminal,"real shot cannot kill")
	check(lab.controller.combat_energy.current==energy and lab.pending_defeats.is_empty(),"no combat payout")

func retry() -> void:
	lab.allow_write = false
	touch.move(1)
	await ticks(36)
	touch.move(0)
	await ticks(20)
	check(lab.attempts>0 and lab.commits==0 and b.state==&"watch","blocked write keeps watch")
	touch.move(-1)
	await ticks(36)
	touch.move(0)
	lab.allow_write = true
	await ticks(15)
	check(b.state==&"watch","leaving cancels failed alarm")
	touch.move(1)
	await ticks(36)
	touch.move(0)
	await ticks(50)
	check(lab.commits==1 and b.state==&"run","retry enters escape")
	var damage := DamageRequest.new()
	damage.token = lab.lifetime.token()
	damage.health_epoch = lab.controller.actor_resources.health.epoch
	damage.actor_epoch = lab.lifetime.actor_epoch
	damage.source_id = &"trial_fatal"
	damage.target_id = &"player"
	damage.event_id = &"retry"
	damage.amount = lab.controller.actor_resources.health.current
	check(lab.policy.submit(damage),"lethal player damage accepted")
	await ticks(12)
	var frozen: Vector2 = lab.beetle.motor.position
	await ticks(30)
	check(lab.controller.actor_resources.health.terminal and frozen==lab.beetle.motor.position,"escape freezes at death")

func suite() -> bool:
	if not await start("control"): return false
	await ridge()
	if not await start("ridge"): return false
	await ridge()
	if not await start("basin",true): return false
	await basin()
	if not await start("front"): return false
	await front()
	if not await start("hit"): return false
	await rejected_hit()
	if not await start("retry",true): return false
	await retry()
	if not await start("reentry",true,lab.recalled): return false
	check(b.state==&"rest" and lab.beetle.motor.position==Vector2(250,464) and lab.commits==0,"reopen committed as stone")
	b.reset(false)
	await ticks(30)
	check(b.state==&"watch" and lab.beetle.motor.position==lab.BASIN.foot,"fresh reset")
	return true

func run() -> void:
	capture = OS.get_cmdline_user_args().has("--capture")
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		trace = FileAccess.open(OUT+"trace.txt",FileAccess.WRITE)
	var complete := await suite()
	check(complete,"all fixtures opened")
	if lab.audio_service: await lab.audio_service.shutdown()
	lab.free()
	print("SHELL LAB failures=",failures," checks=",checks," complete=",complete)
	quit(1 if not complete or failures else 0)

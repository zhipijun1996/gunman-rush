extends SceneTree
## --fixed-fps 60 --script res://tests/m55_lab_test.gd [-- --capture]
const Scene := preload("res://tests/m55_lab.tscn")
const OUT := "res://../build/m56/trial/world/"
const REST := Vector2(394,464)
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
var stills := 0
var pending_photo := ""
var starting_hp: float
var cues: Array[StringName] = []
var impacts: Array[Vector2] = []
var shots := 0

func hp() -> float:
	return lab.controller.actor_resources.health.current

func on_shell() -> bool:
	if not p.grounded_contact() or not b: return false
	for i in p.get_slide_collision_count():
		var hit := p.get_slide_collision(i)
		if hit.get_collider() == lab.beetle.motor.get_node("Shell") and hit.get_normal().y < -0.9:
			return true
	return false

func cue(event: StringName) -> void:
	cues.append(event)
	if event in [&"block",&"tuck",&"peek",&"emerge",&"contact",&"empty"]:
		print(trial," ",frame," ",event," ",status())
		if trace:
			trace.store_line(str(trial," ",frame," cue ",event))
			pending_photo = event

func fire(direction: Vector2) -> void:
	if trace: trace.store_line(str(trial," ",frame," aim ",direction))
	touch.fire(direction)

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",trial," ",frame," ",label," ",status())
		failures += 1

func status() -> String:
	if not is_instance_valid(p): return "no player"
	var player := str(p.position," floor=",p.grounded_contact()," hp=",hp()," shots=",shots)
	if not b: return player + " removed"
	return str(player," ",b.state," ",lab.beetle.motor.position," pinned=",b.pinned,
		" beetle_hp=",lab.beetle.health.current," support=",on_shell()," tucked=",b.tucked_left)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		frame += 1
		if b and (phases.is_empty() or phases.back() != b.state):
			phases.append(b.state)
			print(trial," ",frame," ",status())
		if trace:
			trace.store_line(str(trial," ",frame," ",status()," ",touch.contacts))
			if not pending_photo.is_empty():
				photo(pending_photo)
				pending_photo = ""

func photo(id: String) -> void:
	if not capture: return
	if not RenderingServer.render_loop_enabled: RenderingServer.force_draw(false)
	stills += 1
	var file := "%03d.png" % stills
	var img := root.get_texture().get_image()
	check(img.save_png(OUT+"frames/"+file)==OK,"save "+id)
	var note := str("PHOTO ",file," ",trial," ",frame," ",id," ",status())
	trace.store_line(note)
	print(note)

func start(label: String, basin := false, recalled := false) -> bool:
	if lab:
		if b: b.cue.disconnect(cue)
		await lab.audio_service.shutdown()
		lab.free()
	lab = Scene.instantiate()
	trial = label
	frame = 0
	phases.clear()
	lab.basin = basin
	lab.front = trial in ["front","moving"]
	lab.empty = trial in ["control","no_shell"]
	lab.recalled = recalled
	root.add_child(lab)
	if not lab.error.is_empty():
		printerr(lab.error)
		return false
	p = lab.player
	b = lab.behavior
	touch.attach(lab)
	starting_hp = hp()
	cues.clear()
	impacts.clear()
	shots = 0
	if b: b.cue.connect(cue)
	var gun: ShootAbility = lab.controller.shoot_ability
	check(gun.enabled and gun.weapon.mode==WeaponDefinition.Mode.PULSE and p.tuning.projectile_damage==5,"world starter gun")
	gun.projectile_impacted.connect(func(point: Vector2,_direction: Vector2): impacts.append(point))
	gun.shot_fired.connect(func(_dir: Vector2,_id: int): shots += 1)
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
	photo("start")
	touch.move(1)
	await ticks(55)
	touch.move(0)
	await ticks(8)
	photo("landing")
	await ticks(60)
	print("Ridge start ",status())
	check(p.grounded_contact() and absf(p.position.y-(260 if b else 302))<1,"entry height")
	if b:
		check(b.pinned and lab.beetle.motor.position==lab.RIDGE.foot,"pinned at perch")
		photo("stand")
	await jump_right(29)
	print("Ridge end ",status())
	check(p.grounded_contact() and absf(p.position.y-(126 if b else 398))<1,"high shelf needs shell")
	check(hp()==starting_hp and shots==0,"cross ridge without firing or damage")
	photo("shelf")

func climb() -> void:
	photo("takeoff")
	await jump_right(29)
	check(p.grounded_contact() and absf(p.position.y-(270 if b else 446))<1,"return ledge needs support")
	check(hp()==starting_hp,"return unharmed")
	photo(trial+"_return")

func drop_through() -> void:
	touch.finger(touch.MOVE,touch.controls.left_center,true)
	touch.drag(touch.MOVE,touch.controls.left_center+Vector2.DOWN*touch.controls.radius)
	await ticks(3)
	touch.jump(true)
	await ticks(5)
	touch.move(0)
	touch.jump(false)
	await ticks(40)

func basin() -> void:
	touch.move(1)
	await ticks(36)
	touch.move(-1)
	await ticks(24)
	touch.move(0)
	var landing := p.position
	await ticks(6)
	photo("retreat")
	for phase: StringName in [&"run",&"hop",&"dash",&"drop",&"rest"]:
		for i in 90:
			if b.state == phase: break
			await ticks(1)
		check(b.state==phase,"reached "+phase)
		await ticks(9)
		photo(phase)
		check(landing.distance_to(p.position)<1,"safe retreat during "+phase)
	check(phases==[&"watch",&"rear",&"run",&"hop",&"dash",&"drop",&"rest"],"two descending leaps")
	check(lab.commits==1 and lab.beetle.motor.position==REST,"one receipt")
	await jump_right(24)
	check(on_shell() and absf(p.position.y-404)<1,"land from above")
	photo("live_support")
	await ticks(90)
	check(on_shell() and b.state==&"rest" and shots==0,"stable live support without firing")
	await climb()

func front() -> void:
	for i in 72:
		if b.pinned: break
		await ticks(1)
	check(b.pinned and p.position.x-lab.beetle.motor.position.x>=34,"brake before overlap")
	await ticks(15)
	photo("front")
	check(hp()<starting_hp and p.position.x>512,"head-on impact knocks player away")
	await ticks(130)
	check(b.state==&"rest","escape complete")

func moving_landing() -> void:
	await ticks(22)
	touch.jump(true)
	touch.move(1)
	await ticks(9)
	touch.move(0)
	await ticks(12)
	touch.jump(false)
	for i in 22:
		if on_shell(): break
		await ticks(1)
	check(on_shell() and b.state==&"hop" and lab.beetle.motor.position.y>320,"catch falling ridge")
	photo("moving")
	var landing := p.position
	touch.jump(true)
	await ticks(7)
	touch.jump(false)
	check(p.position.y<landing.y-44 and hp()==starting_hp,"spring off falling back without damage")
	photo("spring")
	await ticks(90)

func underneath() -> void:
	touch.move(1)
	await ticks(36)
	touch.move(0)
	await ticks(110)
	check(b.state==&"drop" and hp()==starting_hp,"below the descending shell")
	touch.jump(true)
	photo("under")
	await ticks(16)
	touch.jump(false)
	touch.move(-1)
	await ticks(18)
	touch.move(0)
	await ticks(35)
	check(hp()==starting_hp-1 and cues.count(&"contact")==1,"belly hit and retreat")

func side() -> void:
	touch.move(1)
	await ticks(32)
	touch.move(0)
	await ticks(20)
	check(hp()<starting_hp and p.position.x<REST.x-40,"unprotected side knocks player back")
	photo("side")

func rear() -> void:
	await jump_right(48)
	check(hp()==starting_hp and p.position.x>REST.x+45,"leap cleanly over live animal")
	photo("bypass")
	touch.move(-1)
	await ticks(8)
	touch.move(0)
	await ticks(20)
	check(hp()==starting_hp-1 and p.position.x>REST.x+45,"rear flank knocks player back")
	photo("rear")

func combat(kill: bool) -> void:
	var actor: EnemyActor = lab.beetle
	var initial := actor.health.current
	var energy: float = lab.controller.combat_energy.current
	var receiver := actor.damageable
	var event := {"event_id":"no-point","source_faction":&"player","amount":initial,
		"target_actor_id":receiver.actor_id,"target_epoch":receiver.damage_epoch}
	check(not receiver.receive_damage(event),"cannot kill without a spatial hit")
	check(not actor.damageable.can_receive_effects() and not actor.motor.is_in_group(&"grapple_target"),"no status or grapple")
	fire(Vector2(1,-0.12))
	await ticks(21)
	print("block ",impacts," ",status())
	check(shots==1 and impacts.size()==1 and &"block" in cues,"first pulse hits armour")
	check(initial==actor.health.current and b.tucked_left<=0,"block does not expose passage")
	photo(trial+"_block")
	fire(Vector2.RIGHT)
	await ticks(20)
	print("weak ",impacts," ",status())
	check(shots==2 and impacts.size()==2 and &"tuck" in cues and b.tucked_left>0,"second pulse forces tuck")
	check(actor.health.current==initial-p.tuning.projectile_damage and not actor.health.terminal,"one pulse damage")
	photo(trial+"_tuck")
	if kill:
		var wounded := actor.health.current
		fire(Vector2.RIGHT)
		await ticks(22)
		check(shots==3 and impacts.size()==3 and wounded==actor.health.current,"closed shell rejects repeat shot")
		await ticks(60)
		check(&"peek" in cues and &"emerge" in cues and cues.find(&"peek")<cues.find(&"emerge"),"warn before rearming")
		fire(Vector2.RIGHT)
		await ticks(32)
		check(shots==4 and actor.health.terminal and b.state==&"empty","finish exposed beetle")
		check(actor.motor.position==REST,"empty shell in basin")
		photo("empty")
	check(lab.controller.combat_energy.current==energy and lab.pending_defeats.is_empty(),"no combat payout")
	touch.move(1)
	for i in 72:
		if p.position.x>=REST.x-2: break
		await ticks(1)
	touch.move(0)
	await ticks(72)
	print(trial," inside ",status())
	check(absf(p.position.x-REST.x)<4 and absf(p.position.y-446)<1 and hp()==starting_hp,"pass through safely")
	photo(trial+"_inside")
	if not kill:
		check(not &"emerge" in cues,"cannot rearm inside player")
		touch.move(1)
		await ticks(14)
		touch.move(0)
		await ticks(36)
		check(&"emerge" in cues and p.position.x>REST.x+35 and hp()==starting_hp,"cross and release safely")
		return
	# The exception must expire even though solid ground is directly below.
	for i in 2:
		touch.jump(true)
		await ticks(20)
		touch.jump(false)
		await ticks(50)
		check(on_shell() and absf(p.position.y-404)<1,"board dead shell from below")
		if i==0:
			await drop_through()
			check(not on_shell() and absf(p.position.y-446)<1,"drop through dead shell")
	await ticks(90)
	check(on_shell(),"stable dead support after reboarding")
	await climb()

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
	if not await start("moving"): return false
	await moving_landing()
	if not await start("under",true): return false
	await underneath()
	if not await start("no_shell",true): return false
	touch.move(1)
	await ticks(36)
	touch.move(0)
	await climb()
	if not await start("side",true,true): return false
	await side()
	if not await start("rear",true,true): return false
	await rear()
	if not await start("cross",true,true): return false
	await combat(false)
	if not await start("kill",true,true): return false
	await combat(true)
	if not await start("retry",true): return false
	await retry()
	if not await start("reentry",true,lab.recalled): return false
	check(b.state==&"rest" and lab.beetle.motor.position==REST and lab.commits==0,"reopen committed at bottom")
	await jump_right(30)
	photo("edge")
	check(on_shell() and p.position.x<REST.x-20 and hp()==starting_hp,"land on near edge without grazing damage")
	await drop_through()
	photo("through")
	check(hp()<starting_hp and not on_shell(),"intentional drop into live body costs health")
	touch.move(-1)
	await ticks(24)
	touch.move(0)
	b.reset(false)
	await ticks(30)
	check(b.state==&"watch" and lab.beetle.motor.position==lab.BASIN.foot,"fresh reset")
	return true

func run() -> void:
	capture = OS.get_cmdline_user_args().has("--capture")
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT+"frames"))
		trace = FileAccess.open(OUT+"trace.txt",FileAccess.WRITE)
		if not trace:
			quit(1)
			return
	var complete := await suite()
	check(complete,"all fixtures opened")
	if is_instance_valid(b): b.cue.disconnect(cue)
	if trace: trace.close()
	if lab.audio_service: await lab.audio_service.shutdown()
	lab.free()
	print("SHELL LAB failures=",failures," checks=",checks," complete=",complete)
	quit(1 if not complete or failures else 0)

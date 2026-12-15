extends Node2D
const L=preload("res://bell/layout.gd")
const PLAYER=preload("res://game/player/player.tscn")
var session:OrdinaryRoomSession
var actor:PlayerController
var player:PlayerMotor
var input:RoomTouchControls
var hp:HealthState
var music
var painter
var hud
var cam
var capture=OS.get_environment("WIND_FILM")
var trial=OS.get_environment("WIND_TEST")
var tour=false
var guide
var decks={}
var birds=[]
var room=0
var now=""
var last=""
var flags=0
var seeds=0
var dead=0
var invul=0.0
var tick=0
var age=0.0
var lift=0.0
var charge=0.0
var rotor=0.0
var bridge=0.0
var hold=0.0
var saw=Vector2.ZERO
var hits=0
var falls=0
var shots=0
var home=Vector2(206,-18)
var use=false
var view=Vector2(367,-165)
var lead=0.0
var fade=0.0
var message=""
var sub=""
var pulse=Vector2.ZERO
var rip=0.0
var menu=0
var recording
var over=false
var quiet=0.0
var shuttle=0.0
var retrace=0.0
const LOCK=Vector2(2372,-382)
const FILE="user://afterwind.json"
func has(bit):return (flags&bit)!=0
func _ready():
	tour=trial!="" or "--tour" in OS.get_cmdline_user_args()
	process_mode=Node.PROCESS_MODE_ALWAYS
	var resume="--resume" in OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var mode=str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('mode')",true))
		tour=mode=="tour"
		resume=mode=="resume"
	if resume and not tour:read_save()
	session=OrdinaryRoomSession.new()
	session.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(session)
	if trial=="" or capture!="":
		session.audio_service=PlayerWeaponFeelAudioV2.new()
		session.add_child(session.audio_service)
	player=PLAYER.instantiate()
	session.player=player
	session.add_child(player)
	actor=player.get_node("Controller")
	session.controller=actor
	hp=actor.actor_resources.health
	actor.enable_shot_energy()
	actor.router.set_meta(&"world_up_interaction",true)
	player.get_node("CourierVisual").hide()
	player.get_node("PlayerVisualAdapter").process_mode=Node.PROCESS_MODE_DISABLED
	player.add_child(PlayerPresentationRuntime.make_body(player,actor,"PlayerBody","courier"))
	PlayerPresentationRuntime.attach(player)
	var aim=PlayerAimGuide.new()
	aim.controller=actor
	player.add_child(aim)
	var vignette=FocusVignette.new()
	vignette.ability=actor.air_focus_ability
	session.add_child(vignette)
	var heal=WorldFocusHeal.new()
	heal.controller=actor
	heal.settings=JSON.parse_string(FileAccess.get_file_as_string("res://config/focus_heal.json"))
	session.focus_heal=heal
	player.add_child(heal)
	heal.ready_to_heal.connect(repair)
	actor.interact_requested.connect(func():use=true)
	actor.shoot_ability.shot_fired.connect(func(_a,_b):shots+=1)
	actor.reset_at(home)
	input=RoomTouchControls.mount(session)
	session.touch_controls=input
	input.pause_requested.connect(panel.bind(1))
	input.map_requested.connect(panel.bind(2))
	if tour:
		actor.set_physics_process(false)
		input.set_enabled(false)
		guide=preload("res://bell/pilot.gd").new()
	process_physics_priority=10
	lift=1.0 if has(1) else 0.0
	quiet=1.0 if has(4) else 0.0
	bridge=1.0 if has(2) else 0.0
	for row in L.DECKS:deck(row)
	if not has(2):clasp()
	for i in 3:spawn(i)
	view=Vector2(max(368,home.x),home.y-145)
	if trial=="" or capture!="":
		cam=Camera2D.new()
		add_child(cam)
		cam.zoom=Vector2.ONE*1.52
		cam.make_current()
		painter=preload("res://bell/stage.gd").new()
		painter.g=self
		painter.z_index=-5
		add_child(painter)
		hud=preload("res://bell/hud.gd").new()
		hud.g=self
		var ui=CanvasLayer.new()
		ui.layer=6
		add_child(ui)
		ui.add_child(hud)
		music=preload("res://bell/score.gd").new()
		add_child(music)
	if capture!="":
		RenderingServer.frame_post_draw.connect(snap)
	if trial!="":
		recording=FileAccess.open("user://trace.csv",FileAccess.WRITE)
	notify(L.ROOMS[room],"风把钟舌吹到了上面" if room==0 else "循风铃回去")
func repair():
	var h=session.focus_heal
	var id="windheal"+str(tick)
	if h.available() and actor.router.focus_heal_held() and actor.combat_energy.consume(id,float(h.settings.cost)):
		hp.heal(ActorResourceRequest.new(StringName(id),hp.epoch,h.settings.heal,hp.get_instance_id()))
		h.resolve(true)
	else:h.resolve(false)

func notify(a,b):
	message=a
	sub=b
	fade=2.7
func cue(name):
	if music:music.cue(name)
func flash(p):
	pulse=p
	rip=1.0
func deck(row):
	var b=AnimatableBody2D.new()
	b.name=row[0]
	b.collision_mask=0
	b.add_to_group("one_way_platform")
	var c=CollisionShape2D.new()
	c.shape=RectangleShape2D.new()
	c.shape.size=Vector2(row[3],14)
	c.one_way_collision=true
	c.one_way_collision_margin=7
	b.add_child(c)
	var d={"id":row[0],"x":row[1],"y":float(row[2]),"w":row[3],"kind":row[4],"body":b}
	decks[row[0]]=d
	d.y=surface(d)
	b.position=Vector2(d.x+d.w*.5,d.y+7)
	add_child(b)
func surface(d):
	match d.id:
		"pawl":return -165-282*bridge
		"hoist":return -390+427*lift
		"counter":return -50-427*lift
		"echo":return -571-192*(1-quiet)
		"link":return -8-351*quiet
		"return":return -9-329*shuttle
	return d.y
func clasp():
	var area=Area2D.new()
	area.position=LOCK
	area.collision_layer=4
	area.collision_mask=0
	var receiver=Damageable.new()
	receiver.name="Damageable"
	receiver.actor_id=area.get_instance_id()
	receiver.faction=&"switch"
	receiver.max_health=1
	receiver.grants_combat_energy=false
	area.add_child(receiver)
	var c=CollisionShape2D.new()
	c.shape=CircleShape2D.new()
	c.shape.radius=25
	area.add_child(c)
	add_child(area)
	receiver.died.connect(func():
		event(2,LOCK,"铜扣松脱","踏上从下面升起的短桥")
		area.queue_free())
func spawn(i):
	if dead&(1<<i):return
	var area=Area2D.new()
	area.collision_layer=4
	area.collision_mask=0
	area.position=L.PERCH[i]
	var target=Damageable.new()
	target.name="Damageable"
	target.max_health=1
	target.actor_id=area.get_instance_id()
	target.faction=&"enemy"
	target.grants_combat_energy=true
	area.add_child(target)
	var c=CollisionShape2D.new()
	c.shape=CircleShape2D.new()
	c.shape.radius=23
	area.add_child(c)
	add_child(area)
	var bird={"id":i,"unit":area,"wait":.18,"dive":0.0,"warn":0.0,"aim":Vector2.ZERO,"hit":0.0,"face":-1.0}
	birds.append(bird)
	target.damaged.connect(func(_change):bird.hit=.18)
	target.died.connect(func():
		dead|=1<<i
		if trial!="":print("DEAD ",i," ",tick)
		cue("note")
		flash(area.position)
		area.set_deferred("monitorable",false)
		save())
func attack(dt,p):
	for o in birds:
		if dead&(1<<o.id):continue
		var perch=L.PERCH[o.id]
		var active=o.id!=2 or has(1)
		var unit=o.unit
		o.hit=max(0.0,o.hit-dt)
		var rest=perch+Vector2(38*sin(age*1.9+o.id),15*sin(age*3.2))
		if o.dive>0:
			o.dive=max(0.0,o.dive-dt)
			unit.position=rest.lerp(o.aim,sin((1-o.dive/.94)*PI))
			if p.distance_to(unit.position)<34:damage(o.id)
		elif o.warn>0:
			o.warn=max(0.0,o.warn-dt)
			if o.warn==0:
				o.dive=.94
				o.wait=.86
		else:
			unit.position=rest
			o.wait-=dt
			o.face=-1 if p.x<rest.x else 1
			if active and o.wait<=0 and abs(p.x-rest.x)<293 and abs(p.y-rest.y)<238:
				o.aim=p
				o.warn=.59
				cue("owl")
func damage(source):
	if invul>0:return
	invul=1.25
	hits+=1
	hp.apply_damage(ActorResourceRequest.new(StringName("contact_"+str(tick)),hp.epoch,1,hp.get_instance_id()))
	flash(player.position)
	cue("drop")
	if trial!="":print("HIT ",source," ",tick)
	if hp.terminal:
		hp.configure(actor.actor_resources.health_definition)
		recover()
func recover():
	falls+=1
	invul=1.3
	actor.return_to_segment(home)
	view=home+Vector2(0,-85)
	flash(home)
	cue("drop")
func save():
	if tour:return
	var data=JSON.stringify([flags,seeds,dead,home.x,home.y,room])
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('afterwind1','"+data+"')}catch(e){}",true)
	else:
		var f=FileAccess.open(FILE,FileAccess.WRITE)
		if f:f.store_string(data)
func read_save():
	var raw=""
	if OS.has_feature("web"):raw=str(JavaScriptBridge.eval("localStorage.getItem('afterwind1')",true))
	elif FileAccess.file_exists(FILE):raw=FileAccess.get_file_as_string(FILE)
	var row=JSON.parse_string(raw)
	if row is Array and row.size()==6 and row[5] in [0.0,1.0,2.0]:
		flags=int(row[0])
		seeds=int(row[1])
		dead=int(row[2])
		home=Vector2(row[3],row[4])
		room=int(row[5])
func checkpoint(x,y):
	home=Vector2(x,y-18)
	save()
func event(bit,p,a,b):
	if has(bit):return
	flags|=bit
	cue("bell")
	flash(p)
	notify(a,b)
	save()
	if trial!="":print("EVENT ",bit," ",tick," ",player.position)
func machines(dt,p):
	if now=="drive" and abs(p.x-L.WINCH.x)<70 and (use or has(1)):
		event(1,L.WINCH,"松开棘轮","回到左边  ·  站稳吊台让配重下沉")
		checkpoint_once(3010,90)
	if has(1):
		if now=="hoist" and lift>.98:
			charge=min(1.0,charge+dt*1.5)
			if charge>=1.0:
				hold=3.5
				charge=0
				cue("bell")
		else:charge=max(0.0,charge-dt*2)
		hold=max(0.0,hold-dt)
		if now=="hoist" and lift<.02:hold=max(hold,2.0)
		lift=move_toward(lift,0.0 if hold>0 else 1.0,dt*.46)
	bridge=move_toward(bridge,1.0 if has(2) else 0.0,dt*1.26)
	if now=="choir" and has(1) and abs(p.x-L.BELL.x)<65:
		event(4,L.BELL,"风息","循着钟声向西  ·  回到麦田上方")
	quiet=move_toward(quiet,1.0 if has(4) else 0.0,dt*.63)
	if has(8):
		if now=="return" and shuttle<.02:retrace=4.5
		retrace=max(0.0,retrace-dt)
		shuttle=move_toward(shuttle,1.0 if retrace>0 else 0.0,dt*.58)
	for key in ["counter","hoist","echo","link","return","pawl"]:
		var d=decks[key]
		d.y=surface(d)
		d.body.position.y=d.y+7
	for i in L.SEEDS.size():
		if not seeds&(1<<i) and p.distance_to(L.SEEDS[i])<36:
			seeds|=1<<i
			flash(L.SEEDS[i])
			cue("note")
			save()
	if now=="belfry" and abs(p.x-L.RUNE.x)<55 and has(4):
		event(8,L.RUNE,"钟舌归位","麦田的路已接通  ·  还可以回去找遗落的风羽")
		checkpoint_once(126,-346)
	# A clutch in the drive cuts the low sweeper and wakes the loft sentry.
	var q=age*2.08 if not has(1) else 0.0
	saw=Vector2(903,19+103*cos(q)) if not has(1) else Vector2(903,258)
	if not has(1) and p.distance_to(saw)<40:damage(3)
	if not has(4) and p.x>486 and p.x<670 and p.y<55:
		player.wind_acceleration=Vector2(0,-760)
		player.wind_cap=110
func checkpoint_once(x,y):
	if home!=Vector2(x,y-18):checkpoint(x,y)
func visit(p):
	var next=room
	if room==0 and p.x>1850:next=1
	if room==1 and p.x<1790:next=2 if p.y< -355 else 0
	if room==2 and p.x>1850:next=1
	if room==2 and (p.y> -322 or p.x<460) and p.x<1790:next=0
	if room==0 and p.y< -408 and p.x>510 and p.x<1790 and has(1):next=2
	if next!=room:
		room=next
		var hints=["从另一面看麦田" if has(4) else "谷仓在东面","沿下层去找金色棘轮" if not has(1) else "站稳翼台，乘风而上","让庭心的钟响起来"]
		notify(L.ROOMS[room],hints[room])
		if trial!="":print("ROOM ",room," ",tick," ",p)
	if now==last or now=="":return
	if trial!="":print("LAND ",now," ",tick," ",p)
	last=now
	if now=="porch":checkpoint(1810,0)
	if now=="lintel":checkpoint(1850,-570)
	if now=="choir":checkpoint(1320,-602)
	if now=="lookout":checkpoint(413,-462)
	if now=="bed" and not has(1):checkpoint(1050,110)
	cue("wings")
func panel(k):
	if tour and trial!="":return
	menu=0 if menu else k
	actor.router.clear("menu")
	get_tree().paused=menu!=0
	if music:music.suspend(menu!=0)
	if hud:hud.queue_redraw()
func _input(e):
	if menu and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		get_viewport().set_input_as_handled()
		if menu==1 and e.position.x>369 and e.position.x<911 and e.position.y>=407 and e.position.y<=498:
			if e.position.x<640 and e.position.x>369:recover()
			else:
				AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))
				hud.queue_redraw()
				return
		panel(menu)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_BACKSPACE and not menu:recover()
		if e.keycode in [KEY_ESCAPE,KEY_P]:panel(1)
		if e.keycode==KEY_M:panel(2)
func _ready_floor(p):
	if player.is_on_floor():
		for d in decks.values():
			if p.x>d.x-13 and p.x<d.x+d.w+13 and abs(p.y+18-d.y)<9:return d.id
	return ""
func _physics_process(dt):
	if menu or over:return
	tick+=1
	age+=dt
	rotor+=dt*(1-quiet)
	invul-=dt
	fade-=dt
	rip=max(0.0,rip-dt*1.52)
	if tour:
		guide.run(self)
		actor.physics_tick(dt)
	var p=player.position
	p.x=clampf(p.x,45,3280)
	player.position=p
	if p.y>331:
		recover()
		p=player.position
	now=_ready_floor(p)
	visit(p)
	machines(dt,p)
	attack(dt,p)
	if music:music.mix(.8,room==1,room==2)
	if cam:
		lead=lerpf(lead,clampf(player.velocity.x/260.0,-1,1)*59.0,1-exp(-dt*3.8))
		var off=-57.0
		if not has(4):off=lerpf(-177.0,-57.0,smoothstep(239.0,500.0,p.x))
		if has(4) and p.x<510 and p.y< -357:off=36.0
		var target=Vector2(clampf(p.x+lead,364,3020),p.y+off+smoothstep(170.0,750.0,player.velocity.y)*62)
		view.x=lerpf(view.x,target.x,1-exp(-dt*8))
		view.y=lerpf(view.y,target.y,1-exp(-dt*(5.5+3*smoothstep(130.0,750.0,player.velocity.y))))
		view.y=clampf(view.y,p.y-182,p.y+168)
		cam.position=view.round()
		painter.queue_redraw()
		hud.queue_redraw()
	if recording:recording.store_line("%d,%d,%.2f,%.2f,%s,%d,%d,%d,%d,%d"%[tick,room,p.x,p.y,now,flags,seeds,hits,shots,falls])
	use=false
	if tour and (guide.done or tick>4200):
		over=true
		var ok=guide.done and has(8) and has(1) and has(4)
		print("AFTERWIND ",trial," ok=",ok," t=",tick," flags=",flags," seeds=",seeds," shots=",shots," hits=",hits," falls=",falls," dead=",dead)
		if trial!="":get_tree().quit(0 if ok else 1)
		elif OS.has_feature("web"):JavaScriptBridge.eval("location.href=location.pathname",true)
func snap():
	if tick%2 or tick==0 or over:return
	if trial=="quick" and tick%90:return
	var image=get_viewport().get_texture().get_image()
	image.save_jpg(capture.path_join("%05d.jpg"%(tick/2)),.93)

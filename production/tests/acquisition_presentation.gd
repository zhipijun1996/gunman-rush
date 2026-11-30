extends SceneTree
## Exercise the visual and sound consumers against the ordinary room's real actor.
## The transaction and control lock are covered by the acquisition sequence suite.
var errors := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,detail: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL acquisition presentation ",detail)

func run() -> void:
	var host: WorldGameHost=preload("res://tests/plains_test_host.tscn").instantiate()
	root.add_child(host)
	check(await preload("res://tests/plains_start_input.gd").take_ground_gun(host),"real courier has finished the waking pose")
	var room:=host.active
	var body:=PlayerPresentationRuntime.current_body(room.player)
	var sound:=room.audio_service
	var flags: Dictionary=room.state.value.duplicate(true)
	var ability_images: Array[String]=[]
	for spec: Array in [[&"gear","TG03","失步齿轮 TG03"],[&"equipment","G02","无忧余音"],[&"ability","W","壁攀装置"],[&"ability","H","钩索"],[&"ability","D","二段跳"],[&"ability","Q","反冲保护"],[&"ability","intro_active_skill","共鸣脉冲"],[&"ability","B","反冲炸弹"],[&"ability","weapon_shuriken","影步手里剑"]]:
		for frame in 8: await physics_frame
		var cues_before:=int(sound.played.get(&"major_acquisition",0))
		paused=true
		var view:=WorldAcquisitionPresentation.show_for(room,spec[0],spec[1],spec[2])
		view.present(.55)
		check(not body.visible and view.is_visible_in_tree() and view.held_texture!=null and view.held_region.has_area(),"a held object and the two-hand body replace idle: "+spec[1])
		check(view.caption.text=="获得了"+spec[2] and view.caption.modulate.a==1,"show the committed object's title")
		if spec[0]==&"equipment": check(view.held_texture==EquipmentCatalog.ICONS[spec[1]],"use the same equipment icon as the inventory")
		if spec[0]==&"ability":
			var key := view.held_texture.resource_path+str(view.held_region)
			if view.held_texture is AtlasTexture:
				var atlas := view.held_texture as AtlasTexture
				key = atlas.atlas.resource_path+str(atlas.region)
			check(key not in ability_images,"each ability and weapon has a distinct holdable picture")
			ability_images.append(key)
		check(int(sound.played.get(&"major_acquisition",0))==cues_before+1,"one victory cue can run with threats frozen")
		var voices:=sound._voices.filter(func(v: AudioStreamPlayer)->bool: return v.has_meta("director_origin") and v.get_meta("director_origin").get_ref()==view)
		if not voices.is_empty():
			view.set_suspended(true)
			check(voices[0].stream_paused,"an interrupted presentation suspends the fanfare")
			view.set_suspended(false)
		view.present(.75)
		check(int(sound.played.get(&"major_acquisition",0))==cues_before+1,"render sampling cannot repeat the sound")
		view.finish()
		check(body.visible and not view.layer.visible,"finishing restores the real idle and removes overlay")
		paused=false
		await process_frame
	check(room.state.value==flags,"the presentation cannot grant progress")
	check(await room.audio_service.shutdown(),"finish releases audio resources")
	host.free()
	await process_frame
	print("ACQUISITION PRESENTATION failures=",errors," checks=",checks)
	quit(1 if errors else 0)

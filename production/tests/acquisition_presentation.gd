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
	check_catalog_art(room)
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
		var caption: String = "获得了"+spec[2]
		if spec[1] == "intro_active_skill":
			caption += "\n瞄准右下练习铃，%s。" % room.controller.router.weapon_skill_prompt("脉冲")
		check(view.caption.text==caption and view.caption.modulate.a==1,"show the committed object's title and its practice cue")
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

func check_icon(room: OrdinaryRoomSession,kind: StringName,id: String,title: String) -> void:
	var view:=WorldAcquisitionPresentation.new()
	view.set_item(room,kind,id,"")
	var name_text:=view.item_title(kind,id,title)
	var chinese:=false
	for character: String in name_text:
		var code:=character.unicode_at(0)
		if code>=0x3400 and code<=0x9fff: chinese=true
	check(chinese and is_instance_valid(view.held_texture) and view.held_region.has_area(),"registered name and artwork for "+str(kind)+"/"+id)
	view.free()

func check_catalog_art(room: OrdinaryRoomSession) -> void:
	var catalog:=room.content_catalog
	var checked_sources: Dictionary={}
	for row: Dictionary in catalog.table("rewards").rows:
		var detail:=WorldGrantResult.catalog_item(row)
		if row.reward_kind=="equipment":
			detail={"kind":&"equipment","id":row.catalog_id,"title":EquipmentCatalog.item(row.catalog_id).name}
		elif row.reward_kind=="lost_gear":
			detail={"kind":&"gear","id":row.formal_item_id,"title":"失步齿轮 "+str(row.formal_item_id)}
		if detail.is_empty(): continue
		checked_sources[row.id]=true
		check_icon(room,detail.kind,detail.id,detail.title)
	for offer: Dictionary in catalog.table("shops").rows:
		check(checked_sources.has(offer.reward_key),"the shop's purchased product has art: "+offer.id)
	for quest: Dictionary in catalog.table("quests").rows:
		for item: Dictionary in quest.task_items:
			check_icon(room,&"quest_item",item.id,item.name)
	for branch: String in WorldWeaponWorkshop.PRIMARY:
		check_icon(room,&"weapon_branch",branch,"")
	for supply: String in WorldGrantResult.RESOURCE_NAMES:
		check_icon(room,&"resource",supply,WorldGrantResult.RESOURCE_NAMES[supply])
	check_icon(room,&"attack_upgrade","attack_rank","共享攻击 Lv3")
	check_icon(room,&"skill_upgrade","skill_tier_2","共享技能 Lv2")
	check_icon(room,&"weapon_unlock","gun","脉冲枪")
	check_icon(room,&"inventory_item","health_shard","")
	var view:=WorldAcquisitionPresentation.new()
	view.set_item(room,&"inventory_item","test_unique_artifact","res://assets/equipment/icons/B05.png")
	check(view.held_texture==EquipmentCatalog.ICONS["B05"] and view.item_title(&"inventory_item","test_unique_artifact","驿道手铃")=="驿道手铃","an authored item can supply its own texture and title")
	view.free()
	check(WorldAcquisitionPresentation.item_title(&"key","castle_key","")=="古堡钥匙","the castle key has a localized title even when its world row omits one")
	check(WorldAcquisitionPresentation.item_title(&"equipment_capacity_collectible","CAP03","CAP03")=="装备容量扣","an internal stock number does not become the caption")
	for spec: Array in [
		[&"health_fragment","HP01",WorldAcquisitionPresentation.HEALTH_SHARD],
		[&"resonance_fragment","RES04",WorldAcquisitionPresentation.RESONANCE_SHARD],
		[&"weapon_unlock","gun",PlainsOpening.GUN],
		[&"resource","note",PlainsRefreshAssets.OBJECTS]
	]:
		var sample:=WorldAcquisitionPresentation.new()
		sample.set_item(room,spec[0],spec[1],"")
		check(sample.held_texture==spec[2],"the visual identity matches the original pickup "+spec[1])
		sample.free()
	var buckle:=WorldAcquisitionPresentation.new()
	buckle.set_item(room,&"equipment_capacity_collectible","CAP06","")
	check(buckle.held_region.size.y<buckle.held_region.size.x and buckle.held_region.end.y<=36,"the wide buckle rests at its gilt lower edge")
	buckle.free()

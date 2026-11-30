class_name WorldCoinChest
extends WorldRoomInteraction
## One physical host for fixed map currency. Wallet entries come from coin contact.
const Art := preload("res://game/presentation/effects/art/coin_chest_sprite.gd")
@export var cache_id := ""
@export var amount := 0
var session: OrdinaryRoomSession
var prompt: Label
var surface:=Rect2()
var issue_id: String
var room_action := false
var cache := {}

static func tier(value: int) -> StringName:
	if value >= 40: return &"large"
	if value >= 10: return &"medium"
	return &"small"

static func host_identity(p: Dictionary, entity_id: String) -> String:
	var cache := str(p.get("cache_id",""))
	if not cache.is_empty(): return cache
	var action := str(p.get("action_id",""))
	return entity_id if action.is_empty() else action

static func validate_configuration(p: Dictionary, row: Dictionary, doc: Dictionary) -> String:
	if p.radius<=0: return "coin_chest:positive_radius_required"
	if not WorldRoomValidation.number(p.amount) or p.amount<0 or floorf(p.amount)!=p.amount: return "coin_chest:invalid_amount"
	if int(not p.cache_id.is_empty())+int(not p.action_id.is_empty())+int(p.amount>0)!=1:
		return "coin_chest:one_currency_source_required"
	var identity:=host_identity(p,row.id)
	for other: Dictionary in doc.entities.values():
		if other.id!=row.id and other.get("definition_id")=="interaction.coin_chest" and host_identity(other.properties,other.id)==identity:
			return "coin_chest:duplicate_source:"+identity
	if p.action_id.is_empty(): return ""
	var actions: Array=doc.get("actions",[]).filter(func(a): return a is Dictionary and a.get("id")==p.action_id)
	if actions.size()!=1: return "coin_chest:room_action_required"
	var a: Dictionary=actions[0]
	if a.get("room_id")!=doc.room_id or a.get("type")!="coin_chest" or a.get("section_id","main")!=p.section_id or a.get("repeat",false):
		return "coin_chest:invalid_room_action"
	var value: Variant=a.get("amount")
	if not WorldRoomValidation.number(value) or value<=0 or floorf(value)!=value: return "coin_chest:positive_amount_required"
	if not a.has("support_id"): return ""
	var surface_row: Dictionary=doc.entities.get(a.support_id,{})
	if surface_row.get("component")!="array:platforms": return "coin_chest:platform_required"
	var rect:=FixedWorldProvider.rect(surface_row.properties.rect)
	var foot:=FixedWorldProvider.point(p.position)+Vector2.DOWN*18
	if not is_equal_approx(foot.y,rect.position.y) or foot.x<rect.position.x or foot.x>rect.end.x: return "coin_chest:foot_off_platform"
	return ""

static func check_catalog(document: Dictionary, catalog: WorldContentCatalog) -> String:
	var hosts: Dictionary={}
	for row: Dictionary in document.get("entities",{}).values():
		if row.get("definition_id")!="interaction.coin_chest": continue
		var id:=str(row.properties.get("cache_id",""))
		if id.is_empty(): continue
		var reward:=catalog.lookup("coin_caches",id)
		if not reward.ok or reward.row.room!=document.room_id: return "coin_chest:wrong_cache:"+id
		if hosts.has(id) or document.get("sites",{}).has(id): return "coin_chest:duplicate_cache:"+id
		hosts[id]=true
	return ""

static func install_site_chests(host: OrdinaryRoomSession, document: Dictionary) -> void:
	# Older authored site placements use exactly the same chest and currency receipt.
	for row: Dictionary in host.content_context.get("coin_caches",[]):
		var site: Dictionary=document.get("sites",{}).get(row.id,{})
		if not WorldRoomValidation.vector(site.get("at")): continue
		var node:=WorldCoinChest.new()
		node.cache_id=row.id
		node.radius=42
		node.position=FixedWorldProvider.point(site.at)
		host.room.add_child(node)

func bind_session(host: OrdinaryRoomSession) -> void:
	session=host
	state=host.state
	if action_id.is_empty() and section_id=="main": section_id=host.room.section_at(position)
	if not cache_id.is_empty():
		action_id=cache_id
		cache=host.content_catalog.lookup("coin_caches",cache_id).row
		action=cache
		amount=int(cache.amount)
	elif not action_id.is_empty():
		action=state.content.action(action_id)
		room_action=true
		amount=int(action.amount)
		if action.has("support_id"):
			surface=host.room.platforms[host.room.platform_index(action.support_id)]
	else:
		action_id=str(get_meta(&"editor_entity_id"))
		action={"amount":amount}
	issue_id=cache_id if not cache_id.is_empty() else "chest:%s/%s"%[host.room.room_id,action_id]
	chest_sprite=Art.new()
	add_child(chest_sprite)
	chest_sprite.configure(tier(amount),Vector2.DOWN*18)
	state.committed.connect(_refresh)
	_refresh(state.revision)
	prompt=Label.new()
	prompt.position=Vector2(-110,-62)
	prompt.size.x=220
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
	prompt.add_theme_font_override("font",EquipmentMenu.UI_FONT)
	prompt.add_theme_font_size_override("font_size",14)
	prompt.add_theme_constant_override("outline_size",5)
	prompt.hide()
	add_child(prompt)
	host.controller.router.set_meta(&"world_up_interaction",true)

func opened() -> bool:
	return state.value.receipts.has("income:"+issue_id) or (room_action and state.value.receipts.has(action_id))

func _refresh(_revision: int) -> void:
	chest_sprite.set_open(opened())

func available(point: Vector2, section: String) -> bool:
	if not session or opened() or not session.lifetime.active or not session.controller.active or not session.player.grounded_contact(): return false
	if not session.pending_defeats.is_empty() or session.controller.has_pending_damage() or session.controller.actor_resources.health.terminal: return false
	if section!=section_id or point.distance_to(position)>radius or absf(point.y-position.y)>18: return false
	if not cache.is_empty():
		var requirements: Array=cache.get("requires",[]).duplicate()
		for flag: Variant in cache.get("completion_requires",[]):
			if flag not in requirements: requirements.append(flag)
		var valid:=session.content_catalog.condition_match({"requires":requirements,"excludes":cache.get("excludes",[])},state.value.flags,session.services.ledger().equipped)
		if not valid.ok or not valid.matches: return false
	elif not state.holds(action.get("requires",[])): return false
	if surface.has_area():
		for index in session.player.get_slide_collision_count():
			var hit:=session.player.get_slide_collision(index)
			var body:=hit.get_collider() as CollisionObject2D
			if body and hit.get_normal().y<-.7 and body.get_meta(&"world_ground",Rect2())==surface: return true
		return false
	var ray:=PhysicsRayQueryParameters2D.create(session.player.global_position,global_position,1,[session.player.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func open_chest(revision: int) -> bool:
	if state.revision!=revision or not available(session.player.position,session.room.section_at(session.player.position)): return false
	var next:=state.action_candidate(action_id,session.room.room_id,section_id) if room_action else state.candidate()
	if next.is_empty(): return false
	var stream:="chest:%s/%s"%[session.room.room_id,action_id]
	var mouth: Vector2=position+chest_sprite.coin_mouth()
	var units:=WorldCoinDrops.create_units(stream,amount,mouth,session.player.position,session.room.room_id)
	next=session.services.drop_candidate(next,issue_id,units)
	if next.is_empty() or not state.commit_grants(next,revision,WorldGrantResult.action_items(action)): return false
	chest_sprite.play_open()
	GameAudio.cue(self,&"chest_reveal")
	return true

func _process(_delta: float) -> void:
	if prompt==null: return
	prompt.visible=available(session.player.position,session.room.section_at(session.player.position))
	if prompt.visible: prompt.text=session.controller.router.interact_prompt("打开宝箱")

func _draw() -> void:
	pass

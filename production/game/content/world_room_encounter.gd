class_name WorldRoomEncounter
extends Node2D
## The authored formation supplies combatants and the victory site. The locked
## encounter supplies the eligibility, permanent flag and one-time purse.

const NONCOMBATANTS := ["enemy.chime_target", "enemy.shell_beetle"]
const Arena = preload("res://game/content/world_encounter_arena.gd")

var boss: WorldNativeBoss
var boss_spec: Dictionary
var victory_retry := 0.0
var arena: Arena
var session: OrdinaryRoomSession
var encounter: Dictionary
var waves: Array
var placements: Dictionary = {}
var start_offset := Vector2.ZERO
var awaiting_challenge := false
var eligibility := {}
var next_wave := 0
var active_wave: Array = []
var hint := Label.new()

static func check_sites(document: Dictionary, catalog: WorldContentCatalog) -> String:
	var sites: Dictionary = document.get("sites", {})
	var assigned := {}
	var gates := {}
	for key: String in sites:
		var found := catalog.lookup("encounters",key)
		if not found.ok and not key.begins_with("enc_") and not (sites[key] is Dictionary and sites[key].has("waves")): continue
		if not found.ok or found.row.room != document.room_id: return "encounter_room_mismatch:" + key
		var site: Variant = sites[key]
		if not site is Dictionary or not WorldRoomValidation.vector(site.get("at")):
			return "invalid_encounter_site:" + key
		if site.has("start_at") and not WorldRoomValidation.vector(site.start_at): return "invalid_encounter_start:" + key
		if site.has("arena"):
			var error := Arena.check(site,document.entities,gates)
			if not error.is_empty(): return error
		if site.has("boss"):
			var error := WorldNativeBoss.check_site(site,found.row,document)
			if not error.is_empty(): return error + ":" + key
			continue
		var groups: Variant = site.get("waves")
		if not groups is Array or groups.is_empty(): return "encounter_waves_required:" + key
		for group: Variant in groups:
			if not group is Array or group.is_empty(): return "encounter_empty_wave:" + key
			for member: Variant in group:
				if not member is String or assigned.has(member): return "encounter_member_invalid:" + key
				var entity: Dictionary = document.entities.get(member,{})
				if not str(entity.get("definition_id","")).begins_with("enemy.") or entity.definition_id in NONCOMBATANTS: return "encounter_enemy_required:" + str(member)
				assigned[member] = key
		var exclusive: Variant = site.get("victory_only",[])
		if not exclusive is Array: return "encounter_purse_invalid:" + key
		for id: Variant in exclusive:
			if not id is String or assigned.get(id,"") != key or document.get("content_bindings",{}).get("enemy_instances",{}).has(id):
				return "encounter_purse_member_invalid:" + str(id)
	return ""

func configure(owner_session: OrdinaryRoomSession, row: Dictionary, site: Dictionary) -> void:
	session = owner_session
	encounter = row
	var required: Array = row.get("requires",[]).duplicate()
	for ability: String in row.get("minimum_abilities",[]):
		if ability not in required: required.append(ability)
	eligibility = {"requires":required,"excludes":row.get("excludes",[])}
	waves = site.get("waves",[])
	boss_spec = site.get("boss",{})
	position = FixedWorldProvider.point(site.at)
	start_offset = FixedWorldProvider.point(site.get("start_at",site.at)) - position
	awaiting_challenge = row.kind == "optional_boss" or site.has("start_at")
	for group: Array in waves:
		for id: String in group: placements[id] = {}
	var ordinary: Array[Dictionary] = []
	for placement: Dictionary in session.room.enemy_placements:
		if placements.has(placement.id): placements[placement.id] = placement
		else: ordinary.append(placement)
	session.room.enemy_placements = ordinary
	session.room.add_child(self)
	hint.position = Vector2(-125,-68)
	hint.size.x = 250
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_override("font",EquipmentMenu.UI_FONT)
	hint.add_theme_constant_override("outline_size",4)
	add_child(hint)
	hint.hide()

func bind_arena(site: Dictionary) -> void:
	if not site.has("arena"): return
	arena = Arena.new()
	session.room.add_child(arena)
	arena.bind(site.arena,session.room.element_runtime,session.state.has(encounter.completion_flag))
	if not boss_spec.is_empty():
		arena.bind_screen(FixedWorldProvider.rect(boss_spec.bounds))
	if not boss_spec.is_empty() and not session.state.has(encounter.completion_flag):
		boss = WorldNativeBoss.new()
		session.room.add_child(boss)
		boss.stage(session,boss_spec,encounter.id)

func _physics_process(delta: float) -> void:
	if not session.lifetime.active or not session.controller.active:
		hint.hide()
		return
	if session.state.has(encounter.completion_flag):
		if arena != null: arena.release()
		hint.hide()
		set_physics_process(false)
		return
	if not session.content_catalog.condition_match(eligibility,session.state.value.flags,session.state.value.services.equipped).matches: return
	if awaiting_challenge:
		hint.position = start_offset + Vector2(-125,-68)
		hint.text = session.controller.router.interact_prompt("发起挑战")
		hint.visible = session.player.position.distance_to(position + start_offset) <= 60.0
		return
	hint.hide()
	if arena != null:
		var warning_in_progress := arena.started
		if not arena.entered(session):
			if warning_in_progress and not arena.started and encounter.kind == "optional_boss":
				awaiting_challenge = true
			return
	if not boss_spec.is_empty():
		boss.engage()
		if not boss.defeated(): return
	for id: String in active_wave:
		if not session.room.enemies[id].health.terminal: return
	if not session.pending_defeats.is_empty(): return
	if next_wave < waves.size():
		if arena != null and not arena.wave_ready(delta,waves[next_wave],placements): return
		active_wave = waves[next_wave]
		next_wave += 1
		for id: String in active_wave:
			var saved: Dictionary = session.state.value.enemies.get(id,{}) if arena == null else {}
			var safe_entry := session.player.position if arena == null else session.recovery.entry_point
			var actor := session.room.spawn_enemy(placements[id],session.controller,session.policy,session.lifetime,saved,safe_entry)
			actor.defeated.connect(session._defeated.bind(id))
		return
	# The locked P22 callback settles its zero-coin victory as the wreck
	# finishes. Keep the doors closed if the save fails, then retry.
	if boss_spec.get("id") == "windkeeper":
		victory_retry = maxf(0.0,victory_retry-delta)
		if victory_retry==0.0 and not session.controller.has_pending_damage():
			if _commit_victory(): arena.release()
			else: victory_retry=1.0
		return
	if arena != null: arena.release()
	hint.position = Vector2(-125,-68)
	hint.text = session.controller.router.interact_prompt("确认胜利")
	hint.visible = session.player.position.distance_to(position) <= 60.0

## Sealed arenas enter combat at the first warning and leave it on physical release.
func battle_active() -> bool:
	var fighting := next_wave > 0 if arena == null else arena.started and not arena.cleared
	return fighting and session.lifetime.active and not session.controller.actor_resources.health.terminal and not session.state.has(encounter.completion_flag)

func confirm() -> bool:
	if session.state.has(encounter.completion_flag): return false
	if awaiting_challenge:
		if session.player.position.distance_to(position + start_offset) > 60.0 or not session.player.is_on_floor(): return false
		if not session.lifetime.active or not session.controller.active or session.controller.has_pending_damage(): return false
		if not session.content_catalog.condition_match(eligibility,session.state.value.flags,session.state.value.services.equipped).matches: return false
		awaiting_challenge = false
		hint.hide()
		return true
	if arena != null and not arena.cleared: return false
	if not boss_spec.is_empty() and (boss == null or not boss.defeated()): return false
	if session.player.position.distance_to(position) > 60.0: return false
	if next_wave != waves.size() or not session.pending_defeats.is_empty() or session.controller.has_pending_damage(): return false
	if not session.lifetime.active or not session.controller.active or not session.player.is_on_floor(): return false
	if not session.content_catalog.condition_match(eligibility,session.state.value.flags,session.state.value.services.equipped).matches: return false
	for id: String in placements:
		if not session.room.enemies.has(id) or not session.room.enemies[id].health.terminal: return false
	_commit_victory()
	return true

func _commit_victory() -> bool:
	var candidate := session.state.candidate()
	var flag: String = encounter.completion_flag
	candidate.flags.append(flag)
	candidate.receipts[flag] = {"source":flag,"source_hash":MetaSaveService.canonical_json(encounter).sha256_text(),"revision":session.state.revision+1}
	var coins := int(encounter.coin_reward)
	if coins>0:
		candidate = session.services.earned_candidate(candidate,encounter.id,coins)
	if session.state.commit(candidate,session.state.revision):
		GameAudio.cue(session.player,&"coin" if coins>0 else &"confirm")
		if coins>0: session.player.get_node("PlayerFeedback").reward_received(session.player.global_position,false)
		hint.hide()
		return true
	return false

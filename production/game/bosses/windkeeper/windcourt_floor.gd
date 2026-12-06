extends Node2D
## The native guardian grows the thorn bed only after it lands on its first perch.
## Terrain-return keeps the most recently reached real perch inside the closed arena.
var boss: WindkeeperPressureEncounter
var session: OrdinaryRoomSession
var encounter: WorldRoomEncounter
var contact: DemoContactEmitter
var art: WorldSpikeArt
var growth := 0.0
var age := 0.0
var growing := false
var last_perch := Vector2.INF
var band: Rect2

func bind(native_boss: WindkeeperPressureEncounter, room: OrdinaryRoomSession, bounds: Rect2) -> void:
	boss = native_boss
	session = room
	for fight: WorldRoomEncounter in session.encounters:
		if fight.encounter.id == "enc_P22": encounter = fight
	var cfg := boss.definition as WindkeeperPressureDefinition
	band = Rect2(bounds.position.x,bounds.end.y-cfg.thorn_height,bounds.size.x,cfg.thorn_height)
	contact = DemoContactEmitter.environment_rect(band,session.policy,session.controller,&"windcourt_floor",true)
	contact.top_level = true
	contact.enabled = false
	add_child(contact)
	art = WorldSpikeArt.new()
	art.top_level = true
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.z_index = 2
	art.hosts = [Rect2(bounds.position.x,bounds.end.y,bounds.size.x,48)]
	art.bands = [{"rect":band,"face":"up","atlas":WorldSpikeArt.atlas_for(session.room, band, "up")}]
	art.hide()
	add_child(art)
	boss.phase_changed.connect(_phase)
	boss.defeated.connect(_disable)

func _phase(stage: int) -> void:
	if stage != 3 or growing or not boss.thorns_ready(): return
	growing = true
	if not last_perch.is_finite():
		for point: Vector2 in boss.reward_stands:
			if not last_perch.is_finite() or absf(point.x-session.player.position.x) < absf(last_perch.x-session.player.position.x): last_perch=point
	if encounter != null: encounter.arena.landing = last_perch
	GameAudio.cue(session,&"warning")

func _disable(_boss: BossEncounter) -> void:
	growing = false
	contact.enabled = false
	session.room.hazards.erase(band)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(boss): return
	if not session.lifetime.active or session.controller.actor_resources.health.terminal:
		_disable(boss)
		art.hide()
		return
	for i: int in boss.reward_stands.size():
		var slab := boss._support_rects[i]
		var feet := session.player.position + Vector2(0,18)
		if session.player.is_on_floor() and absf(feet.y-slab.position.y)<2 and feet.x>=slab.position.x+12 and feet.x<=slab.end.x-12:
			last_perch = boss.reward_stands[i]
			if growing and encounter != null: encounter.arena.landing = last_perch
			break
	var cfg := boss.definition as WindkeeperPressureDefinition
	if growing:
		age += delta
		growth = lerpf(.35,1.0,clampf((age-cfg.thorn_warning_seconds)/cfg.thorn_growth_seconds,0,1))
		if growth >= 1.0 and not contact.enabled:
			contact.enabled = true
			session.room.hazards.append(band)
	else:
		growth = move_toward(growth,0,delta/cfg.thorn_growth_seconds)
	art.visible = growth > 0
	art.global_position = Vector2(0,(1.0-growth)*cfg.thorn_height)

func _exit_tree() -> void:
	if is_instance_valid(session) and is_instance_valid(session.room): session.room.hazards.erase(band)

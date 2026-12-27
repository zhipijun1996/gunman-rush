extends Node
## Sample the same controller, ledger and encounter as the live HUD.
const Host = preload("host.gd")
var host: Host
var folder := ""
var step := 1
var first := 0
var written := -1

func setup(world: Host, options: Dictionary) -> void:
	host = world
	folder = options.get("frames","")
	first = options.get("from",0)
	step = maxi(1,int(options.get("step",2)))
	if folder:
		RenderingServer.frame_post_draw.connect(_record)
	RenderingServer.render_loop_enabled = options.visible

func _process(_delta: float) -> void:
	if folder: RenderingServer.render_loop_enabled = host.tick >= first and host.tick % step == 0

func _record() -> void:
	var tick: int = host.tick
	if tick < first or tick == written or tick % step: return
	var path := folder+"/%05d.jpg"%(tick/step)
	if get_viewport().get_texture().get_image().save_jpg(path,.96) != OK:
		push_error("Cannot save frame "+path)
		get_tree().quit(1)
	written = tick

func observe(replay) -> bool:
	var s := host.active
	var p := s.player
	var c := s.controller
	var center := s.camera.get_screen_center_position()
	var row := {"view":"geometry" if host.geometry else "formal","t":host.tick,"room":s.room.room_id,"x":p.position.x,"y":p.position.y,
		"vx":p.velocity.x,"vy":p.velocity.y,"floor":p.is_on_floor(),
		"hp":c.actor_resources.health.current,"energy":c.actor_resources.stamina.current,
		"ammo":c.action_resources.shot_charges,"cd":c.shoot_ability.cooldown_remaining,
		"coins":s.services.ledger().gold,"cx":center.x,"cy":center.y,"zoom":s.camera.zoom.x,
		"events":host.events,"crossing":host.crossing,"enemies":[],"revision":s.state.revision}
	for actors: Dictionary in [s.room.enemies,s.room.creatures]:
		for id in actors:
			var actor: EnemyActor = actors[id]
			row.enemies.append({"uid":id,"x":actor.motor.position.x,"y":actor.motor.position.y,
				"hp":actor.health.current,"state":str(actor.attack_behavior.state) if actor.attack_behavior else "idle"})
	if s.room.room_id == "P06":
		var room := s.get_node("Plains06")
		row.bells = [room.mechanism.bells.L.state,room.mechanism.bells.R.state]
		row.bridge = room.mechanism.bridge_state
		row.ferry = room.ferry.phase
		row.deck = room.ferry.deck.position.y
	elif s.room.room_id == "P07":
		var fight := s.encounters[0]
		row.wave = fight.next_wave
		row.warning = fight.arena.warning_points.size()
		row.sealed = fight.arena.sealed
		row.cleared = fight.arena.cleared
		var carriers := s.get_node("Carrier7")
		row.lifts = [carriers.left.sink,carriers.center.sink,carriers.right.sink]
	else:
		row.gun = s.state.has("gun")
		row.gear = s.state.value.gear_ids.carried.duplicate()
		row.wind_y = p.wind_velocity.y
		row.entry = s.state.value.entry
		if Host.RETURN_ROOMS.has(s.room.room_id) or (s.room.room_id == "P03" and row.entry == "d017"):
			row.W = c.traversal.wall_enabled
			row.D = c.traversal.double_enabled
			row.state = str(c.traversal.state)
			row.wall = c.traversal.state == &"wall_attach"
			row.exit = host.boundary_edge
			row.active = c.active
			row.error = host.last_error
		if s.room.room_id in ["P10","P12","Z01"]:
			row.W = c.traversal.wall_enabled
			row.D = c.traversal.double_enabled
			row.state = str(c.traversal.state)
			row.wall = c.traversal.state == &"wall_attach"
			row.jumps = c.jump_ability.used_jumps
			row.exit = host.boundary_edge
			if s.room.room_id == "P10":
				var rig := s.get_node("P10Rig")
				var anchor := c.traversal.hook_target as GrappleAnchor
				row.active = c.active
				row.error = host.last_error
				row.H = c.traversal.hook_enabled
				row.Q = s.recoil_guard.owned
				row.guard = s.recoil_guard.is_protecting()
				# Traversal retains its previous target during release and recast.
				var connected := c.traversal.state in [&"hook_pull",&"hook_hang"]
				row.hook = anchor.element_id if connected and is_instance_valid(anchor) else ""
				row.tip = [c.traversal.hook_tip.x,c.traversal.hook_tip.y]
				row.d = rig.d
				row.upper = [rig.upper.x,rig.upper.y]
				row.lower = [rig.lower.x,rig.lower.y]
				row.claimed = rig.claimed
			else:
				row.reward = s.state.value.receipts.has(Host.Visit.Parts.CROWN)
				row.equipment99 = s.services.ledger().owned.get("99",0)
			if s.room.room_id == "P12":
				var swing: WorldElementGear = s.room.element_runtime.nodes.pendulum
				var center_xy := swing.hazard.wheel.global_position
				row.pendulum = [center_xy.x,center_xy.y]
				row.volley_cues = s.room.get_node("ClockVolley").points.size()
		for key in ["extra_trace","detail_trace"]:
			if s.room.has_meta(key): row[key] = s.room.get_meta(key).duplicate(true)
	if Host.TIDE_VIEWS.has(s.room.room_id): _tide(s,row)
	if s.room.room_id == "P22": _crest(s,row)
	if s.room.room_id in ["P08","P09"]: _wicket(s,row)
	if s.room.room_id == "P09": _approach(s,row)
	replay.trace.append(row)
	host.events = []
	return replay.segment == replay.commands.size()-1 and replay.remaining == 0

func _crest(s: OrdinaryRoomSession, row: Dictionary) -> void:
	var fight := s.encounters[0]
	var receipts: Dictionary = s.state.value.receipts
	row.H = s.controller.traversal.hook_enabled
	row.active = s.controller.active
	row.error = host.last_error
	row.rest = s.state.value.rest.point
	row.challenge = fight.awaiting_challenge
	row.challenge_hint = fight.hint.visible
	row.warning = fight.arena.drop_warning
	row.sealed = fight.arena.screen_seal.collision_layer != 0
	row.thorns = not s.room.hazards.is_empty()
	row.cleared = fight.arena.cleared
	row.confirmed = s.state.has("encounter_P22_clear")
	row.income = receipts.has("income:enc_P22")
	row.award = s.acquisition.active
	row.claimed = receipts.has("wr20_equipment_B28")
	row.equipped = s.services.active("B28")
	if fight.boss:
		var boss := fight.boss.encounter as WindkeeperPressureEncounter
		row.boss = {"mode":boss.mode,"phase":boss.stage_phase,"hp":boss.health.current,
			"x":boss.motor.position.x,"y":boss.motor.position.y,"hits":boss._accepted_hits,
			"active":boss.active,"lock":[boss.locked_target.x,boss.locked_target.y],
			"thorn_warning":boss.thorns_ready(),"defeated":fight.boss.defeated()}

func _tide(s: OrdinaryRoomSession, row: Dictionary) -> void:
	var receipts: Dictionary = s.state.value.receipts
	var shot := s.controller.shoot_ability
	var runtime := shot.behavior()
	row.confirmed = s.state.has("encounter_P21_clear")
	row.income = receipts.has("income:enc_P21")
	row.pulse = runtime.intro_pulse_owned
	row.claimed = receipts.has("intro_active_skill") and receipts.has("wr_P18_intro_skill")
	row.active = s.controller.active
	row.award = s.acquisition.active
	row.error = host.last_error
	row.fired = row.events.count("shot")
	if s.room.room_id == "P21":
		var fight := s.encounters[0]
		row.warning = fight.arena.drop_warning
		row.sealed = fight.arena.screen_seal.collision_layer != 0
		row.cleared = fight.arena.cleared
		row.confirm_hint = fight.hint.visible
		var rig := s.get_node_or_null("YardRig")
		if rig:
			row.platforms = 0
			for deck: StaticBody2D in rig.decks:
				if deck.collision_layer != 0: row.platforms += 1
		if fight.boss:
			var boss := fight.boss.encounter as BellstriderEncounter
			var core := boss.motor.to_global(boss.core_offset())
			row.boss = {"mode":boss.mode,"phase":boss.stage_phase,"hp":boss.health.current,
				"hits":boss._accepted_hits,"lock":[boss.locked_point.x,boss.locked_point.y],
				"x":boss.motor.position.x,"y":boss.motor.position.y,"core":[core.x,core.y],
				"vulnerable":boss.accepts_combat_damage(),"defeated":fight.boss.defeated()}
		return
	var hopper: EnemyActor = s.room.enemies.get("hopper_workshop")
	if hopper:
		var reaction := hopper.attack_behavior
		row.hopper = {"hp":hopper.health.current,"state":reaction.state,
			"armored":not hopper.health.terminal and reaction.state != &"attack",
			"blocked":reaction.get("blocked_hits").size(),"pulse_hit_id":host.tide_view.get("pulse_hit_id")}
	var hoist := s.room.element_runtime.nodes.tuning_hoist as WorldMovingPlatform
	row.hoist = hoist.motion_running
	row.deck = [hoist.position.x,hoist.position.y]
	row.charging = runtime.phase == &"intro_pulse"
	row.skill_cd = runtime.skill_cooldown
	row.waves = []
	for projectile in shot.get_projectiles():
		if projectile.tide_wave == null: continue
		var front := projectile.tide_wave.front
		row.waves.append({"id":projectile.shot_id,"x":projectile.global_position.x,
			"y":projectile.global_position.y,"dx":projectile.direction.x,"dy":projectile.direction.y,
			"width":front[0].distance_to(front[-1]) if not front.is_empty() else 0.0})

func _wicket(s: OrdinaryRoomSession, row: Dictionary) -> void:
	const FLAG := "town_east_wicket_open"
	row.wicket = s.state.has(FLAG)
	row.wicket_receipt = s.state.value.receipts.get(FLAG,{}).get("revision",0)
	row.active = s.controller.active
	row.error = host.last_error
	var latch := s.room.get_node_or_null("Latch_d008")
	if latch:
		row.lift = latch.travel
		row.blocked = latch.wall.collision_layer != 0
		row.failed = latch.failed

func _approach(s: OrdinaryRoomSession, row: Dictionary) -> void:
	row.exit = host.boundary_edge
	row.pulse = s.controller.shoot_ability.behavior().intro_pulse_owned
	var receipts: Dictionary = s.state.value.receipts
	row.claimed = receipts.has("intro_active_skill") and receipts.has("wr_P18_intro_skill")
	var nodes := s.room.element_runtime.nodes
	var drive: WorldOrbitDrive = nodes["wheel/drive"]
	row.wheel = drive.motion_clock
	row.carrier = ""
	row.boards = []
	for board: WorldCarrierSurface in drive.carriers:
		row.boards.append([board.position.x,board.position.y])
		if board.carries_player(): row.carrier = board.element_id
	var plate: WorldPressurePlate = nodes.plate
	row.plate = plate.committed_outputs().occupied
	var feed := s.get_node("Feed")
	row.feed = feed.elapsed
	row.bale = [feed.center.x,feed.center.y]
	row.arrived = feed.arrived
	row.support = s.room.get_node("Bale").collision_layer != 0

extends RefCounted
## Only the unsaved, attempt-local branch of OrdinaryRoomSession._activate.
## WorldElementRuntime owns signal validation, proposals and atomic acceptance.
static func submit(id: String, runtime: WorldElementRuntime) -> bool:
	var changes := runtime.proposal(id)
	if changes.is_empty(): return false
	for uid: String in changes:
		if runtime.nodes[uid].state_scope != "attempt": return false
	runtime.accept(id,changes)
	return true

static func after_bind(lab: FixedWorldRoom, ctrl: PlayerController, runtime: WorldElementRuntime) -> void:
	# A ProjectileDrag is a registered field, not a stateful element.
	var fields := ProjectileField.fields_for(ctrl)
	var domain := ProjectileField.domain_for(lab)
	for node: Node in runtime.nodes.values():
		if node is ExplosiveContainer and (not domain is OrdinaryRoomSession or domain.room != lab or lab.element_runtime != runtime):
			push_error("ExplosiveContainer requires the session's own room runtime for blast chaining")
	var mist: Array[ProjectileDrag] = []
	for field: ProjectileField in fields:
		if field is ProjectileDrag and lab.is_ancestor_of(field): mist.append(field)
	lab.set_meta("wire_mist",mist)

static func observe(runtime: WorldElementRuntime, out: Dictionary, lab: FixedWorldRoom) -> void:
	for uid: String in runtime.nodes:
		var part: Node = runtime.nodes[uid]
		if part is WorldPushCrate:
			var p: Vector2 = part.body.global_position
			out[uid] = {"x":p.x,"y":p.y,"grounded":part.grounded,"fall_speed":part.fall_speed}
		elif part is WorldPressurePlate or part is ExplosiveContainer:
			out[uid] = part.element_state()
		elif part is WorldRetractingSpikes:
			out[uid] = {"phase":part.phase,"extension":part.extension(),"target":part.target,"running":part.running}
		elif part is WorldSoundLure:
			var investigating := {}
			for key: String in lab.enemies:
				var actor: EnemyActor = lab.enemies[key]
				if actor.investigation_owner == part:
					investigating[key] = {"goal_x":actor.investigation_goal.x,"left":actor.investigation_left}
			out[uid] = part.element_state()
			out[uid].investigating = investigating
			out[uid].hits = part.packets.size()
	var mist: Array = lab.get_meta("wire_mist",[])
	if mist.is_empty(): return
	# Observe actual positions even before entry and after exit. Do not infer
	# flight from the configured multiplier or modify the native integration.
	var rounds := []
	for faction: String in ["player","enemy"]:
		for shot: Node2D in lab.get_tree().get_nodes_in_group("ordinary_flight_"+faction):
			if shot.is_queued_for_deletion() or not lab.is_ancestor_of(shot): continue
			var p := shot.global_position
			rounds.append({"faction":faction,"x":p.x,"y":p.y})
	for field: ProjectileDrag in mist:
		var uid := str(field.get_meta("uid",field.name))
		out[uid] = {"rounds":rounds}

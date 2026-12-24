extends RefCounted
## Convert the compact rehearsal JSON to registered room rows. The player,
## collision, projectile callbacks, movement and proposals use production code.
const Wire = preload("res://study/wire.gd")
const SUPPORTED = [
	"hazard.periodic_emitter", "zone.environment", "hazard.spikes", "hazard.retracting_spikes",
	"traversal.launcher", "traversal.rising_bubble", "platform.windchime_dandelion",
	"platform.shot_rail", "surface.motion", "switch.pressure", "terrain.push_crate",
	"hazard.explosive_container", "zone.projectile_drag", "interaction.sound_lure"
]

static func install(lab:FixedWorldRoom, ctrl:PlayerController, policy:FrameDamagePolicy, devices:Array) -> String:
	var rows := {}
	for index in devices.size():
		var device: Dictionary = devices[index]
		var id: String = device.id
		var uid: String = device.get("uid","device_%d" % index)
		if id not in SUPPORTED: return "Unsupported device: "+id
		if rows.has(uid) or uid.is_empty(): return "Invalid device uid: "+uid
		var at := Vector2(device.get("x",0),device.get("y",0))
		var created := WorldElementCatalog.instantiate_definition(id,uid,at,lab.region_id)
		if created.has("error"): return created.error
		var row: Dictionary = created.entities[uid]
		var params: Dictionary = row.properties
		var supplied: Dictionary = device.get("params",{})
		if id=="zone.environment": params.mode="wind"
		if params.has("bounds") and not supplied.has("bounds"):
			params.bounds[2]=supplied.get("w",params.bounds[2])
			params.bounds[3]=supplied.get("h",params.bounds[3])
		for key in supplied:
			if key in ["w","h"]: continue
			if key in ["id","element_id"] or not params.has(key): return "Unknown "+id+" parameter "+key
			params[key]=supplied[key]
		rows[uid]=row
	var doc := {"room_id":lab.room_id,"entities":rows,"root":{"properties":{"region_id":lab.region_id}}}
	var error := WorldRoomDocument.value_error(doc)
	if error: return error
	var order: Array[String] = []
	error=WorldElementCatalog.document_error(doc,order)
	if error: return error
	lab.set_meta("mechanism_control_order",order)
	lab.set_meta("editor_element_rows",rows)
	for uid: String in rows:
		var row: Dictionary = rows[uid]
		var params: Dictionary = row.properties
		if row.definition_id in ["hazard.spikes","hazard.retracting_spikes"] and not lab.has_node("TerrainComposer"):
			var composer := TerrainComposer.new()
			composer.name="TerrainComposer"
			lab.terrain_material="windchime_plains"
			lab.add_child(composer)
		if row.definition_id=="hazard.spikes":
			lab.spike_strips.append(params)
			lab.add_child(DemoContactEmitter.environment_rect(FixedWorldProvider.rect(params.bounds),policy,ctrl,StringName("lab:spikes:"+uid),true))
			continue
		if row.definition_id=="zone.environment":
			var zone := WorldEnvironmentZone.new()
			zone.services=lab.services
			zone.controller=ctrl
			zone.policy=policy
			zone.lifetime=policy.lifetime
			zone.z_index=-1
			for key: String in params:
				if key!="id": zone.set(key,WorldRoomDocument.decode(zone.get(key),params[key]))
			lab.add_child(zone)
			continue
		var part: Node = load(WorldElementCatalog.component_path(row.component)).new()
		part.name=row.node_name
		part.set_meta("editor_entity_id",uid)
		part.set_meta("uid",uid)
		part.set_meta("definition_id",row.definition_id)
		error=WorldRoomDocument.assign_properties(part,params)
		if error:
			part.free()
			return uid+":"+error
		lab.add_child(part)
		if part.has_method("element_bind"): lab.mechanisms[uid]=part
	if not lab.spike_strips.is_empty():
		var art=WorldSpikeArt.new()
		art.setup(lab)
		lab.add_child(art)
	lab.install_mechanisms(ctrl,policy.lifetime,{},Wire.submit.bind(lab.element_runtime))
	Wire.after_bind(lab,ctrl,lab.element_runtime)
	return ""

static func observe(lab: FixedWorldRoom) -> Dictionary:
	var runtime := lab.element_runtime
	var out := {}
	for uid: String in runtime.nodes:
		var node: Node = runtime.nodes[uid]
		if node is WorldCarrierSurface:
			var info: Dictionary = node.element_state()
			info.merge({"x":node.position.x,"y":node.position.y,"loaded":node.carries_player()})
			if node is WorldShotRail:
				info["hits"]=node.hit_packets.size()
				info["flash"]=node.flash_left
			out[uid]=info
	Wire.observe(runtime,out,lab)
	return out

extends RefCounted
## Each record identifies the released layouts that can share a safe relocation,
## the verified destination layout, and the identities retained on that terrain.
# All "to" values identify audited physical layouts in the same reference bundle.
# Changing a content release alone does not change these relocation decisions.
const LAYOUT_BUNDLE := "e5bf1b51389363e261d8f8e7e7c30055c9c4360972996a334627b975c3b9bab8"
const TARGET_BUNDLE := "f43e657f986dd16743714b2d1274ed2aef42fe859c8bd78f186c46b2362eefe0"

# Audited source layouts that retain actor identities, chests and progression.
# Each release can have multiple published layouts in the same save slot.
const SAME_TERRAIN := {
	"P01":{
		"to":"959cb778b05367520b783cacf1365d1d43f20c933db13b694cfca8feddd3ccef",
		29:["824587dd0133c6a40522f2e5294c0654e11b73d374892cf3e8bf91fa78307deb"],
		34:["381612a0d6ecf95145bf6a15602eb187e8d41a141d5fa32822325fd09d5003be"],
		37:["ce4465ed5a3892ce40051893c4b34c9affbe6d9a080f82e5a99696e2cd52b365","b8efdc900b323743626c26b8cad2fc3a1615cdfd92c7c1db686531a39e780ad4"]
	},
	"P03":{
		"to":"92a3852ace7316a0d42cc437aab294f076bce3fc3a0f506730bbaf88959300a2",
		29:["fda82b5a83f9216bf84c2cd90d7e3e68e86c78603cd0db0e5cc8acc71fa5ed4e"],
		34:["5ae5f205991943c2a61069d6b7798fbe732bd6668f5fec6540ce2247955ef6e5"],
		37:["0d69a4fe02606520baa06f497d724995063175979c944f5daa75ecf0eab6be6a","ab56bca830ba861345ce9aac23043aecf70c1b40d302cb873f66bbf5cdf5d5dd"],
		38:["f5f05414a564f284e4bb8f81f59ba4144e4f107dfaf85d78c0b3cf46c50b231f"],
		41:["b77d9acd78c2352811405fc98fc9fdce2876c5dd31e16a540af1a87acc017c7e"]
	},
	"P04":{
		"to":"1d34089452aa4e2abd316b3cbd2cd48fbf2d19007ad05f9ff016b26eeedd9011",
		34:["5e5925f1e1511d517ba2334995c45270a42a387645dcba248e36a7d2c8e71106"],
		37:["7fe361f1dce47211c3102da9c93145d39bb218267d4123c34e1a7696c8beaa0a"],
		38:["608bafdee20023f6b5cfa8b5d7aac54a3294d1d4895139dda7d07b3acdef073f"],
		41:["8d64c370c7b375beabff544cc497c65ee988cb9c2b42e8e2355603f0af316917"]
	},
	"P06":{
		"to":"a5867900e376bf0c48ea1649ce6fd3c64bc7b6ee9e35b37f225037fb11390152",
		38:["57dd7293785be4428eb7f92526975fee58bcd4473e212f6364284a20c9f37e03"],
		41:["a8295eb44e0232bce6b4cad21faa0db649226007c5ee8b1b2aba9ed3405d596e","7b32af79508d58c0cae13e66edb23bf51f1ea669ba18f119b299d36167ee4c78"]
	},
	"P10":{
		"to":"eeec4815fdf4d8886a1531b691cc823935bc90045ee6c349e69d5f3e2273eb5b",
		41:["0721c1743b693b150139f63e8fefaab89326752d9c37279cb174424d74a13a48"]
	},
	"P16":{
		"to":"6f1064dcaf5720135471e6b28e48105a76ccb46f74b86fb4a853395595036ead",
		37:["e6f51f99635ad0f153ddb19a0ffb176683e4d2d31b909f3ec0df346840f40346","af6a57ccdb62f68c90580b6eb4bebe27e60aab7dfd89d302a8d657f12692cccf"]
	},
	"P17":{
		"to":"7226542c6b6b1b6b00bebf3f5d740aa8ed6ac1bcee7b641227cacae0aeb556c5",
		37:["7438bacc70b531b09fb52b26901090bb6875436588712d41d0a900f2d78d94d4","ad31202e905c1a0eb7c6062acc6e4551eac19f061560a5c0c171435dee5127f5"]
	}
}
const REVISIONS := {
	"P04":{
		"same_37":"7fe361f1dce47211c3102da9c93145d39bb218267d4123c34e1a7696c8beaa0a",
		"v29_receiver":"a42956f6a3cfb785d4bc95cc3dd36b8e5c26d5d65dc2c7c208f634e42b2f571b",
		"from":[
			"1336b8355bbac100958d565a7650c1160dd0afb2a02fe48be146fbd443784606",
			"56464bb741306693c394b3829d71edc0d075c52cc6e32048f083af7e74cdfca6",
			"5e5925f1e1511d517ba2334995c45270a42a387645dcba248e36a7d2c8e71106"
		],
		"to":SAME_TERRAIN.P04.to,
		"arrival":"d003",
		"untagged_visits":true,
		"enemies":{"road_grub":"enemy.patrol", "bridge_scout":"enemy.charger"}
	},
	"P05":{
		"from":["d75d8b621eadd1ee94894524eecebbfa618ba581e8fe682d4be51b67e99269f9"],
		"native_from":["01570cc5dcbe8151b6dc84d37557b5b515a7e2d62f7785cb9f46d78eb36b02c5"],
		"prior_local":["1f0e2e3f709f7630600760600b788b6d076959a042611714ad57c4066c39eaea",
			"b7289d79d535655ef11bc5d727b5b891e8ed3afb03da9d2ee81a1b1d31e0330b"],
		"to":"5c27cff052d204d24ed09b53eefbc5cceb7dc6913cd781be319712c790555d5b",
		"arrival":"d004",
		"untagged_visits":true,
		"enemies":{"ditch_patrol":"enemy.patrol"}
	},
	"P06":{
		"from":[],
		"prior_local":["b1732874a2cbfd394c0a553331f767dd503bca348bf84b51f33cd7675f31e496",
			"902720ccd23e336b7dba2159b470ab4e57aeb08cc6cad88776bb8310d0786a2b"],
		"to":SAME_TERRAIN.P06.to,
		"arrival":"d005",
		"untagged_visits":false,
		"enemies":{}
	},
	"P16":{
		"same_37":"af6a57ccdb62f68c90580b6eb4bebe27e60aab7dfd89d302a8d657f12692cccf",
		"v29_receiver":"93076b47040ac8a1b1b6aef8c686e18b91f9b0844a04ff1eeb79434e7adce701",
		"from":["c904ab34b06e39fe0a7812ed890466e15fc6d180e5251fb90644cd80d011e85a"],
		"to":"6f1064dcaf5720135471e6b28e48105a76ccb46f74b86fb4a853395595036ead",
		"arrival":"d009",
		"untagged_visits":true,
		"enemies":{}
	},
	"P17":{
		"same_37":"ad31202e905c1a0eb7c6062acc6e4551eac19f061560a5c0c171435dee5127f5",
		"from":["61ea41eb01d2033898c7330aae328f6a6be913b4cc3a3a16d6302eef4a157c14"],
		"to":"7226542c6b6b1b6b00bebf3f5d740aa8ed6ac1bcee7b641227cacae0aeb556c5",
		"arrival":"d010",
		"untagged_visits":true,
		"enemies":{}
	},
	"P19":{
		"same_37":"24ac8be9018ab8cfb1d1841608d4c8d698c5c0e0fc6c5bc8920ba043149f8b13",
		"v29_receiver":"525e53314a771de7f7e67ac43e19825dd0d428b8cc36dfe586d6c1f80ac2c909",
		"from":["852f8168d2a27f231dd2b29efbac54efca6a4a76264abc43811496708ee51bfb"],
		"native_from":[
			"b24a3d3f5ade8b6f9b146c997c9f39dd993f0fea7b103c6fa4e25b24839da0ad",
			"dfc6123c0dae751519504c88c9ffe45575c99090846f034d73d4ca33b4074f85",
			"4714b2e5d796a9b376c03d06217153432e48ea5ed9ad2a18c9a3b4fea8429397"
		],
		"to":"aed544ca12bbae7503f3256d7c7e3588ef53a7ab876a9e6a1cf84ae8ebebfd6e",
		"arrival":"d330",
		"untagged_visits":true,
		"enemies":{"dry_bank_grub":"enemy.patrol","silt_channel_scout":"enemy.charger"}
	}
}

static func accepts_visit(room_id: String, visit: Dictionary, current: String) -> bool:
	if (REVISIONS.has(room_id) or SAME_TERRAIN.has(room_id)) and visit.has("content_version"):
		return visit.content_version == current
	if room_id in ["P03","P10"]: return visit.is_empty()
	if not REVISIONS.has(room_id): return true
	var change: Dictionary = REVISIONS[room_id]
	return visit.is_empty() or current in change.from

static func restore(saved: Dictionary, document: Dictionary, current: String, catalog: WorldContentCatalog) -> Dictionary:
	if not saved.get("accepted", false) or saved.get("payload", {}).is_empty(): return saved
	if saved.payload.room != document.room_id or catalog.bundle_sha256!=TARGET_BUNDLE: return saved
	saved = saved.duplicate(true)
	var payload: Dictionary = saved.payload
	if not payload.get("visited_states",{}) is Dictionary: return {"accepted":false}
	var visits: Dictionary = payload.get("visited_states",{})
	var earlier_road: bool = payload.content_version in REVISIONS.P04.from
	for id: String in SAME_TERRAIN:
		if not visits.get(id,{}) is Dictionary: return {"accepted":false}
		var layout: Dictionary = SAME_TERRAIN[id]
		var visit: Dictionary = visits.get(id,{})
		var recorded: Array = []
		for release: Variant in layout:
			if release is int: recorded.append_array(layout[release])
		var live: bool = payload.room==id and payload.content_version in recorded
		var signed_visit: bool = visit.get("content_version") in recorded
		var early_ravine: bool = id=="P03" and earlier_road and visits.has(id) and not visit.has("content_version")
		var keep_visit: bool = signed_visit or early_ravine
		if not live and not keep_visit: continue
		var rebuilt := document
		if id!=document.room_id:
			var binding := catalog.room_document(id)
			if not binding.ok: continue
			rebuilt = WorldRoomDocument.read(binding.path)
		if WorldRoomDocument.save_identity(rebuilt,LAYOUT_BUNDLE)!=layout.to: continue
		var dest := WorldRoomDocument.save_identity(rebuilt,catalog.bundle_sha256)
		if live:
			payload.content_version = dest
			saved.envelope_content = dest
		if keep_visit: visit.content_version=dest
		if not rebase_coordinates(payload,rebuilt,live,keep_visit): return {"accepted":false}
	# First establish the active layout so the same load can also migrate other visited rooms.
	var rooms := REVISIONS.keys()
	if rooms.has(document.room_id):
		rooms.erase(document.room_id)
		rooms.push_front(document.room_id)
	for room_id: String in rooms:
		var change: Dictionary = REVISIONS[room_id]
		if change.has("native_from") or change.has("prior_local"):
			change = change.duplicate(true)
			change.from.append_array(change.get("native_from",[]))
			change.from.append_array(change.get("prior_local",[]))
		saved = restore_room(saved, document, current, catalog, room_id, change)
		if not saved.accepted: break
	return saved

# v42 moved the entire inhabited lower ravine and one road patrol. New gate
# spawns come from the document. Only old, identified layouts call this path.
static func rebase_coordinates(data: Dictionary, doc: Dictionary, live: bool, keep_visit: bool) -> bool:
	var id: String = doc.room_id
	if id not in ["P03","P04","P06","P10"]: return true
	# Spatial equipment effects can straddle rebuilt ledges; their clocks,
	# cooldowns and target effects are independent of these temporary visuals.
	if live:
		var field: Dictionary = data.get("services",{}).get("effects",{}).get("field",{})
		for group: String in ["anchors","rounds","winds","rings"]:
			if field.has(group): field[group]=[]
		field.erase("decoy")
	if id=="P06": return true
	if data.rest.room==id:
		var gate: String = data.rest.get("entry","")
		if not doc.exits.has(gate): gate = {"P03":"d002","P04":"d003","P10":"d014"}[id]
		data.rest = {"room":id,"entry":gate,"point":doc.exits[gate].spawn.duplicate()}
	if id=="P10": return true
	var sets: Array = []
	if live: sets.append(data.enemies)
	if keep_visit:
		var visit: Dictionary = data.visited_states[id]
		if not FixedWorldState.valid_enemy_snapshots(visit.get("enemies",{})): return false
		sets.append(visit.get("enemies",{}))
	for actors: Dictionary in sets:
		for actor: String in actors:
			var body: Dictionary = actors[actor]
			if id=="P04" and actor!="road_grub": continue
			if not doc.entities.has(actor): continue
			for key: String in ["position","home","attack_goal","attack_origin"]:
				if id=="P03":
					if key in ["position","home"] or FixedWorldProvider.point(body[key])!=Vector2.ZERO: body[key][1]-=315
				else: body[key]=doc.entities[actor].properties.point.duplicate()
			if body.has("corpse"):
				if id=="P04": body.erase("corpse")
				else:
					body.corpse.position[1]-=315
					if body.corpse.support.kind=="ground": body.corpse.support.rect[1]-=315
					elif body.corpse.support.kind=="ground_polygon": body.corpse.support_anchor[1]-=315
	for unit: Dictionary in data.get("services",{}).get("drops",{}).values():
		if unit.room!=id: continue
		if id=="P03":
			unit.position[1]-=315
			unit.safe[1]-=315
		elif str(unit.source).begins_with("enemy:P04/road_grub:cycle:"):
			var at: Array = doc.entities.road_grub.properties.point
			unit.position=at.duplicate()
			unit.safe=at.duplicate()
			unit.velocity=[0,0]
			unit.settled=false
			unit.returning=false
	return true

static func restore_room(saved: Dictionary, document: Dictionary, current: String, catalog: WorldContentCatalog, room_id: String, change: Dictionary) -> Dictionary:
	var old: Dictionary = saved.payload
	if not old.get("visited_states", {}) is Dictionary: return {"accepted":false}
	var visits: Dictionary = old.get("visited_states", {})
	if not visits.get(room_id, {}) is Dictionary: return {"accepted":false}
	var past: Dictionary = visits.get(room_id, {})
	var in_room: bool = old.room == room_id
	var rebuilt := document
	if in_room:
		if old.content_version not in change.from: return saved
		if not old.entry.is_empty() and not rebuilt.exits.has(old.entry): return saved
	else:
		if old.content_version != current or not visits.has(room_id): return saved
		# Original v34 visits did not record a per-room fingerprint.
		if past.get("content_version", "") not in change.from and (past.has("content_version") or not change.untagged_visits): return saved
		var binding := catalog.room_document(room_id)
		if not binding.ok: return saved
		rebuilt = WorldRoomDocument.read(binding.path)
	if WorldRoomDocument.save_identity(rebuilt, LAYOUT_BUNDLE) != change.to: return saved
	var destination_tag := WorldRoomDocument.save_identity(rebuilt, catalog.bundle_sha256)
	var next := old.duplicate(true)
	var gate_id := str(next.entry) if in_room and not next.entry.is_empty() else str(change.arrival)
	var apron: Array = rebuilt.exits[gate_id].spawn
	if in_room:
		next.entry = gate_id
		next.enemies = defeated_at_new_placements(next.enemies, rebuilt, change.enemies)
		next.mechanisms = {}
		next.content_version = current
		if next.has("services"): EquipmentRuntime.clear_room_effects(next.services.effects)
	if visits.has(room_id):
		if past.has("content_version") and past.content_version not in change.from and past.content_version != destination_tag: return {"accepted":false}
		if not past.get("enemies", {}) is Dictionary: return {"accepted":false}
		next.visited_states[room_id] = {"content_version":destination_tag, "enemies":defeated_at_new_placements(past.get("enemies", {}), rebuilt, change.enemies), "mechanisms":{}}
	if next.rest.room == room_id:
		next.rest = {"room":room_id, "entry":gate_id, "point":apron.duplicate()}
	# Loose coins keep their source, quantity and pickup identity. Their recorded
	# ground and return target belonged to the replaced geometry.
	for drop: Dictionary in next.get("services", {}).get("drops", {}).values():
		if drop.room != room_id: continue
		var point := drop_origin(str(drop.source),rebuilt,change.enemies,apron)
		drop.position = point.duplicate()
		drop.safe = point.duplicate()
		drop.velocity = [0, 0]
		drop.settled = false
		drop.returning = false
	return {"accepted":true, "revision":saved.revision, "payload":next, "envelope_content":current}

## Entitled coins return to the registered object that issued them. Resuming
## on a door apron must not credit a chest’s remaining coins to the player.
static func drop_origin(source: String, room: Dictionary, enemies: Dictionary, fallback: Array) -> Array:
	for id: String in enemies:
		var placed: Dictionary = room.entities.get(id,{})
		if placed.get("definition_id")==enemies[id] and source.begins_with("enemy:%s/%s:cycle:" % [room.room_id,id]):
			return placed.properties.point
	for id: String in room.entities:
		var placed: Dictionary = room.entities[id]
		if placed.get("definition_id")!="interaction.coin_chest": continue
		var cache := WorldCoinChest.host_identity(placed.properties,id)
		if source=="chest:%s/%s" % [room.room_id,cache]: return placed.properties.position
	return fallback

static func defeated_at_new_placements(enemies: Dictionary, document: Dictionary, identities: Dictionary) -> Dictionary:
	var kept := {}
	for id: String in identities:
		var placed: Dictionary = document.entities.get(id, {})
		if not enemies.get(id, {}) is Dictionary: continue
		var previous: Dictionary = enemies.get(id, {})
		if placed.get("definition_id") != identities[id] or previous.get("health", 1) != 0: continue
		var snapshot := previous.duplicate(true)
		snapshot.erase("corpse")
		for field: String in ["position", "home", "attack_goal", "attack_origin"]:
			snapshot[field] = placed.properties.point.duplicate()
		kept[id] = snapshot
	return kept

extends RefCounted
## Playable well variant. Only placement changes. The ordinary session owns
## both rewards, their receipts, the orbit clock and passage discovery.

static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P16" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_well_source"}
	if not base.get("sites",{}).has("wr_P16_primary") or not base.get("entities",{}).has("coin20_P16"):
		return {"error":"missing_well_reward"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.erase("lesson")
	doc.camera = {"zoom":1.6,"zones":[{"id":"basin","trigger":doc.bounds,"display":doc.bounds}]}
	doc.sites.wr_P16_primary.at = [238,432]
	var rows := {"coin20_P16":doc.entities.coin20_P16}
	rows.coin20_P16.properties.position = [1140,412]
	# Follow the surveyed outline up to the neck. The 400-wide registered
	# span includes both shoulders. Only x=777..873 is physically open.
	_rock(rows,"west_roof",[[0,0],[777,0],[777,16],[625,52],[625,225],
		[549.3165,226.2695],[478.5155,230.078],[412.5975,236.426],[351.5625,245.3125],
		[295.41,256.7385],[244.1405,270.703],[197.754,287.207],[156.25,306.25],
		[119.629,327.832],[87.8905,351.953],[61.035,378.6135],[39.0625,407.8125],
		[21.9725,439.551],[9.7655,473.828],[2.4415,510.6445],[0,550]])
	_rock(rows,"east_roof",[[873,0],[1250,0],[1250,550],[1249.121,519.4335],
		[1246.4845,490.2345],[1242.09,462.4025],[1235.9375,435.9375],[1228.0275,410.84],
		[1218.3595,387.1095],[1206.9335,364.746],[1193.75,343.75],[1178.8085,324.121],
		[1162.1095,305.8595],[1143.6525,288.965],[1123.4375,273.4375],[1101.465,259.2775],
		[1077.7345,246.4845],[1052.246,235.0585],[1025,225],[1025,52],[873,16]])
	_rock(rows,"grass_sill",[[753,133],[897,133],[897,147],[753,147]])
	_rock(rows,"west_bank",[[0,450],[300,450],[275,473],[164,505],[0,550]])
	_rock(rows,"east_bank",[[1062,430],[1250,430],[1250,550],[1190,492],[1090,459]])
	_rock(rows,"valley",[[0,764],[1250,764],[1250,800],[0,800]])
	var wheel := WorldElementCatalog.instantiate_definition("assembly.windchime_windmill","wheel",
		Vector2(735,492),doc.root.properties.region_id,{"radius":216,"period":12,
		"angle_offsets_deg":[0,45,90,135,180,225,270,315],"initial_angle_deg":270,
		"direction":"counterclockwise","initial_running":true,"platform_size":[112,12]})
	if wheel.has("error"): return wheel
	# The preset's only switch and outgoing link are on the bell.
	wheel.entities.erase("wheel/bell")
	for part: Dictionary in wheel.entities.values():
		if part.definition_id == "platform.moving": part.properties.one_way = true
	rows.merge(wheel.entities)
	doc.entities = rows
	return doc

static func _rock(rows: Dictionary, id: String, points: Array) -> void:
	rows[id] = {"id":id,"definition_id":"terrain.polygon","definition_version":1,
		"properties":{"points":points,"material":"ground"}}

static func attach(session: OrdinaryRoomSession) -> void:
	# A standalone start below the well has never passed P02's discovery
	# zone. Register the same walk-in event on approaching the throat,
	# above the arrival sill. The ordinary observer owns the transaction.
	var id: String = session.content_catalog.lookup("doors","d009").row.discovery.event
	var event: Dictionary = session.content_catalog.lookup("events",id).row
	session.passage_discoveries.append({"id":id,"event":event,"passage":Rect2(777,0,96,84),
		"points":PackedVector2Array(),"radius":0})

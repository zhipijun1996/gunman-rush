extends RefCounted
## Road niche variant for the playable stage. Retain the campaign equipment
## site and chest with their original locked sources and ordinary receipts.
static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P17" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_niche_source"}
	if not base.get("sites",{}).has("wr_P17_primary") or not base.get("entities",{}).has("scatter22_P17"):
		return {"error":"missing_niche_reward"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.erase("lesson")
	doc.root.properties.erase("terrain_paint")
	# Crossing starts at the seam. Start/recovery and the landing probe
	# need a supported standing point on the high bank, 18 above the sole.
	doc.root.properties.start_point = [475,150]
	doc.exits.d010.spawn = [475,150]
	# At the lip keep the half step and the equipment under the far bank in frame.
	doc.camera = {"zoom":1.6,"offset":[0,68]}
	doc.sites.wr_P17_primary.at = [1436,464]
	var rows := {"scatter22_P17":doc.entities.scatter22_P17}
	rows.scatter22_P17.properties.position = [132,568]
	_rock(rows,"west_roof",[[0,0],[415,0],[415,20],[347,42],[275,50],[275,250],
		[241.699,250.781],[210.547,253.125],[181.543,257.0315],[154.6875,262.5],
		[129.9805,269.5315],[107.422,278.125],[87.0115,288.2815],[68.75,300],[52.6365,313.281],
		[38.672,328.125],[26.8555,344.531],[17.1875,362.5],[9.668,382.031],
		[4.297,403.125],[1.074,425.7815],[0,450]])
	_rock(rows,"east_roof",[[535,0],[1925,0],[1925,450],[1923.242,413.672],
		[1917.969,379.6875],[1909.1795,348.047],[1896.875,318.75],[1881.0545,291.797],
		[1861.719,267.1875],[1838.867,244.922],[1812.5,225],[1782.617,207.422],
		[1749.219,192.1875],[1712.3045,179.297],[1671.875,168.75],[1627.9295,160.547],
		[1580.4685,154.6875],[1529.492,151.172],[1475,150],[675,150],[675,50],[603,42],[535,20]])
	_rock(rows,"well_shelf",[[375,168],[575,168],[555,190],[480,196],[400,190]])
	var shoulder: Array = rows.west_roof.properties.points.slice(5)
	shoulder.reverse()
	_rock(rows,"grass_bank",shoulder + [[275,284],[785,284],[785,318],[1110,318],
		[1110,354],[1030,382],[876,406],[712,470],[612,578],[470,578],[376,495],
		[280,454],[112,448],[0,506]])
	_rock(rows,"valley",[[0,586],[266,586],[266,654],[918,654],[918,600],[1200,600],
		[1200,462],[1350,462],[1350,318],[1610,318],[1610,352],[1520,394],[1400,402],
		[1372,424],[1372,482],[1925,482],[1925,725],[0,725]])
	rows.valley_scout = {"id":"valley_scout","definition_id":"enemy.charger","definition_version":1,
		"properties":{"point":[720,640]}}
	# Same ordinary charger as P04. Its defeat purse is separate from the cache.
	doc.content_bindings = {"enemy_instances":{"valley_scout":{
		"species_id":"species.57fe007fea69","drop_profile_id":"drop.57fe007fea69.t0"}}}
	doc.entities = rows
	return doc

static func _rock(rows: Dictionary,id: String,points: Array) -> void:
	rows[id] = {"id":id,"definition_id":"terrain.polygon","definition_version":1,
		"properties":{"points":points,"material":"ground"}}

static func attach(session: OrdinaryRoomSession) -> void:
	# P04 registers its own observation on the road. Standalone P17 starts
	# below this one, so joining the visit does not discover the passage.
	var id: String = session.content_catalog.lookup("doors","d010").row.discovery.event
	var event: Dictionary = session.content_catalog.lookup("events",id).row
	session.passage_discoveries.append({"id":id,"event":event,"passage":Rect2(415,0,120,52),
		"points":PackedVector2Array(),"radius":0})

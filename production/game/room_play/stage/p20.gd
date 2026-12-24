extends RefCounted
## An ordinary TG03 visit in the playable canal. Keep the campaign ledger
## and the whole surveyed d331 opening, replacing only the room layout.
static func build(base: Dictionary) -> Dictionary:
	if base.get("room_id") != "P20" or base.get("schema") != 3 or base.has("play"):
		return {"error":"invalid_canal_source"}
	if not base.get("sites",{}).has("wr_TG03") or not base.get("exits",{}).has("d331"):
		return {"error":"missing_canal_site_or_door"}
	var doc := base.duplicate(true)
	doc.erase("scenery")
	doc.root.properties.erase("terrain_paint")
	doc.root.properties.start_point = [650,107]
	doc.exits.d331.spawn = [650,107]
	doc.sites.wr_TG03.at = [334,270]
	doc.camera = {"zoom":1.6,"zones":[{"id":"ridge","trigger":doc.bounds,
		"display":doc.bounds,"anchor":[535,225],"follow_range":[0,-1]}]}
	var rows := {}
	_rock(rows,"west_roof",[[0,0],[450,0],[450,125],[395.508,126.367],[344.5315,130.4685],
		[297.0705,137.3045],[253.125,146.875],[212.6955,159.1795],[175.7815,174.219],
		[142.383,191.992],[112.5,212.5],[86.133,235.742],[63.2815,261.719],
		[43.9455,290.4295],[28.125,321.875],[15.8205,356.0545],[7.031,392.969],
		[1.758,432.617],[0,475]])
	_rock(rows,"east_roof",[[850,0],[1125,0],[1125,475],[1123.926,447.5585],
		[1120.703,421.4845],[1115.332,396.7775],[1107.8125,373.4375],[1098.1445,351.465],
		[1086.328,330.8595],[1072.3635,311.621],[1056.25,293.75],[1037.9885,277.246],
		[1017.578,262.1095],[995.0195,248.34],[970.3125,235.9375],[943.457,224.9025],
		[914.453,215.2345],[883.301,206.9335],[850,200]])
	_rock(rows,"grass_bank",[[450,125],[676,125],[645,224],[586,326],[606,425],
		[479,393],[373,348],[287,310],[287,288],[373,288],[373,127]])
	_rock(rows,"east_shelf",[[756,267],[858,267],[858,289],[756,289]])
	_rock(rows,"catch_shelf",[[646,390],[782,390],[782,407],[646,407]])
	_rock(rows,"meadow",[[0,636],[1125,636],[1125,675],[0,675]])
	rows.basket = _basket()
	doc.entities = rows
	return doc

static func _rock(rows: Dictionary,id: String,points: Array) -> void:
	rows[id] = {"id":id,"definition_id":"terrain.polygon","definition_version":1,
		"properties":{"points":points,"material":"ground"}}

static func _basket() -> Dictionary:
	# CarrierRoute eases each chord individually. Use a single chord for
	# the first and last eight ticks and one per physics tick in between.
	var route := []
	var start := acos(-360.0/429)
	var end := acos(385.0/429)
	var origin := Vector2(565,160) + Vector2.from_angle(start)*429
	for tick in range(8,151):
		if tick > 142 and tick < 150: continue
		var point := Vector2.from_angle(lerpf(start,end,tick/150.0))*429 + Vector2(565,160)
		route.append([point.x-origin.x,point.y-origin.y])
	return {"id":"basket","definition_id":"platform.moving","definition_version":1,
		"properties":{"position":[origin.x,origin.y],"route":route,"period":5.0,
			"platform_size":[144,12],"one_way":true,"endpoint_dwell":0.65}}

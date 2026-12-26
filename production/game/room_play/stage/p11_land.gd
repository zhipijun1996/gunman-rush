extends Node2D
## The original study keeps framing the nest even when hidden. Only the flat edges of
## the leaves are solid from above. Keep the nest clear around the two spike beds.
const INK := Color("163a42")
const LEAF := Color("b5e774")
const STEM := Color("77a76c")
var session: OrdinaryRoomSession
var rows: Dictionary
var leaves: Dictionary

static func install(visit: OrdinaryRoomSession, platforms: Dictionary) -> Node2D:
	var land = new()
	land.name = "Meadow"
	land.session = visit
	land.rows = visit.active_document.entities
	land.leaves = platforms
	land.z_index = -3
	land.process_physics_priority = 1200
	visit.add_child(land)
	for node: CanvasItem in [visit.room.get_node_or_null("TerrainComposer"), visit.get_node_or_null("PassageScenery")]:
		if node: node.hide()
	return land

func _physics_process(_delta: float) -> void:
	var camera := session.camera
	if not camera.is_current(): return
	# Look down into the nest from both rims. Keep the deeper east bed
	# framed across short hops. WorldCamera owns damping, look and shake.
	var p := session.player.position
	var west := lerpf(454,366,smoothstep(300,700,p.x))
	var east := lerpf(594,690,smoothstep(2450,3060,p.x))
	var offset := lerpf(west,east,smoothstep(950,2260,p.x))
	var valley := smoothstep(920,1240,p.x)*(1-smoothstep(2080,2340,p.x))
	var focus := lerpf(offset,lerpf(700,790,smoothstep(1250,1620,p.x)),valley)
	var zone := camera.zones.zone("main")
	zone.anchor = [0,minf(focus,p.y+lerpf(73,205,valley))]
	zone.follow_range = [-1,lerpf(58,24,valley)]

func _draw() -> void:
	draw_rect(Rect2(-1000,-1000,5400,3175),Color("faf4db"))
	_hill(Vector2(-240,510),Vector2(715,185),Vector2(1700,680),Color("e9ebcb"))
	_hill(Vector2(1020,735),Vector2(2180,262),Vector2(3750,744),Color("e5ebc8"))
	_hill(Vector2(-240,529),Vector2(840,295),Vector2(1840,770),Color("d2e3bf"))
	_hill(Vector2(1280,870),Vector2(2480,358),Vector2(3750,784),Color("d2e3bf"))
	for id in ["west_sky","east_sky"]:
		var points := _points(rows[id].properties.points)
		draw_colored_polygon(points,Color("9bbfb1"))
		draw_polyline(points.slice(0,-1),Color("528675"),5,true)
	# Ground cover bends with the wind, low enough to keep the hoppers clear.
	for tuft in [[115,518,84],[720,424,124],[1120,549,68],[2270,660,97],[2710,716,75],[3190,768,63]]:
		var foot := Vector2(tuft[0],tuft[1])
		_grass(foot,tuft[2])
	# Two pale fans cup the nest. No outlines on background vegetation.
	for side in [-1,1]:
		draw_set_transform(Vector2(1630+side*290,985),0,Vector2(-side*.68,1))
		_grass(Vector2(-60,0),451,Color("bfd8aa"))
		_grass(Vector2(-105,4),379,Color("aacd98"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for id: String in leaves:
		_leaf(id,FixedWorldProvider.rect(leaves[id]))
	var turf := _points(rows.meadow.properties.points).slice(0,-6)
	turf[0].x = 0
	turf[-1].x = 3400
	var earth := turf.duplicate()
	earth.append_array([Vector2(3400,1175),Vector2(0,1175)])
	draw_colored_polygon(earth,Color("245157"))
	# One continuous turf ribbon, with longer tapering masses under the
	# three shoulders. No decorative seams through a landing.
	turf.append_array(_points([[3400,811],[3076,810],[3040,865],[2964,865],[2916,786],
		[2790,840],[2735,772],[2685,762],[2652,815],[2598,815],[2552,716],
		[2446,755],[2360,828],[2323,748],[2261,708],[2222,707],[2197,758],
		[2126,758],[2092,674],[2070,812],[1952,818],[1938,1024],
		[1824,1094],[1704,1020],[1688,886],[1614,924],[1503,978],[1440,904],
		[1352,963],[1252,870],[1217,663],[1097,614],[975,533],[934,576],
		[875,576],[827,493],[746,615],[682,494],[641,568],[528,568],[480,620],
		[382,620],[323,561],[0,566]]))
	draw_colored_polygon(turf,Color("498467"))
	# Shallow nests in the cutaway repeat in clusters under the pair
	# on each bank. All of them sit entirely below the standable edge.
	for root in [Vector2(1364,883),Vector2(1622,846),Vector2(1844,1025),Vector2(1994,784)]:
		for pod in [Vector3(-28,7,11),Vector3(-3,-5,15),Vector3(21,6,9)]:
			var at: Vector2 = root + Vector2(pod.x,pod.y)
			draw_circle(at+Vector2.DOWN*3,pod.z+2,Color("659963"))
			draw_circle(at,pod.z+2,Color("245157"))
			draw_circle(at+Vector2.DOWN*2,pod.z,INK)
	var contour := earth.slice(0,-2)
	draw_polyline(contour,INK,7,true)
	for i in range(0,contour.size(),2):
		var a := contour[i]+Vector2(4,6)
		var b := contour[i+1]+Vector2(-4,6)
		draw_line(a,b,Color("80ba70"),5)

func _leaf(id: String, box: Rect2) -> void:
	var a := box.position
	var b := a+Vector2(box.size.x,0)
	var stem := Vector2(483,582)
	match id:
		"west_frond": stem = Vector2(1080,486)
		"east_frond": stem = Vector2(2492,660)
		"west_leaf": stem = Vector2(1396,830)
		"east_leaf": stem = Vector2(1823,974)
	var mid := (a+b)*.5
	var turn := signf(mid.x-stem.x)
	var join := mid+Vector2(-20*turn,14)
	var bend := Vector2(stem.x-28*turn,join.y+35)
	draw_polyline(_curve(stem,bend,join),STEM,6,true)
	var points := _curve(b,mid+Vector2(-30*turn,44),a)
	points.append(b)
	draw_colored_polygon(points,LEAF)
	draw_polyline(points,INK,3,true)
	draw_line(a,b,INK,4)

func _grass(root: Vector2, h: float, tone := Color("89b67a")) -> void:
	for i in 3:
		var at := root+Vector2(i*h*.27,0)
		var tip := at+Vector2((.51+.44*i)*h,-h*(1-i*.31))
		var arc := _curve(at,at+Vector2(.01,-.8)*h*(1-i*.29),tip)
		arc.append_array(_curve(tip,at+Vector2(.42,-.69)*h*(1-i*.4),at+Vector2(.25*h,0)).slice(1))
		draw_colored_polygon(arc,tone)

func _hill(a: Vector2, c: Vector2, b: Vector2, tone: Color) -> void:
	var shape := _curve(a,c,b)
	shape.append_array([Vector2(b.x,1200),Vector2(a.x,1200)])
	draw_colored_polygon(shape,tone)

static func _curve(a: Vector2, c: Vector2, b: Vector2) -> PackedVector2Array:
	var chain := PackedVector2Array()
	for i in 25:
		var t := i/24.
		chain.append(a.lerp(c,t).lerp(c.lerp(b,t),t))
	return chain

static func _points(raw: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p: Array in raw: result.append(FixedWorldProvider.point(p))
	return result

extends CanvasLayer
## Live presentation study, scoped to the filmed route. All actor and moving
## surface poses come from the active room, in the shared P06 frame.
var eye
var tex := {}
var stage: Node2D
var ticks := 0
var parts := {}
var pulse := 0.0
var shot_at := Vector2.ZERO
var shot_dir := Vector2.ZERO
var attached := ""
var poses := {}

func setup(camera, base: String) -> void:
	eye = camera
	layer = 80
	process_priority = 1500
	for key in ["turf","chalk","post","arcade","ensemble","windmill","banks","horizon","hoist"]:
		var root := base.path_join("art") if key in ["turf","chalk","post","arcade"] else base.get_base_dir().path_join("v46_art/sources")
		var image := Image.load_from_file(root.path_join(key + ".png"))
		image.generate_mipmaps()
		tex[key] = ImageTexture.create_from_image(image)
	stage = Node2D.new()
	stage.visibility_layer = 2
	stage.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(stage)
	stage.scale = Vector2.ONE * 1.6
	stage.draw.connect(paint)
	for id: String in eye.origins:
		var doc: Dictionary = eye.host.read_destination(id)
		for key: String in doc.entities:
			var data: Dictionary = doc.entities[key].properties
			var offset: Vector2 = eye.origins[id]
			if data.has("points"):
				var v := PackedVector2Array()
				for p: Array in data.points: v.append(Vector2(p[0],p[1])+offset)
				parts[key] = v
			if data.has("rect"):
				parts[key] = Rect2(Vector2(data.rect[0],data.rect[1])+offset,Vector2(data.rect[2],data.rect[3]))
		if id == "P06":
			for key in ["feed_pan","grain_balance/A","grain_balance/B","mill_ferry"]:
				var d: Dictionary = doc.entities[key].properties
				poses[key] = [Vector2(d.position[0],d.position[1]),d.platform_size[0],d.platform_size[1]]
	visible = false

func _process(_dt: float) -> void:
	if not visible or not eye.settled: return
	ticks += 1
	pulse = maxf(0,pulse-.085)
	var s: OrdinaryRoomSession = eye.host.active
	if s.room.room_id != attached:
		attached = s.room.room_id
		s.controller.shoot_ability.shot_fired.connect(flash)
	if attached == "P06":
		for id: String in poses:
			var node: WorldMovingPlatform = s.room.element_runtime.nodes[id]
			poses[id][0] = node.position
	stage.queue_redraw()

func flash(dir: Vector2, _packet: int) -> void:
	shot_dir = dir.normalized()
	shot_at = eye.subject + shot_dir*15
	pulse = 1.0

func bar(a: Vector2,b: Vector2,w: float,color: String) -> void:
	stage.draw_line(a,b,Color(color),w,true)

func beam(a: Vector2,b: Vector2,w: float) -> void:
	bar(a,b,w+2,"37292a")
	bar(a,b,w,"895031")
	var d := (b-a).normalized().orthogonal()
	bar(a+d*w*.32,b+d*w*.32,w*.19,"e6aa57")
	bar(a-d*w*.24,b-d*w*.24,w*.2,"573530")
	for p in [a,b]:
		stage.draw_circle(p,w*.48,Color("392f26"))
		stage.draw_circle(p,w*.32,Color("e4ad52"))
		stage.draw_circle(p,w*.14,Color("6a4034"))

func rect(key: String,to: Rect2,from: Rect2, tint:=Color.WHITE) -> void:
	stage.draw_texture_rect_region(tex[key],to,from,tint)

func deck(r: Rect2) -> void:
	var w := r.size.x
	var x := r.position.x
	var y := r.position.y
	if r.end.x < eye.center.x-440 or x>eye.center.x+440 or absf(y-eye.center.y)>350: return
	var count := ceili(w/170)
	for i in count:
		rect("banks",Rect2(x+w*i/count,y,w/count+.5,r.size.y+6),Rect2(990,522,350,53))

func stone(key: String) -> void:
	var v: PackedVector2Array = parts[key]
	stage.draw_colored_polygon(v,Color("233b43"))
	var uv := PackedVector2Array()
	for p in v:
		uv.append(p / 290.0)
	stage.draw_polygon(v,PackedColorArray([Color("64808a")]),uv,tex.chalk)
	stage.draw_polyline(v,Color("483e31"),2,true)
	for i in v.size()-1:
		var a := v[i]
		var b := v[i+1]
		if b.x-a.x < 18 or absf(b.y-a.y)>1: continue
		if a.y<eye.center.y-260 or a.y>eye.center.y+260:continue
		var n := ceili((b.x-a.x)/245)
		for j in n:
			var width := (b.x-a.x)/n
			rect("turf",Rect2(a.x+width*j,a.y-14,width+.3,43),Rect2(0,256,minf(2172,width*8),310))
		bar(a,b,1.6,"ffe98d")

func pulley(p: Vector2,r: float) -> void:
	stage.draw_circle(p,r+1,Color("34242a"))
	rect("hoist",Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),Rect2(528,36,195,195))

func hanger(id: String, anchor: Vector2) -> void:
	var p: Vector2 = poses[id][0]
	var w: float = poses[id][1]
	var top: float = p.y-poses[id][2]*.5
	var wheel := Vector2(p.x,top-w*.68)
	var pivot := Vector2(wheel.x,anchor.y)
	if pivot.distance_to(anchor)>2:bar(anchor,pivot,3,"644332")
	bar(pivot,wheel,2,"412923")
	bar(pivot+Vector2.RIGHT,wheel+Vector2.RIGHT,.8,"deaa57")
	pulley(pivot,7)
	var size := w*1.21
	rect("hoist",Rect2(p.x-size*.5,top-size*.667,size,size),Rect2(0,0,1254,1254))

func ramp() -> void:
	stone("western_scarp")
	stone("catch_floor")
	stone("west_lip")
	stone("east_lip")
	stone("field_stair")
	beam(Vector2(874,1864),Vector2(934,1834),8)
	deck(parts.upper_return_deck)
	deck(parts.road_landing)
	beam(Vector2(930,1669),Vector2(1026,1678),12)
	beam(Vector2(923,1667),Vector2(1019,1700),6)
	beam(Vector2(1046,1601),Vector2(1070,1601),5)
	var light := Color("6ffada") if poses.feed_pan[0].y < 1579 else Color("ffc65e")
	stage.draw_rect(Rect2(1038,1598,36,4),light)
	beam(Vector2(1318,1325),Vector2(1318,1654),12)
	beam(Vector2(1318,1325),Vector2(1458,1325),12)
	beam(Vector2(1318,1413),Vector2(1443,1325),10)
	for j in 4:
		rect("arcade",Rect2(1331+j*30,1327,30,50),Rect2(227,166,70,123))
	beam(Vector2(1110,1188),Vector2(1298,1188),10)
	beam(Vector2(1283,1188),Vector2(1283,1219),10)
	beam(Vector2(1232,1188),Vector2(1281,1219),8)
	hanger("feed_pan",Vector2(1140,1188))

func yard() -> void:
	# Anchored on the surveyed bridge at y=852 and the sill below.
	var road_points: PackedVector2Array = parts.cart_road
	var v := road_points.slice(0,6)
	v.append_array(PackedVector2Array([Vector2(1862,852),Vector2(2110,852),Vector2(2110,1680),Vector2(1307,1680),Vector2(1307,1238)]))
	parts.yard = v
	stone("yard")
	for j in 5:
		rect("arcade",Rect2(1873+j*48,1126,48,81),Rect2(227,166,70,123))
	stone("freight_cantilever")
	deck(parts.mill_road_bridge)
	beam(Vector2(1876,1123),Vector2(2095,1123),12)
	rect("arcade",Rect2(1862,852,248,275),Rect2(5,159,559,419))
	rect("arcade",Rect2(2108,916,114,199),Rect2(27,160,537,411))
	beam(Vector2(2109,854),Vector2(2109,915),6)
	deck(Rect2(2220,878,45,14))
	beam(Vector2(2242,895),Vector2(2266,923),9)
	if eye.center.y<1230:
		beam(Vector2(1465,872),Vector2(1857,872),18)
		beam(Vector2(1550,874),Vector2(1615,912),10)
		beam(Vector2(1705,874),Vector2(1650,912),10)
		beam(Vector2(1548,913),Vector2(1730,913),9)
		pulley(Vector2(1639,912),18)
		var ferry: Vector2 = poses.mill_ferry[0]
		beam(ferry,Vector2(ferry.x,865),9)
		deck(Rect2(poses.mill_ferry[0]-Vector2(56,9),Vector2(112,15)))
	hanger("grain_balance/A",Vector2(1730,913))
	hanger("grain_balance/B",Vector2(1548,913))
	rect("hoist",Rect2(1318,885,28,24),Rect2(525,35,205,199))

func highway() -> void:
	rect("arcade",Rect2(2264,852,878,223),Rect2(0,159,2172,420))
	# Every pier continues below the lowest camera travel.
	for x in [2283,2492,2702,2910,3121]:
		rect("arcade",Rect2(x-31,1069,62,223),Rect2(481,419,136,150),Color("867670"))
	for x in [3288,3414]:
		beam(Vector2(x,854),Vector2(x,1024),14)
		beam(Vector2(x,895),Vector2(3351,853),8)
	beam(Vector2(3212,938),Vector2(3490,938),14)
	beam(Vector2(3128,892),Vector2(3212,903),13)
	deck(Rect2(3142,886,70,16))
	deck(Rect2(3212,926,290,14))
	deck(Rect2(3275,846,152,14))
	beam(Vector2(3146,905),Vector2(3218,931),12)
	beam(Vector2(3212,923),Vector2(3212,902),9)

func roof() -> void:
	stone("shaft_west")
	stone("return_sill")
	stone("tower_floor")
	for id in ["west_inner_post","hoist_outer_post"]:
		var r: Rect2 = parts[id]
		beam(r.position+Vector2(r.size.x/2,0),r.end-Vector2(r.size.x/2,0),r.size.x-3)
	beam(Vector2(1220,144),Vector2(1312,209),11)
	beam(Vector2(1312,144),Vector2(1220,209),11)
	beam(Vector2(1226,389),Vector2(1315,389),15)
	beam(Vector2(1315,167),Vector2(1382,110),9)
	for key in ["crown","open_shoulder","wage_tray"]: deck(parts[key])
	rect("hoist",Rect2(1261,140,23,23),Rect2(525,35,205,199))

func courier() -> void:
	var actor: PlayerMotor = eye.host.active.player
	var ground := actor.is_on_floor()
	var v: Vector2 = eye.displacement
	var moving := ground and absf(v.x)>0.3
	var shift: Vector2 = Vector2(400,225)-eye.center
	var footing: Vector2 = eye.subject+Vector2.DOWN*18+shift
	var cycle: float = eye.phase
	var bend := (1.6*absf(sin(cycle))) if moving else .55*sin(ticks*.06)
	var side: float = eye.facing
	stage.draw_set_transform(footing,0,Vector2(side,1))
	for j in 6:
		stage.draw_circle(Vector2(0,-22),32-j*3,Color(1,.96,.76,.07))
	if ground: stage.draw_line(Vector2(-11,0),Vector2(11,0),Color("3e2c2499"),2.4,true)
	for signum in [-1.0,1.0]:
		var foot := Vector2(signum*4.3,0)
		if moving:
			foot = Vector2(signum*cos(cycle)*9,-maxf(0,signum*sin(cycle))*6)
		elif not ground:
			foot = Vector2(signum*6-2,-3-3*signum*signf(v.y))
		var hip := Vector2(signum*3,-14-bend)
		var knee := (foot+hip)*.5+Vector2(2.8,0)
		bar(hip,knee,5.3,"1d2836")
		bar(knee,foot+Vector2.UP*2,4.4,"5c3c27")
		rect("ensemble",Rect2(foot.x-3.7,foot.y-5.8,10.2,6.2),Rect2(244,742,91,65))
	var lean := .073 if moving else (-.06 if v.y<-.2 else 0.0)
	stage.draw_set_transform(footing+Vector2(0,-8.3-bend),lean*side,Vector2(side,1))
	rect("ensemble",Rect2(-21,-37,38.1,39),Rect2(0,242,458,475))
	stage.draw_set_transform(Vector2.ZERO)
	if pulse>0:
		var spark := shift+shot_at+shot_dir*(1-pulse)*78
		bar(spark,spark+shot_dir*11,2.7,"fff8c8")
		for i in 9:
			var dir := Vector2.from_angle(i*TAU/9.0)
			var tip := shift+shot_at+dir*(1-pulse)*24
			stage.draw_line(tip,tip+dir*5,Color(1,.74,.18,pulse),2,true)

func paint() -> void:
	var c: Vector2 = eye.center
	var t := ticks/60.0
	# Scenic depth is evaluated from absolute camera position every frame.
	var drift := Vector2(-46,-52)-(c-Vector2(900,0))*Vector2(.092,.054)
	stage.draw_texture_rect(tex.horizon,Rect2(drift,Vector2(1120,630)),false)
	var anchor := Vector2(400,225)-c
	stage.draw_set_transform(anchor)
	if c.y>610:
		stage.draw_texture_rect(tex.windmill,Rect2(1780,454,410,410),false)
		stage.draw_texture_rect(tex.post,Rect2(2597,592,538,273),false,Color("c3d1d5"))
		stage.draw_texture_rect(tex.windmill,Rect2(943,1260,443,426),false,Color(0.84,0.90,0.96,0.46))
		if c.y>870: ramp()
		yard()
		if c.x>1740: highway()
	else:
		stage.draw_texture_rect(tex.windmill,Rect2(956,-302,405,420),false,Color("dee5e6"))
		rect("arcade",Rect2(1068,100,266,419),Rect2(0,159,559,419),Color("879398"))
		beam(Vector2(1077,507),Vector2(1176,542),19)
		beam(Vector2(1077,501),Vector2(1217,393),11)
		beam(Vector2(1595,-372),Vector2(1570,-12),42)
		beam(Vector2(1570,-12),Vector2(1460,38),22)
		beam(Vector2(950,-286),Vector2(950,-27),24)
		beam(Vector2(950,-27),Vector2(1036,-77),15)
		beam(Vector2(1218,405),Vector2(1190,535),17)
		beam(Vector2(1314,405),Vector2(1347,517),17)
	if c.y <= 870: stone("catch_floor")
	roof()
	stage.draw_set_transform(Vector2.ZERO)
	for i in 44:
		var x := fposmod(91*i+44*t-c.x*.58,878)-30
		var y := fposmod(i*119+8*sin(t*2+i)-c.y*.48,482)-10
		stage.draw_line(Vector2(x,y),Vector2(x+2+i%6,y-2*sin(t+i)),Color("ffde87b0"),1.3,true)
	courier()

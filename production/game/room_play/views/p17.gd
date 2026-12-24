extends Node2D
## The old road. Read the actual shores, equipment and money independently.
const ROCK := Color("19333b")
const LOAM := Color("345655")
const SKY := Color("f8edd4")
var terrain := {}
var item: Node2D
var chest: WorldCoinChest
var air := Node2D.new()
var time := 0.0

func attach(s: OrdinaryRoomSession) -> void:
	name = "RoadView"
	z_index = -11
	for layer: CanvasItem in [s.get_node_or_null("PassageScenery"),s.room.get_node_or_null("TerrainComposer")]:
		if layer: layer.hide()
	for entity: Dictionary in s.active_document.entities.values():
		if entity.definition_id != "terrain.polygon": continue
		var points := PackedVector2Array()
		for pair: Array in entity.properties.points: points.append(FixedWorldProvider.point(pair))
		terrain[entity.id] = points
	item = s.content_sites.markers["wr_P17_primary"]
	chest = s.room.physical_action("scatter22_P17") as WorldCoinChest
	# Enlarge only the icon above its native mount, keeping the site anchored.
	for child in item.get_children():
		if child is Sprite2D:
			child.scale *= 1.65
			child.position.y -= 8
	add_child(air)
	air.draw.connect(_motion)
	queue_redraw()

func _process(delta: float) -> void:
	time += delta
	air.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-640,-640,3205,2005),ROCK)
	draw_rect(Rect2(0,0,1925,725),SKY)
	draw_rect(Rect2(415,-640,120,640),Color("fff7df"))
	_hill(229,29,143,Color("e4dfb7"))
	_hill(285,22,97,Color("cdd4a6"))
	_hill(388,38,154,Color("e8ebcc"))
	_hill(509,41,122,Color("cadfbc"))
	_hill(593,24,140,Color("b1cda9"))
	# Sunlight in the cleft carries down past the half step.
	var light := Color("fff7df")
	draw_polygon([Vector2(415,0),Vector2(535,0),Vector2(740,286),Vector2(281,286)],
		[light,light,Color(light,0),Color(light,0)])
	draw_polygon([Vector2(1137,150),Vector2(1280,150),Vector2(1170,632),Vector2(838,632)],
		[Color(light,.1),Color(light,.22),Color(light,.57),Color(light,.15)])
	_fence(324,284,3)
	_fence(809,318,4)
	_fence(1504,318,3)
	for key: String in terrain:
		if key.ends_with("roof"): continue
		var p: PackedVector2Array = terrain[key]
		draw_colored_polygon(p,Color("284745"))
		if key == "grass_bank":
			_band(p,[Vector2(0,449),Vector2(104,347),Vector2(244,323),Vector2(544,347),
				Vector2(1012,344),Vector2(743,397),Vector2(596,515),Vector2(517,524),
				Vector2(349,395),Vector2(168,381)])
		if key == "valley":
			_band(p,[Vector2(1249,544),Vector2(1443,575),Vector2(1773,520),
				Vector2(1930,513),Vector2(1930,558),Vector2(1677,588),Vector2(1420,615)])
		# Only top faces receive turf. Use the polygon winding to skip soffits.
		var area := 0.0
		for i in p.size(): area += p[i-1].cross(p[i])
		if area < 0: p.reverse()
		for i in p.size():
			var a := p[i-1]
			var b := p[i]
			if a.y == b.y and b.x-a.x > 45: _lawn(a,b,b.x-a.x <= 205)
	for key in ["west_roof","east_roof"]:
		draw_colored_polygon(terrain[key],ROCK)

func _band(rock: PackedVector2Array,layer: PackedVector2Array) -> void:
	for patch in Geometry2D.intersect_polygons(rock,layer):
		draw_colored_polygon(patch,LOAM)

func _hill(y: float, height: float, span: float, tint: Color) -> void:
	var p := PackedVector2Array([Vector2(0,725)])
	for x in range(0,1926,25):
		p.append(Vector2(x,y+height*sin(x/span)+9*cos(x/58.0)))
	p.append(Vector2(1925,725))
	draw_colored_polygon(p,tint)

func _fence(x: float,ground: float,count: int) -> void:
	var wood := Color("b0b58b")
	var start := Vector2(x,ground)
	for i in count:
		draw_rect(Rect2(start+Vector2(i*28,-33),Vector2(5,33)),wood)
	for y in [13,24]:
		draw_rect(Rect2(start-Vector2(7,y),Vector2((count-1)*28+16,4)),wood)

func _lawn(a: Vector2,b: Vector2,thin := false) -> void:
	var moss := Color("769964")
	var width := b.x-a.x
	var d := 8 if thin else 18
	draw_colored_polygon([a,b,b+Vector2(-d,d),a+Vector2(width*.42,d*.68),a+Vector2(d,d)],moss)
	draw_rect(Rect2(a,Vector2(width,4)),Color("bed684"))
	if thin or a.y == 654 or a.y == 586: return
	var base := a+Vector2(width*(.86 if width > 295 else .73),0)
	draw_colored_polygon([base-Vector2(9,0),base-Vector2(17,9),base-Vector2(5,4),
		base-Vector2(7,17),base+Vector2(3,-5),base+Vector2(11,-9),base+Vector2(7,0)],moss)

func _motion() -> void:
	_flags(Vector2(744,150),219,4)
	_flags(Vector2(1310,150),162,3)
	for i in 5:
		var f := fposmod(time*.23+i*.2,1)
		var seed := Vector2(1148+sin(f*TAU*2)*15-114*pow(f,3),283+f*294)
		var tilt := Vector2.from_angle(.86+sin(f*TAU*3)*.64)
		var normal := tilt.orthogonal()
		air.draw_colored_polygon([seed-tilt*6,seed-normal*2,seed+tilt*6,seed+normal*2],
			Color("9a803f",sin(f*PI)*.8))
	if not chest.opened():
		_spark(chest.position+Vector2(18,-22),5+2*sin(time*3))
	if not item.visible: return
	var spot := item.position-Vector2(0,30)
	air.draw_circle(spot,34,Color("fff4a892"),true,-1,true)
	air.draw_circle(spot,27,Color("fff4c6"),true,-1,true)
	_spark(spot+Vector2(-29,-14),6+2*sin(time*3))
	_spark(spot+Vector2(23,-27),7-2*sin(time*3))

func _spark(at: Vector2,r: float) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at+Vector2.from_angle(i*TAU/8)*r*(1 if i%2 == 0 else .31))
	air.draw_colored_polygon(points,Color("db8637"))

func _flags(anchor: Vector2,width: float,count: int,rise := 0.0) -> void:
	var colors := [Color("bd7960"),Color("d2a953"),Color("6e9c91")]
	var rope := PackedVector2Array()
	for i in count+2:
		var f := float(i)/(count+1)
		var pin := anchor+Vector2(width*f,rise*f+26*sin(PI*f))
		rope.append(pin)
		if i > 0 and i <= count:
			var end := pin+Vector2(6+sin(time*2-i)*4,19)
			var tie := Vector2(width,rise+26*PI*cos(PI*f)).normalized()*10
			air.draw_colored_polygon([pin-tie,pin+tie,end],colors[i%3])
	air.draw_polyline(rope,Color("908364"),2,true)

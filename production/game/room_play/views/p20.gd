extends Node2D
## The swing under the ridge. The room owns every solid, the basket and TG03.
const ROCK := Color("203e43")
const EDGE := Color("294b4e")
const SKY := Color("faf3d9")
const AXLE := Vector2(565,154)
var terrain := {}
var gear: Node2D
var basket: WorldMovingPlatform
var air := Node2D.new()
var time := 0.0

func attach(s: OrdinaryRoomSession) -> void:
	name = "HollowView"
	z_index = -11
	for layer: CanvasItem in [s.get_node_or_null("PassageScenery"),s.room.get_node_or_null("TerrainComposer")]:
		if layer: layer.hide()
	for entity: Dictionary in s.active_document.entities.values():
		if entity.definition_id != "terrain.polygon": continue
		var points := PackedVector2Array()
		for pair: Array in entity.properties.points: points.append(FixedWorldProvider.point(pair))
		terrain[entity.id] = points
	gear = s.room_dressing.objects["wr_TG03"]
	basket = s.room.element_runtime.nodes.basket as WorldMovingPlatform
	basket.hide()
	add_child(air)
	air.draw.connect(_motion)
	queue_redraw()

func _process(delta: float) -> void:
	time += delta
	air.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-640,-640,2405,1955),ROCK)
	draw_rect(Rect2(0,0,1125,675),SKY)
	var light := Color("fffce8")
	draw_rect(Rect2(450,-640,400,640),light)
	draw_polygon([Vector2(450,0),Vector2(850,0),Vector2(1080,610),Vector2(33,610)],
		[light,light,Color(light,0),Color(light,0)])
	_hill(412,48,155,Color("e3e7c5"))
	_hill(478,55,111,Color("cedeb6"))
	_hill(574,27,74,Color("b1cea4"))
	var lift := Vector2.UP*basket.platform_size.y*.5
	for d in range(0,int(basket.path.length),17):
		draw_circle(basket.path_position(d,false)+lift,1.8,Color("ae8758"),true,-1,true)
	for key in ["west_roof","east_roof","grass_bank","meadow"]:
		_rock(self,key)

func _hill(y: float,height: float,span: float,tint: Color) -> void:
	var p := PackedVector2Array([Vector2(0,675)])
	for x in range(0,1126,15):
		p.append(Vector2(x,y+height*sin(x/span-.8)+8*cos(x/46.0)))
	p.append(Vector2(1125,675))
	draw_colored_polygon(p,tint)

func _rock(canvas: Node2D,key: String) -> void:
	var points: PackedVector2Array = terrain[key]
	canvas.draw_colored_polygon(points,ROCK if key.ends_with("roof") else EDGE)
	if key.ends_with("roof"): return
	for i in points.size():
		var a := points[i]
		var b := points[(i+1)%points.size()]
		if a.y != b.y or b.x <= a.x: continue
		var w := b.x-a.x
		var depth := 13.0 if w > 180 else 9.0
		canvas.draw_colored_polygon([a,b,b+Vector2(-9,depth),a+Vector2(w*.46,depth*.77),a+Vector2(9,depth)],Color("608a60"))
		canvas.draw_rect(Rect2(a,Vector2(w,3)),Color("a9ca71"))

func _motion() -> void:
	var box := Rect2(basket.position-basket.platform_size*.5,basket.platform_size)
	var deck := Vector2(basket.position.x,box.position.y)
	air.draw_line(AXLE,deck,Color("be925b"),4,true)
	air.draw_circle(AXLE,16,Color("e4d09d"),true,-1,true)
	air.draw_circle(AXLE,12,Color("86543a"),true,-1,true)
	air.draw_circle(AXLE,5,Color("fff7d7"),true,-1,true)
	for key: String in terrain:
		if key not in ["west_roof","east_roof","grass_bank","meadow"]: _rock(air,key)
	_basket(box)
	for x in [41,73,112,970,1003,1040]:
		_reeds(Vector2(x,terrain.meadow[0].y))
	if not gear.visible: return
	var center := gear.position-Vector2(0,37)
	var pulse := sin(time*2.8)
	air.draw_circle(center,33+pulse,Color("fbe18494"),true,-1,true)
	air.draw_circle(center,28,Color("fff8d5"),true,-1,true)
	_glint(center+Vector2(-29,-17),5+2*pulse)
	_glint(center+Vector2(23,-26),6-2*pulse)

func _basket(box: Rect2) -> void:
	var a := box.position
	var b := Vector2(box.end.x,a.y)
	var d := box.size.y
	var body := PackedVector2Array([a,b,b+Vector2(0,5),b+Vector2(-16,d),
		a+Vector2(16,d),a+Vector2(0,5),a])
	air.draw_colored_polygon(body,Color("cc7234"))
	air.draw_polyline(body,Color("683e2c"),2,true)
	air.draw_line(a+Vector2(3,3),b+Vector2(-3,3),Color("ffcf68"),3)
	for x in [-1,1]:
		air.draw_circle(box.get_center()+Vector2(x*(box.size.x*.5-20),1),2,Color("784128"))

func _reeds(base: Vector2) -> void:
	var sway := 4*sin(time*1.9+base.x*.062)
	air.draw_colored_polygon([base,base+Vector2(8,-16),base+Vector2(34+sway,-27),
		base+Vector2(16,-9),base+Vector2(43+sway,-14),base+Vector2(25,0)],Color("7f9e68"))

func _glint(pos: Vector2,r: float) -> void:
	var p := PackedVector2Array()
	for i in 8:
		p.append(pos+Vector2.from_angle(i*TAU/8)*r*(1 if i%2 == 0 else .34))
	air.draw_colored_polygon(p,Color("db8c39"))

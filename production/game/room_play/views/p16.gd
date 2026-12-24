extends Node2D
## P16 colour study. The room owns the collisions, clock and both pickups.
const ROCK := Color("213f42")
const GRASS := Color("80a661")
const RIM := Color("b6a27b")
const CANVAS := Color("dbc18b")
var drive: WorldOrbitDrive
var terrain := {}
var breeze := Node2D.new()

func attach(s: OrdinaryRoomSession) -> void:
	name = "WellView"
	z_index = -11
	for layer: CanvasItem in [s.get_node_or_null("PassageScenery"),s.room.get_node_or_null("TerrainComposer")]:
		if layer: layer.hide()
	for entity: Dictionary in s.active_document.entities.values():
		if entity.definition_id != "terrain.polygon": continue
		var points := PackedVector2Array()
		for pair: Array in entity.properties.points: points.append(FixedWorldProvider.point(pair))
		terrain[entity.id] = points
	drive = s.room.element_runtime.nodes["wheel/drive"] as WorldOrbitDrive
	drive.self_modulate.a = 0
	for board in drive.carriers: board.self_modulate.a = 0
	add_child(breeze)
	breeze.draw.connect(_motion)
	queue_redraw()

func _process(_delta: float) -> void:
	breeze.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-640,-640,2530,2080),ROCK)
	var area := Rect2(0,0,1250,800)
	draw_rect(area,Color("f9f0d3"))
	draw_rect(Rect2(777,-640,96,640),Color("fffbe3"))
	var light := Color("fffbe3")
	draw_polygon([Vector2(777,0),Vector2(873,0),Vector2(1043,528),Vector2(425,528)],
		[light,light,Color(light,0),Color(light,0)])
	# The distant grassland stays lighter than the wheel and the banks.
	_ridge(506,52,155,Color("e7e7c5"))
	_ridge(597,58,115,Color("d3dfb5"))
	_ridge(685,32,84,Color("b7cfa4"))
	for key in ["west_roof","east_roof"]:
		var roof: PackedVector2Array = terrain[key]
		draw_colored_polygon(roof,ROCK)
		draw_polyline(roof.slice(2),Color("395855"),4,true)
	for key in ["west_bank","east_bank","grass_sill","valley"]:
		var p: PackedVector2Array = terrain[key]
		draw_colored_polygon(p,ROCK)
		_lawn(p[0],p[1],7 if key == "grass_sill" else 16)

func _ridge(y: float, amplitude: float, span: float, tint: Color) -> void:
	var line := PackedVector2Array([Vector2(0,800)])
	for x in range(0,1251,25):
		line.append(Vector2(x,y+amplitude*sin(x/span+y*.06)+10*cos(x/74.0)))
	line.append(Vector2(1250,800))
	draw_colored_polygon(line,tint)

func _lawn(a: Vector2,b: Vector2,depth: float) -> void:
	var width := b.x-a.x
	var drop := Vector2(0,depth)
	draw_colored_polygon([a,b,b+drop+Vector2.LEFT*depth,a+Vector2(width*.57,depth*.66),a+drop+Vector2.RIGHT*depth],GRASS)
	for offset: float in [40.0,width-24.0]:
		var base := a+Vector2.RIGHT*offset
		draw_colored_polygon([base-Vector2(9,0),base-Vector2(16,7),base-Vector2(4,3),base+Vector2(-9,-14),base+Vector2(7,0)],GRASS)
	draw_line(a+Vector2.DOWN*1.5,b+Vector2.DOWN*1.5,Color("42644a"),3)

func _motion() -> void:
	var clock := drive.motion_clock
	_chime(Vector2(358,244),42,clock)
	_chime(Vector2(402,238),68,clock+.8)
	_chime(Vector2(979,41),56,clock+2)
	_wheel()
	for board in drive.carriers:
		_deck(board.position,board.platform_size)

func _chime(anchor: Vector2, length: float, clock: float) -> void:
	var tint := Color("91aca0")
	breeze.draw_set_transform(anchor,sin(clock*1.8)*.06-.08)
	var tip := Vector2(0,length)
	breeze.draw_line(Vector2.ZERO,tip,tint,2)
	breeze.draw_circle(tip,9,tint)
	breeze.draw_colored_polygon([tip+Vector2(-9,0),tip+Vector2(9,0),tip+Vector2(13,12),tip+Vector2(-13,12)],tint)
	breeze.draw_circle(tip+Vector2(0,13),3,tint)
	breeze.draw_set_transform(Vector2.ZERO)

func _wheel() -> void:
	var center := drive.position
	var r := drive.radius
	breeze.draw_arc(center,r,0,TAU,144,RIM,8,true)
	breeze.draw_arc(center,r-18,0,TAU,144,RIM,3,true)
	for i in drive.carriers.size():
		var pin := drive.carriers[i].position
		if i % 2 == 0:
			var u := (pin-center).normalized()
			var v := u.orthogonal()
			var edge := center+u*(r-34)
			breeze.draw_colored_polygon([center+u*19,edge,edge-u*18+v*74,center+u*71+v*43],CANVAS)
		breeze.draw_line(center,pin,RIM,6,true)
	breeze.draw_circle(center,33,Color("998767"),true,-1,true)
	breeze.draw_circle(center,22,Color("f9f0d3"),true,-1,true)
	breeze.draw_circle(center,11,RIM,true,-1,true)

func _deck(pin: Vector2,size: Vector2) -> void:
	var box := Rect2(pin-size*.5,size)
	breeze.draw_rect(box,Color("683b2c"))
	breeze.draw_rect(box.grow(-2),Color("c65d32"))
	breeze.draw_rect(Rect2(box.position+Vector2(2,2),Vector2(size.x-4,2)),Color("ffc063"))
	breeze.draw_circle(pin,6,Color("683b2c"),true,-1,true)
	breeze.draw_circle(pin,3.5,Color("ffda83"),true,-1,true)

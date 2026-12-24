extends "brush.gd"
## The authoring document supplies the fixed edges. Steps and moving parts use live shapes.
func _draw() -> void:
	for row: Dictionary in session.active_document.entities.values():
		var spec: Dictionary = row.properties
		match row.definition_id:
			"terrain.polygon":
				var outline := PackedVector2Array()
				for xy: Array in spec.points: outline.append(FixedWorldProvider.point(xy))
				draw_colored_polygon(outline,INK)
				for i in outline.size():
					var a := outline[i]
					var b := outline[(i+1)%outline.size()]
					if a.y==b.y and a.x<b.x: _bank(a,b)
			"platform.timber","platform.beam":
				if row.id!="courtyard_turn":
					_beam(FixedWorldProvider.rect(spec.rect),spec.get("one_way",false))
			"platform.stairs":
				_steps(session.room.element_runtime.nodes[row.id])
	_shutter()
	_east()

func _bank(a: Vector2,b: Vector2) -> void:
	var w := b.x-a.x
	var y := a.y
	var depth := 38 if w<100 else 111
	if w>270:
		for x in range(int(a.x)+47,int(b.x)-58,111):
			box(x-13,y+42,26,452,Color("293b4e"))
			cut([x-54,y+18,x+54,y+18,x+11,y+85,x-11,y+85],Color("2c4050"))
			box(x-10,y+106,4,165,Color("314555"))
	wash(a.x,y,w,depth,BLUE,INK)
	for x in range(int(a.x+5),int(b.x)-25,37):
		var h := 10+absf(sin(x))*depth*.4
		cut([x,y,x+27,y,x+24,y+h,x+8,y+h*1.5],Color("2434488a"))
		box(x,y,27,12,OAK)
		box(x+3,y,20,9,BEAM)
	box(a.x,y,w,5,HONEY)
	box(a.x,y,w,2,CREAM)

func _beam(rect: Rect2,green: bool) -> void:
	draw_rect(rect,INK)
	var x := rect.position.x
	var y := rect.position.y
	if rect.size.y>20:
		box(x+5,y,rect.size.x-10,rect.size.y-5,BLUE)
	for i in range(int(x),int(rect.end.x)-8,17):
		box(i+1,y+2,14,minf(9,rect.size.y-2),SEA if green else BEAM)
		disc(i+6,y+5,1.5,HONEY)
	box(x,y,rect.size.x,3,MINT if green else HONEY)
	box(x,y,rect.size.x,1,CREAM)

func _steps(flight: Node2D) -> void:
	var start := flight.position
	var end: Vector2 = start+flight.rise_to
	var guide := Vector2.UP*29
	draw_line(start,end,INK,8,true)
	draw_line(start+guide,end+guide,SEA,5,true)
	draw_line(start+guide,end+guide,MINT,2,true)
	for i in 6:
		var at := start.lerp(end,i*.2)
		draw_line(at,at+guide,SEA,3,true)
		draw_circle(at+guide,3,HONEY)
	for body in flight.get_children():
		if body is not StaticBody2D: continue
		var shape := body.get_child(0) as CollisionShape2D
		var face: Rect2 = shape.global_transform*shape.shape.get_rect()
		draw_rect(face,CREAM)
		box(face.position.x,face.position.y+2,face.size.x,2,SEA)

func _shutter() -> void:
	var open: bool = session.get_node("CourtyardShutter").collision_layer==0
	var deck := FixedWorldProvider.rect(session.active_document.entities.courtyard_turn.properties.rect)
	_beam(deck,open)
	if open:
		for x in [894,1120]:
			box(x,1146,9,102,OAK)
			box(x,1146,3,102,CREAM)
		rod(676,839,685,859,3,BEAM)
		chime(685,854,11)
	else:
		box(deck.position.x,deck.position.y,deck.size.x,14,WINE)
		box(deck.position.x,deck.position.y,deck.size.x,3,HONEY)
		for i in 10:
			box(deck.position.x+14+i*21,deck.position.y+1,4,14,OAK)
		rod(676,839,684,847,3,BEAM)
		rod(684,847,682,856,3,BEAM)
		rod(682,856,685,860,2,HONEY)
		rod(682,856,679,860,2,HONEY)
	# A cutaway of the clock hangs where the switchback starts.
	for x in [966,1054]: rod(x,883,x,967,3,BEAM)
	box(956,964,108,108,BEAM)
	box(961,969,98,98,BLUE)
	var p := Vector2(1010,1018)
	draw_arc(p,39,0,TAU,48,HONEY,3,true)
	for i in 12:
		var v := Vector2.from_angle(i*PI/6)
		draw_line(p+v*29,p+v*36,CREAM,3,true)
	for x in [1001,1019]:
		box(x-4,984,8,18,OAK)
		box(x-4,1034,8,18,OAK)
	if open:
		box(999,990,22,58,SEA)
		box(1006,982,8,72,MINT)
		disc(1010,1018,13,HONEY)
		disc(1010,1018,8,CREAM)
	else:
		for i in 5:
			box(1000,999+8*i,2,4,CREAM)
			box(1018,999+8*i,2,4,CREAM)
		rod(1001,1009,1019,1027,5,RED)
		rod(1001,1027,1019,1009,5,RED)

func _east() -> void:
	var latch := session.room.get_node("Latch_d008")
	var panel := latch.wall.get_child(0) as CollisionShape2D
	var r: Rect2 = panel.global_transform*panel.shape.get_rect()
	var x := r.position.x
	var y := r.position.y
	box(x,0,r.size.x,752,INK)
	for u in [x+6,x+41]:
		box(u,614,7,104,BLUE)
		box(u,615,2,103,OAK)
	wheel(x+27,695,22)
	box(x+4,0,12,751,BLUE)
	box(x-9,723,r.size.x+10,29,BEAM)
	box(x-10,726,r.size.x+11,5,HONEY)
	if latch.wall.collision_layer:
		for i in 4:
			box(x+i*10,y,5,r.size.y,INK)
			box(x+1+i*10,y,2,r.size.y,OAK)
		box(x,y+39,41,7,BEAM)
		box(x,y+39,39,2,HONEY)
	box(x-5,781,16,28,INK)
	box(x-1,784,8,20,BLUE)
	if latch.wall.collision_layer: box(x+1,788,6,12,HONEY)
	draw_arc(Vector2(r.end.x-11,794),8,0,TAU,24,HONEY,3,true)

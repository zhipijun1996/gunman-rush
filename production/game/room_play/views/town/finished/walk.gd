extends "mason.gd"
## Floor lips and stairs are traced from the live room, including one-way areas.
const BEDROCK := Color("181a2d")

func _draw() -> void:
	rng.seed = 817
	for row: Dictionary in session.active_document.entities.values():
		var spec: Dictionary = row.properties
		match row.definition_id:
			"terrain.polygon":
				var outline := PackedVector2Array()
				for xy: Array in spec.points: outline.append(FixedWorldProvider.point(xy))
				draw_colored_polygon(outline,BEDROCK)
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
	var y := a.y
	var w := b.x-a.x
	var d := 138.0 if w>85 else 52.0
	wash(a.x,y,w,d,Color("2c4052"),BEDROCK)
	var x := a.x
	while x<b.x:
		var span := minf(rng.randf_range(31,82),b.x-x)
		var h := d*rng.randf_range(.36,.97)
		if span<3: break
		patch([x,y,x+span,y,x+span*.9,y+h*.3,x+span*.36,y+h,x+span*.19,y+h*.45],Color("384353"),BEDROCK)
		patch([x+span*.89,y+h*.3,x+span*.5,y+h*.5,x+span*.23,y+h*.76],Color("51707655"))
		patch([x,y+6,x+span*.6,y+8,x+span*.2,y+h*.64,x,y+h*.43],Color("11203299"))
		x += span
	if w>85:
		for u in range(int(a.x+56),int(b.x-36),120):
			patch([u-28,y+9,u+18,y+9,u+39,y+57,u-23,y+135,u-16,y+60],Color("162437"),Color("181a2d00"))
			stroke(u-16,y+16,u+9,y+54,1,Color("435e6a77"))
	# Cap stones are level with the actual contact plane.
	var count := roundi(w/34)
	var step := w/count
	for i in count:
		var u := a.x+i*step
		var h := rng.randf_range(10,16)
		patch([u,y,u+step-1,y,u+step-2,y+h-2,u+step*.8,y+h,u+3,y+h-1],Color("ae8070"),SHADE)
		box(u+2,y+2,step-6,3,COPPER)
		patch([u+3,y+6,u+step*.84,y+5,u+step*.5,y+8],HAY)
		box(u,y,step,2,GOLD)
		stroke(u+4,y+.5,u+step*.82,y+.5,1,MILK)
	for i in int(w/33):
		if rng.randf()>.27: continue
		var u := rng.randf_range(a.x+7,b.x-7)
		spray(u,y+3,rng.randf_range(19,52))
		spray(u+5,y+1,rng.randf_range(8,29))

func _beam(deck: Rect2,grate: bool) -> void:
	var x := deck.position.x
	var y := deck.position.y
	var w := deck.size.x
	var h := deck.size.y
	draw_rect(deck,INDIGO)
	var n := maxi(1,roundi(w/22))
	var step := w/n
	if h>20: # Upper beams are seen from underneath.
		wash(x+2,y+4,w-4,h-7,GREEN,INDIGO)
		for i in n:
			var u := x+i*step
			stroke(u,y+4,u+step,y+h-6,4,LEAF)
			stroke(u+step,y+4,u,y+h-6,3,GREEN)
			rivet(u+step*.5,y+h-6,3)
		box(x,y+h-3,w,1,COPPER)
		return
	for i in n:
		var u := x+i*step
		var slot := absf(u+step*.5-580)<21 and y==868
		if not slot:
			wash(u+1,y+2,step-2,h-4,LEAF if grate else OAK,GREEN if grate else LOG)
			if h>=12:
				patch([u+2,y+h-3,u+2,y+4,u+step-2,y+5,u+step-7,y+7],SOOT)
				if i%3==0 or grate:
					rivet(u+step*.5,y+h*.46,1.7)
		else:
			for j in 4: box(u+4*j,y+3,2,h-5,GREEN)
		box(u,y,step,2.7,Color("9cd8b4") if grate else GOLD)
		stroke(u+2,y+.6,u+step-2,y+.6,1.1,MILK)
	if h<12: return
	if w>150:
		box(x,y+h-3,w,1,OAK)
		for u in range(int(x+12),int(x+w-18),126):
			box(u-6,y,12,h,INDIGO)
			box(u-4,y,8,h,GREEN)
			box(u-4,y,8,3,COPPER)
			rivet(u,y+h*.46)
			if (u<558 or u>606) and rng.randf()>.4:
				spray(u,y+h*.54,rng.randf_range(16,53))
				spray(u+7,y+h*.54,rng.randf_range(9,26))

func _steps(flight: Node2D) -> void:
	var start := flight.position
	var end: Vector2 = start+flight.rise_to
	var guide := Vector2.UP*29
	draw_line(start,end,INK,9,true)
	draw_line(start+Vector2.DOWN*3,end+Vector2.DOWN*3,LEAF,1.5,true)
	for i in 6:
		var at := start.lerp(end,i*.2)
		draw_line(at,at+guide,INDIGO,4,true)
		draw_line(at+Vector2.RIGHT,at+guide+Vector2.RIGHT,LEAF,1.5,true)
	draw_line(start+guide,end+guide,INDIGO,6,true)
	draw_line(start+guide,end+guide,LEAF,3.6,true)
	draw_line(start+guide+Vector2.UP,end+guide+Vector2.UP,Color("c1deba"),1.4,true)
	for i in 6:
		var u := start.lerp(end,i*.2)+guide
		rivet(u.x,u.y,3 if i in [0,5] else 1.6)
	for body in flight.get_children():
		if body is not StaticBody2D: continue
		var shape := body.get_child(0) as CollisionShape2D
		var face: Rect2 = shape.global_transform*shape.shape.get_rect()
		draw_rect(face,MILK)
		box(face.position.x,face.position.y+2,face.size.x,2,LEAF)

func _shutter() -> void:
	var open: bool = session.get_node("CourtyardShutter").collision_layer==0
	var deck := FixedWorldProvider.rect(session.active_document.entities.courtyard_turn.properties.rect)
	_beam(deck,open)
	if open:
		for x in [895,1119]: post(x,1146,1257)
		stroke(676,839,685,859,3,LOG)
		bell(685,854,11)
	else:
		wash(deck.position.x,deck.position.y+2,deck.size.x,12,RED,BERRY)
		for i in 10:
			var u := deck.position.x+10+i*22
			box(u-3,1148,6,10,LOG)
			rivet(u,1151,1.8)
		line([676,839,684,847,682,856],2.5,LOG)
		line([679,860,682,856,685,860],2,GOLD)
	for x in [966,1054]:
		stroke(x,883,x,998,4,INDIGO)
		stroke(x+1,883,x+1,998,1,OAK)
		for i in 4: rivet(x,895+i*20,1.5)
	# A cutaway of the missing spindle, hung above the descending flight.
	var p := Vector2(1010,1018)
	dot(p.x,p.y,60,INK)
	for i in 12:
		var v := Vector2.from_angle(i*PI/6)
		draw_line(p+v*50,p+v*64,LOG,13,true)
		draw_line(p+v*50,p+v*63,OAK,9,true)
		draw_line(p+v*32,p+v*42,GOLD,3.5,true)
	rim(p.x,p.y,55,7,OAK)
	rim(p.x,p.y,57,2,GOLD,3.6,5.79)
	rim(p.x,p.y,46,2,COPPER)
	dot(p.x,p.y,31,GREEN)
	for x in [1001,1019]:
		for y in [979,1032]:
			wash(x-5,y,10,24,LOG,COPPER,true)
			rivet(x,y+10)
	if open:
		wash(999,985,22,66,GREEN,LEAF,true)
		box(1006,982,8,72,MINT)
		rivet(1010,1018,13)
		dot(1010,1018,8,MILK)
		halo(1010,1018,60,Color("9cfed887"))
	else:
		for i in 5:
			box(1000,999+8*i,2,4,MILK)
			box(1018,999+8*i,2,4,MILK)
		for s in [-1,1]:
			stroke(1010-s*11,1007,1010+s*11,1029,8,INK)
			stroke(1010-s*11,1007,1010+s*11,1029,6,Color("ec5c4e"))
			stroke(1010-s*11,1005,1010+s*11,1027,1.4,ROSE)

func _east() -> void:
	var latch := session.room.get_node("Latch_d008")
	var panel := latch.wall.get_child(0) as CollisionShape2D
	var r: Rect2 = panel.global_transform*panel.shape.get_rect()
	# When unlocked the panel retracts a full opening into the fixed lintel.
	var lintel := latch.lintel.get_child(0) as CollisionShape2D
	var frame: Rect2 = lintel.global_transform*lintel.shape.get_rect()
	var x := frame.position.x
	var y := frame.end.y
	var w := frame.size.x
	var closed: bool = latch.wall.collision_layer!=0
	wash(x,frame.position.y,w,frame.size.y,INDIGO,GREEN,true)
	for u in [x+6,x+w-7]: post(u,0,y,10)
	for i in 12:
		var v := 54*i
		stroke(x+9,v,x+w-9,v+54,6,LEAF)
		stroke(x+9,v-3,x+w-9,v+51,1,COPPER)
		box(x+3,v,w-6,6,INDIGO)
		rivet(x+6,v,2.4)
	spoke(x+w*.5,y-57,22)
	board(x-12,y-28,w+13,25)
	box(x-8,y-19,w+8,4,INDIGO)
	for i in 4: spray(x-8+i*4,y-24,rng.randf_range(16,40))
	if closed:
		for i in 5:
			var u := x+i*(w-6)*.25
			box(u,y,6,r.size.y,INDIGO)
			box(u+2,y,3,r.size.y,LEAF)
			box(u+4,y,1,r.size.y,COPPER)
		# The brass ring is inset, on the far side of the bolt.
		board(x-4,y+30,w+3,14)
		box(x-6,y+22,15,33,INK)
		box(x-3,y+24,9,27,OAK)
		rivet(x+1,y+28)
		rivet(x+1,y+48)
		stroke(x+3,y+38,x+w-19,y+38,7,COPPER)
		stroke(x+3,y+36,x+w-19,y+36,2,MILK)
		dot(x+w-20,y+38,13,INDIGO)
		rim(x+w-20,y+38,10,4,GOLD)
		rim(x+w-20,y+38,11,1.5,MILK,3.6,6.1)
	else:
		rim(x+w-20,y-11,9,4,COPPER)
		rim(x+w-20,y-11,9,2,GOLD,3.6,6.1)

extends Node2D
## Read-only room projection, mounted after WorldGameHost builds the session.
## Geometry comes from actual bodies. All verbs and timing belong to the session.

const INK := Color("1b3041")
const STONE := Color("32495a")
const LIGHT := Color("fffae6")
const COOL := Color("78e7d7")
const HEAT := Color("ff8350")
const PLATE := Color("d69848")
const PRESSED := Color("ffda73")
const FONT := DemoClockworkTheme.FONT

var visit: OrdinaryRoomSession
var field: Rect2
var blocks: Array[PackedVector2Array] = []
var ledges: Array[Rect2] = []
var gates: Array[WorldElementGate] = []
var decks: Array[WorldCarrierSurface] = []
var drive: Node
var wells := {}
var fight: WorldRoomEncounter
var exit_revision := -1
var exit_locked := false
var live := Node2D.new()
var signals := Node2D.new()
var counter := Node2D.new()
var clock := 0.0

func attach(session: OrdinaryRoomSession) -> void:
	visit = session
	field = FixedWorldProvider.rect(visit.active_document.bounds)
	z_index = -6
	var room := visit.room
	# Suppress FixedWorldRoom's own timber paint only. Its actors, effects,
	# prompts and all physics nodes remain assembled and processing.
	room.self_modulate.a = 0
	visit.get_node("PassageScenery").hide()
	if visit.room_dressing:
		for piece in visit.room_dressing.get_children():
			if piece is Sprite2D or piece is Polygon2D or piece.name == &"MillCues":
				piece.hide()
	for node in room.get_children():
		if node is TerrainComposer:
			node.hide()
		elif node.has_meta(&"world_ground"):
			var box: Rect2 = node.get_meta(&"world_ground")
			if node.get_child(0).one_way_collision:
				ledges.append(box)
			else:
				blocks.append(UnderworldPolygonTerrain.rectangle_points(box))
		elif node.has_meta(&"world_ground_polygon"):
			blocks.append(UnderworldPolygonTerrain.clockwise(node.get_child(0).polygon))
	drive = visit.get_node_or_null("Carrier7")
	for node in room.element_runtime.nodes.values():
		if node is WorldElementGate:
			node.modulate.a = 0
			gates.append(node)
		elif node is WorldCarrierSurface:
			node.modulate.a = 0
			decks.append(node)
			if drive and node.has_node("Skirt"):
				# Find the physical well floor under each deck, so the skirt
				# never covers a landing nor exposes a gap beneath the plate.
				var p := to_local(node.global_position)
				var bottom := INF
				for shape in blocks:
					for i in shape.size():
						var a := shape[i]
						var b := shape[(i+1)%shape.size()]
						if a.x <= p.x and b.x > p.x:
							var y := lerpf(a.y,b.y,inverse_lerp(a.x,b.x,p.x))
							if y > p.y: bottom = minf(bottom,y)
				if is_finite(bottom): wells[node] = bottom
	for encounter in visit.encounters:
		if encounter.arena:
			fight = encounter
			break
	live.z_index = 2
	live.draw.connect(_mechanisms)
	add_child(live)
	if fight:
		# Place the extra center marker behind the player. The encounter draws
		# its own outer bell ripples above the actors even on a direct overlap.
		signals.z_index = 4
		signals.draw.connect(_signals)
		add_child(signals)
		var hud := CanvasLayer.new()
		hud.layer = 4
		add_child(hud)
		hud.add_child(counter)
		counter.draw.connect(_status)
	queue_redraw()

func _process(delta: float) -> void:
	if not visit or not visit.lifetime.active: return
	# This persistent control otherwise sits across the west bank at head
	# height. Keep its hit region and caption together below the vitals.
	var touch := visit.touch_controls
	if touch and touch.enabled:
		var top := touch.safe_bounds().position.y + touch.healing_button.size.y*2.25
		if touch.healing_button.position.y != top:
			touch.healing_button.position.y = top
			touch.queue_redraw()
	clock += delta
	live.queue_redraw()
	if fight:
		signals.queue_redraw()
		counter.queue_redraw()

func _draw() -> void:
	if not visit: return
	# Keep the coordinate grid quiet behind the playable void. A slight
	# blue-to-paper shift differentiates the roof and floor at survey scale.
	var sky := Color("bed1da")
	var paper := Color("f3eee1")
	draw_rect(field.grow(2048), STONE)
	draw_polygon(UnderworldPolygonTerrain.rectangle_points(field), PackedColorArray([sky,sky,paper,paper]))
	for x in range(int(field.position.x), int(field.end.x), 32):
		for y in range(int(field.position.y), int(field.end.y), 32):
			var p := Vector2(x,y)
			if x % 128 == 0 and y % 128 == 0:
				draw_line(p-Vector2(4,0),p+Vector2(4,0),Color(INK,.15))
				draw_line(p-Vector2(0,4),p+Vector2(0,4),Color(INK,.15))
			else:
				draw_rect(Rect2(p,Vector2.ONE),Color(INK,.17))
	for shape in blocks:
		var tones := PackedColorArray()
		for p in shape:
			var t := inverse_lerp(field.position.y,field.end.y,p.y)
			tones.append(Color("3a5364").lerp(Color("263b4e"),clampf(t,0,1)))
		draw_polygon(shape,tones)
	var edges := UnderworldPolygonTerrain.boundary(blocks)
	for edge in edges:
		var a := Vector2(edge.x,edge.y)
		var b := Vector2(edge.z,edge.w)
		var inward := -(b-a).normalized().orthogonal()
		# A thick return band would project above the sharp eave tip.
		if not (inward.y < 0 and absf(inward.x) > .01):
			draw_line(a+inward*3,b+inward*3,Color("496375") if inward.y>.70 else Color("293e51"),6)
		draw_line(a,b,INK,2,true)
	for edge in edges:
		var a := Vector2(edge.x,edge.y)
		var b := Vector2(edge.z,edge.w)
		if (b-a).normalized().x > .70:
			draw_line(a+Vector2.DOWN*2,b+Vector2.DOWN*2,LIGHT,3,true)
	for box in ledges:
		_shelf(self,box)

func _shelf(layer: Node2D, box: Rect2) -> void:
	var size := Vector2(box.size.x, minf(7,box.size.y))
	layer.draw_rect(Rect2(box.position,size),INK)
	layer.draw_rect(Rect2(box.position+Vector2(1,1),Vector2(size.x-2,3)),COOL)
	var start := box.position + Vector2(2,size.y+2)
	layer.draw_dashed_line(start,start+Vector2(size.x-4,0),Color("326a77"),2,5)

func _mechanisms() -> void:
	for deck in decks:
		if deck.collision_layer == 0: continue
		var center := to_local(deck.global_position)
		var box := Rect2(center-deck.platform_size*.5,deck.platform_size)
		if wells.has(deck):
			_lift(deck,box,wells[deck])
			continue
		if deck is WorldShotRail:
			var prev := deck.origin
			for stop in deck.stations:
				var at: Vector2 = deck.origin + stop
				if at != prev:
					live.draw_dashed_line(prev,at,Color(INK,.46),2,6,true,true)
				live.draw_circle(at,4,INK,false,2,true)
				prev = at
			for face in deck.get_children():
				if not face.has_meta("carrier_impulse_face"): continue
				var rect: Rect2 = face.get_child(0).shape.get_rect()
				rect.position += center + face.position
				live.draw_rect(rect,INK)
				live.draw_rect(rect.grow(-2),LIGHT if deck.flash_left > 0 else Color("ffb44a"))
		if deck.one_way:
			_shelf(live,box)
		else:
			live.draw_rect(box,INK)
			live.draw_rect(box.grow(-2),Color("476e81"))
			live.draw_rect(Rect2(box.position+Vector2(1,1),Vector2(box.size.x-2,3)),LIGHT)
	for gate in gates:
		_shutter(gate)

func _plate(box: Rect2, tint: Color) -> void:
	live.draw_rect(box,INK)
	live.draw_rect(box.grow(-2),tint)
	live.draw_rect(Rect2(box.position+Vector2(2,1),Vector2(box.size.x-4,3)),LIGHT)
	for dx in [-5,0,5]:
		var p := box.get_center() + Vector2(dx,1)
		live.draw_line(p-Vector2(0,2),p+Vector2(0,2),INK,2)

func _lift(deck: WorldCarrierSurface, box: Rect2, bottom: float) -> void:
	var tint := PLATE
	if deck == drive.left or deck == drive.center:
		if drive.loaded.get(deck.element_id,false): tint = PRESSED
	elif fight and fight.arena.cleared:
		tint = COOL
	if deck == drive.left:
		# Carrier7's fixed return pad shares this actuator but does not move.
		_plate(Rect2(368,622,52,12),tint)
	var skirt := Rect2(box.position.x,box.end.y,box.size.x,bottom-box.end.y)
	if skirt.has_area():
		# The well base is occupied throughout the stroke. Leave no white
		# tread beneath the cross section that could read as a second route.
		live.draw_rect(Rect2(skirt.position.x-1,bottom-1,box.size.x+2,7),STONE)
		live.draw_rect(skirt,INK)
		var inside := skirt.grow(-2)
		if inside.has_area():
			live.draw_rect(inside,Color("486174"))
			# Section lines terminate at the true deck sides and well floor.
			for i in range(12,ceili(inside.size.x+inside.size.y),14):
				var a := inside.position + Vector2(maxf(0,i-inside.size.y),minf(i,inside.size.y))
				var b := inside.position + Vector2(minf(i,inside.size.x),maxf(0,i-inside.size.x))
				live.draw_line(a,b,Color("385265"),2,true)
	_plate(box,tint)

func _shutter(gate: WorldElementGate) -> void:
	var box := gate.bounds
	var leaf := box
	var drop := gate.portcullis
	var warning := drop != null and drop.warning
	if drop:
		leaf = drop.leaf_rect()
		box.position.y = leaf.position.y
		box.size.y = drop.opening
		for node in drop.get_children():
			if node == drop.leaf or not node is StaticBody2D or not node.collision_layer: continue
			var shape := node.get_child(0) as CollisionShape2D
			live.draw_rect(shape.transform.translated(node.position)*shape.shape.get_rect(),INK)
	elif gate.body.collision_layer == 0:
		leaf.size.y = 0
	if not leaf.has_area():
		var mark := HEAT if warning else COOL
		for side in [1,-1]:
			var a := Vector2(box.position.x+2,box.position.y+2 if side == 1 else box.end.y-2)
			var b := a + Vector2(box.size.x-4,0)
			var lip := Vector2(0,7*side)
			var corners := PackedVector2Array([a+lip,a,b,b+lip])
			live.draw_polyline(corners,INK,5)
			live.draw_polyline(corners,mark,2)
		if warning:
			var mid := box.get_center()
			var start := Vector2(mid.x,box.position.y+6)
			live.draw_dashed_line(start,start+Vector2(0,box.size.y-12),HEAT,3,5)
		return
	live.draw_rect(leaf,INK)
	if leaf.size.y < 5: return
	live.draw_rect(leaf.grow(-2),Color("733e39"))
	for y in range(6,int(leaf.size.y)-9,17):
		var p := leaf.position + Vector2(3,y)
		live.draw_line(p+Vector2(0,6),p+Vector2(leaf.size.x-6,0),HEAT,5,true)
	if leaf.size.y > 30:
		var c := leaf.get_center()
		live.draw_circle(c,11,INK)
		for axis in [Vector2(5,5),Vector2(-5,5)]:
			live.draw_line(c-axis,c+axis,LIGHT,2.5,true)

func _exit_status() -> void:
	# The right passage is a travel check, not another physical shutter.
	if not visit.active_document.exits.has("d007"): return
	if exit_revision != visit.state.revision:
		exit_revision = visit.state.revision
		var state := visit.state.value
		var access := visit.content_catalog.passage_access(visit.room.room_id,"d007",state.flags,state.services.equipped)
		exit_locked = access.ok and not access.matches
	if not exit_locked: return
	var p := FixedWorldProvider.point(visit.active_document.exits.d007.point) + Vector2(-34,-40)
	signals.draw_circle(p,14,INK,true,-1,true)
	signals.draw_arc(p+Vector2(0,-2),4.5,PI,TAU,12,HEAT,2.5,true)
	signals.draw_rect(Rect2(p+Vector2(-7,-2),Vector2(14,10)),HEAT)
	signals.draw_circle(p+Vector2(0,2),1.6,INK)

func _signals() -> void:
	_exit_status()
	var arena := fight.arena
	if arena.failed or visit.state.has(fight.encounter.completion_flag): return
	if arena.cleared:
		# Preserve the actual interaction prompt and its eligibility checks.
		var at := to_local(fight.global_position)
		if not fight.hint.visible:
			var p := at + Vector2(0,-27+sin(clock*5)*2)
			signals.draw_circle(p,11,INK)
			signals.draw_polyline(PackedVector2Array([p+Vector2(-6,0),p+Vector2(-2,4),p+Vector2(6,-5)]),COOL,3,true)
			signals.draw_line(p+Vector2(0,11),at,INK,2)
		return
	# Supplement the native bell arcs at the exact warning point.
	for at in arena.warning_points:
		var r := arena.remaining/arena.warning_seconds
		signals.draw_circle(at,10,Color("782c29"),true,-1,true)
		signals.draw_arc(at,12,-PI*.5,TAU*r-PI*.5,40,HEAT,3,true)
		signals.draw_rect(Rect2(at+Vector2(-1.5,-6),Vector2(3,8)),LIGHT)
		signals.draw_circle(at+Vector2(0,5),1.7,LIGHT)

func _status() -> void:
	var arena := fight.arena
	if not visit.visible or not visit.lifetime.active or not visit.controller.active: return
	if not arena.started or arena.failed: return
	var text := ""
	var color := LIGHT
	var portion := 1.0
	if arena.cleared:
		text = "胜利已确认" if visit.state.has(fight.encounter.completion_flag) else "清场 · 待确认"
		color = COOL
	elif not arena.sealed:
		text = "落闸"
		color = HEAT
		portion = arena.drop_warning / arena.warning_seconds
	else:
		var warning := not arena.warning_points.is_empty()
		var wave := fight.next_wave + int(warning)
		text = "第 %d / %d 波" % [wave,fight.waves.size()]
		if warning:
			color = HEAT
			portion = arena.remaining / arena.warning_seconds
	var box := Rect2(roundf(get_viewport_rect().size.x*.5)-84,19,168,40)
	counter.draw_rect(box,INK)
	counter.draw_rect(Rect2(box.position+Vector2(0,37),Vector2(box.size.x*portion,3)),color)
	counter.draw_string(FONT,box.position+Vector2(0,27),text,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,22,color)

extends Node2D
## Insert a flat ground plane above the sky and below live machinery.
## Redraw moving support edges above its artwork. No physics objects here.
var session: OrdinaryRoomSession
var ink := Node2D.new()
var scenery := {}

func attach(s: OrdinaryRoomSession) -> void:
	session = s
	name = "PlayGeometry"
	z_index = -11
	s.add_child(self)
	ink.z_index = 9
	add_child(ink)
	ink.draw.connect(_moving)
	if s.active_document.get("reception",false):
		for piece in s.room_dressing.get_children():
			if piece is Sprite2D: scenery[piece] = piece.visible
		return
	# The P06 stage owns moving bells, dock boards, ferry, birds and gift.
	# The P07 deck owns load arrows and shutters. Switch only the cached
	# ground, bank and vista. Keep live paint and all handlers running.
	var tide := s.get_node_or_null("Plains06/MorningTide")
	var ground: Node2D
	if tide:
		ground = tide.stage
		scenery[tide.vista] = tide.vista.visible
	elif s.has_node("Slate7/Deck"):
		ground = s.get_node("Slate7/Deck")
		var sky := s.get_node("Slate7/Vista") as Node2D
		scenery[sky] = sky.visible
	else:
		_ordinary_layers(s)
		return
	for layer in ground.get_children():
		if layer is Sprite2D or layer is Polygon2D: scenery[layer] = layer.visible

func _ordinary_layers(s: OrdinaryRoomSession) -> void:
	var street := s.room.room_id == "P08" and s.interior_id.is_empty()
	for layer: CanvasItem in [s.get_node_or_null("PassageScenery"),s.room.get_node_or_null("TerrainComposer")]:
		if layer: scenery[layer] = layer.visible and not street
	for piece in s.room_dressing.get_children():
		if piece is Sprite2D or piece is Polygon2D: scenery[piece] = piece.visible and not street
	if street:
		# The street view paints this hardware from its live pose. Keep the
		# native collision, state, visibility flags and prompts intact.
		var latch := s.room.get_node_or_null("Latch_d008")
		if latch: latch.arch.hide()
		var lift: WorldMovingPlatform = s.room.element_runtime.nodes.get("observation_lift")
		if lift: lift.modulate.a = 0

func select(geometry: bool) -> void:
	visible = geometry
	for layer: CanvasItem in scenery: layer.visible = scenery[layer] and not geometry
	if geometry:
		queue_redraw()
		ink.queue_redraw()

func _process(_delta: float) -> void:
	if visible: ink.queue_redraw()

func _draw() -> void:
	var bounds := FixedWorldProvider.rect(session.active_document.bounds)
	draw_rect(bounds.grow(640),Color("91b9bd"))
	for body in _ground_bodies():
		_surface(body,self,false)

# AnimatableBody2D (including carrier decks) also passes "is StaticBody2D".
# Only WorldRoomAssembly's fixed rock and timber belong to the cached plane.
func _ground_bodies() -> Array[StaticBody2D]:
	var ground: Array[StaticBody2D] = []
	for body in session.room.get_children():
		if body is not StaticBody2D or body is AnimatableBody2D: continue
		if body.has_meta(&"world_ground") or body.has_meta(&"world_ground_polygon"):
			ground.append(body)
	return ground

func _moving() -> void:
	for body in _live_bodies():
		_surface(body,ink,true)

func _live_bodies() -> Array[StaticBody2D]:
	var bodies: Array[StaticBody2D] = []
	if session.room.room_id in ["P08","P09"]:
		# Includes nested stair treads, the shortcut grille, and local gates.
		for body: StaticBody2D in session.find_children("*","StaticBody2D",true,false):
			if not body.has_meta(&"world_ground") and not body.has_meta(&"world_ground_polygon"):
				bodies.append(body)
		return bodies
	var crossing := session.get_node_or_null("Plains06")
	if crossing:
		for body in crossing.get_children():
			if body is StaticBody2D: bodies.append(body)
		# Ferry replaces its carrier on reset. Read the current body each time.
		for body in crossing.ferry.get_children():
			if body is WorldCarrierSurface: bodies.append(body)
	for part in session.room.element_runtime.nodes.values():
		if part is WorldCarrierSurface:
			bodies.append(part)
		elif part is WorldElementGate:
			bodies.append_array(part.find_children("*","StaticBody2D",true,false))
	return bodies

static func _surface(body: StaticBody2D, canvas: Node2D, moving: bool) -> void:
	if not body.collision_layer: return
	for shape in body.get_children():
		if not (shape is CollisionPolygon2D or shape is CollisionShape2D) or shape.disabled: continue
		canvas.draw_set_transform_matrix(canvas.global_transform.affine_inverse()*shape.global_transform)
		if shape is CollisionPolygon2D:
			canvas.draw_colored_polygon(shape.polygon,Color("203540"))
		elif shape.shape is RectangleShape2D:
			var box: Rect2 = shape.shape.get_rect()
			var ledge: bool = shape.one_way_collision
			if moving:
				canvas.draw_rect(box,Color("73f8ea"),false,1.5)
			else:
				canvas.draw_rect(box,Color("92482e") if ledge else Color("203540"))
				canvas.draw_rect(box,Color("548588"),false,1)
			if ledge: canvas.draw_line(box.position,box.position+Vector2(box.size.x,0),Color("ffe395"),2)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

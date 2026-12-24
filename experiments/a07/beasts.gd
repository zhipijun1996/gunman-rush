extends Node2D
# A07 comparison only. Read the V45 drawing leaf and its independent remains
# sibling. Their existing accepted-hit, motion, and support owners still tick.
const FIELD := preload("res://a07/beasts/field.gdshader")
const PLUMAGE := preload("res://a07/beasts/plumage.gd")
var session: OrdinaryRoomSession
var carrier: Node
var cut := ""
var brief_remains := false
var entries := {}
var shadows: Array[Dictionary] = []

func attach(s: OrdinaryRoomSession, variant: String) -> void:
	session = s
	cut = variant
	brief_remains = OS.get_environment("A07") in ["E","F","G"]
	carrier = s.get_node("Carrier7")
	z_index = -1

func _bind(actor: EnemyActor) -> Dictionary:
	var body := actor.motor.find_child("ArticulatedBody",true,false) as PlainsRevisionVisual
	if body == null or not body.rig is PlainsActorSkin: return {}
	var original := (body.material as ShaderMaterial).shader
	(body.material as ShaderMaterial).shader = FIELD
	var plume: Node2D
	var settling: Node2D
	if cut in ["C","D"]:
		plume = PLUMAGE.new()
		plume.refined = cut == "D"
		body.add_child(plume)
	if cut == "C":
		settling = PLUMAGE.new()
		settling.hide()
		body.remains.add_child(settling)
	return {"tint":body.remains.self_modulate, "body":body, "original":original, "plume":plume, "settling":settling}

func _exit_tree() -> void:
	for entry: Dictionary in entries.values():
		if not is_instance_valid(entry.body): continue
		var body: PlainsRevisionVisual = entry.body
		if brief_remains and is_instance_valid(body.remains): body.remains.self_modulate = entry.tint
		for leaf: CanvasItem in [body,body.remains]:
			if is_instance_valid(leaf) and (leaf.material as ShaderMaterial).shader == FIELD:
				(leaf.material as ShaderMaterial).shader = entry.original
		if is_instance_valid(entry.plume): entry.plume.queue_free()
		if is_instance_valid(entry.settling): entry.settling.queue_free()

func present(t: float) -> void:
	if cut == "A": return
	shadows.clear()
	var site: WorldRoomEncounter = session.encounters[0]
	for wave: Array in site.waves:
		for id: String in wave:
			var actor: EnemyActor = session.room.enemies.get(id)
			if not is_instance_valid(actor): continue
			if not entries.has(id) or not is_instance_valid(entries[id].body):
				var binding := _bind(actor)
				if binding.is_empty(): continue
				entries[id] = binding
			_light(entries[id], t)
	queue_redraw()

func _light(entry: Dictionary, t: float) -> void:
	var body: PlainsRevisionVisual = entry.body
	var fallen := body.actor.health.terminal
	var remains := body.remains
	var leaf: Node2D = remains if fallen else body
	if not is_instance_valid(leaf) or not leaf.is_visible_in_tree(): return
	var at := session.room.to_local(leaf.global_position)
	if at.x < 720 or at.x > 1580: return
	var face := remains._face if fallen else float(body._face)
	var rest := 0.0
	if fallen:
		rest = 1.0 if remains.settled else smoothstep(.04,.68,remains.age)
	var mat := leaf.material as ShaderMaterial
	if cut == "D" and fallen:
		# D1–D4 stay on the existing death row and support. Close the wings
		# while falling, saving the flat final pose for actual ground contact.
		var column := 0
		if remains.age >= .06: column = 1
		if remains.age >= .15: column = 2
		if remains._landed and remains._contact_age >= .28: column = 3
		if remains.settled or remains.restored: column = 3
		mat.set_shader_parameter("fold_column",float(column))
		rest = maxf(rest,smoothstep(.035,.37,remains.age))
		if brief_remains:
			# Leave the fall and impact intact. Wash the grounded pose and
			# its shadow away together without changing support or persistence.
			var residue := 0.0 if remains.restored else 1.0-smoothstep(.22,.62,remains._contact_age)
			remains.self_modulate.a = entry.tint.a * residue
			if residue <= 0.: return
	var drift := at.x - at.y * .62 - 12.0 * sin(t * 1.41)
	var sun := .38 + .56 * smoothstep(492.,690.,drift) * (1.0 - smoothstep(964.,1160.,drift))
	sun += .06 * sin(drift * .046) - .26 * smoothstep(610.,680.,at.y)
	mat.set_shader_parameter("face",face)
	mat.set_shader_parameter("sun",sun)
	mat.set_shader_parameter("stillness",rest)
	mat.set_shader_parameter("glint",sin(t*3.8+at.x*.037)*36.0-11.0)
	if not fallen and entry.plume != null:
		entry.plume.paint(body,t,sun)
	elif fallen and entry.settling != null:
		entry.settling.fold(body,face)
	# Split the cast at the two shoulders of the moving deck. Each mark is
	# confined to one tread and shrinks away from its edge.
	var deck: float = carrier.center_top()
	for span: Vector3 in [Vector3(788,1030,622), Vector3(1030,1270,deck), Vector3(1270,1512,622)]:
		var height := span.z - at.y
		if height < -4.0 or height > 240.: continue
		var air := smoothstep(0.,175.,height)
		var radius := lerpf(19.,13.,air)
		var center := at.x + 3. + clampf(height * .24,0.,34.)
		var left := maxf(span.x,center-radius)
		var right := minf(span.y,center+radius)
		if right-left < 2.: continue
		var alpha := (.66-air*.49)*(1.-rest*.64)
		if fallen: alpha *= remains._fade
		if fallen and brief_remains: alpha *= remains.self_modulate.a
		var p := to_local(session.room.to_global(Vector2((left+right)*.5,span.z+.1)))
		shadows.append({"p":p, "r":(right-left)*.5, "a":alpha})

func _draw() -> void:
	for shade: Dictionary in shadows:
		draw_set_transform(shade.p,0.,Vector2(shade.r,2.9))
		for i in 4:
			draw_circle(Vector2.ZERO,1.0-i*.17,Color(.05,.032,.105,shade.a*(.19+.1*i)),true,-1.,true)

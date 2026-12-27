extends Sprite2D
## A single painted PR142 cel. The host owns the moving joints and signals.
## The hidden motor still owns all combat and accepted impact feedback.
const FIELD := preload("res://rooms/plains/p07/beasts/field.gdshader")
var rig: PlainsActorSkin
var feedback: EnemyFeedback01
var light := ShaderMaterial.new()
var current := -1

func bind(host: Node2D, actor: EnemyActor, kind: StringName) -> void:
	var body := actor.motor.find_child("ArticulatedBody", true, false) as PlainsRevisionVisual
	if body:
		feedback = body.sample
		if body.rig is PlainsActorSkin and body.rig.kind == kind:
			rig = body.rig
	if not rig: rig = PlainsActorSkin.new(kind)
	light.shader = FIELD
	material = light
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	region_enabled = true
	show_behind_parent = kind != &"diver"
	hide()
	host.add_child(self)

func select(clip: StringName, phase: float) -> int:
	var motion := clip in [&"idle", &"move"]
	var sheet := rig.motion_animation if motion else rig.animation
	# Same joint ordering as the deck's plumage. The two motion strips
	# each have eight cels, and each subsequent phase has four.
	var index := sheet.frame_index(clip, phase) + (0 if motion else 8)
	if index != current:
		current = index
		texture = sheet.atlas
		region_rect = sheet.region(clip, phase)
	return index

func place(origin: Vector2, face: float, pivot: Vector2, size: Vector2, angle: float,
		tick: int, sun: float, stillness := 0.) -> void:
	offset = -pivot
	transform = Transform2D(0., Vector2(face,1.), 0., origin) * Transform2D(angle, size, 0., Vector2.ZERO)
	light.set_shader_parameter("face", face)
	light.set_shader_parameter("sun", sun)
	light.set_shader_parameter("glint", sin(tick * .063 + origin.x * .037) * 36. - 11.)
	light.set_shader_parameter("stillness", stillness)
	light.set_shader_parameter("hit_flash", feedback.flash_strength() if feedback else 0.)
	show()

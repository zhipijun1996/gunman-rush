extends Sprite2D
## Visual-only, grounded poses. The reward service owns all flying coin units.
const SHEET := preload("res://assets/objects/chests/coin_chest_motion.png")
const DAWN_PATH := "res://assets/objects/chests/coin_chest_dawn.png"
const ROWS := {&"small":0,&"medium":1,&"large":2}
const MOUTHS := [Vector2(-1,-22),Vector2(-1,-27),Vector2(-1,-31)]
const CELL := Vector2(80,80)
const PIVOT := Vector2(40,76)
const LAST_FRAME := 6
const EFFECT_DURATION := .62
var _row := 0
var _age := -1.0
var _open := false

func configure(tier: StringName, foot: Vector2) -> void:
	assert(ROWS.has(tier),"Unknown coin chest visual tier: "+str(tier))
	_row = ROWS[tier]
	_age = -1.0
	texture = load(DAWN_PATH) if OS.get_environment("GUNMAN_CHEST_ART") == "dawn" else SHEET
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	region_enabled = true
	region_filter_clip_enabled = true
	offset = -PIVOT
	position = foot
	_set_pose(LAST_FRAME if _open else 0)
	set_meta(&"underworld_chest_open",_open)
	set_process(false)

func coin_mouth() -> Vector2:
	return position + Vector2(MOUTHS[_row])

func set_open(open: bool) -> void:
	# Repeated currency commits during a burst must not interrupt the hinge.
	if open == _open: return
	_open = open
	_age = -1.0
	set_meta(&"underworld_chest_open",open)
	_set_pose(LAST_FRAME if open else 0)
	set_process(false)
	queue_redraw()

func play_open() -> void:
	_open = true
	set_meta(&"underworld_chest_open",true)
	_age = 0.0
	_set_pose(1)
	set_process(true)
	queue_redraw()

func _set_pose(frame: int) -> void:
	region_rect = Rect2(CELL * Vector2(frame,_row),CELL)

func _process(delta: float) -> void:
	_age += delta
	if _age >= EFFECT_DURATION:
		_age = -1.0
		_set_pose(LAST_FRAME)
		set_process(false)
	elif _age < .045:
		_set_pose(1)
	elif _age < .085:
		_set_pose(2)
	elif _age < .135:
		_set_pose(3)
	elif _age < .19:
		_set_pose(4)
	elif _age < .24:
		_set_pose(5)
	else:
		_set_pose(LAST_FRAME)
	queue_redraw()

func _draw() -> void:
	# The two ground shoes share the actual locale's material. Their narrow
	# silhouette keeps the tier's native feet and engraved hasp legible.
	var bearing := 14.0 + 3.5*_row
	for side in [-1.0,1.0]:
		MechanismRegionArt.stamp(self,"mount",Vector2(float(side)*bearing,-.5),Vector2(9,3),Color(.75,.74,.68))
	if _age < .045: return
	var origin: Vector2 = MOUTHS[_row]
	# The short brass flash lights the hinge. Real units fan out from this
	# mouth and remain visible after the short, non-collectible rays fade.
	var progress := (_age-.045)/(EFFECT_DURATION-.045)
	var scale_factor := .74 + .15*_row
	PixelVfx.clip(self,&"chest-rays",origin,progress,0,Color(1,.89,.68,.74),Vector2.ONE*scale_factor)

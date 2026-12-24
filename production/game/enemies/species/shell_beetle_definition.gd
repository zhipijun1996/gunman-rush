extends EnemyDefinition
## Sight boxes at the sole, authored facing left. The low box sees the hollow
## while the upper box leaves a high crossing outside the startle response.
@export var low_sight: Rect2
@export var high_sight: Rect2
@export var hop_seconds: float
@export var drop_seconds: float
@export var stride: float
@export var tuck_seconds: float
@export var peek_seconds: float
@export var exposed_height: float
@export var horn_size: Vector2

func is_valid() -> bool:
	if not super.is_valid() or behavior_id != &"shell_beetle" or faction != &"wildlife": return false
	for box: Rect2 in [low_sight, high_sight]:
		if not box.is_finite() or not box.has_area(): return false
	for value: float in [hop_seconds,drop_seconds,stride,patrol_speed,tuck_seconds,peek_seconds,exposed_height,horn_size.x,horn_size.y]:
		if not is_finite(value) or value <= 0: return false
	return peek_seconds < tuck_seconds and exposed_height < collision_size.y and horn_size.y <= exposed_height

func horn_rect(facing: int) -> Rect2:
	var x := collision_size.x * 0.5
	return Rect2(Vector2(x if facing > 0 else -x - horn_size.x, -exposed_height), horn_size)

static func valid_escape_path(path: Variant) -> bool:
	if not path is Array or path.size() != 4: return false
	var last := Vector2.ZERO
	var direction := 0
	for index: int in path.size():
		var raw: Variant = path[index]
		if not raw is Array or raw.size() != 2: return false
		for value: Variant in raw:
			if not (value is int or value is float) or not is_finite(float(value)) or absf(float(value)) > 1e6: return false
		var at := Vector2(raw[0],raw[1])
		if index == 0: direction = int(signf(at.x))
		if (at.x - last.x) * direction <= 0: return false
		if index % 2 == 0:
			if at.y != last.y: return false
		elif at.y <= last.y:
			return false
		last = at
	return true

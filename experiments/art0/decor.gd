extends Node2D

const BACK := Color("22252a")
const SOFT := Color("555e69")
const LINE := Color("8a96a2")
const BRIGHT := Color("d5dfe7")
const AIR := Color("b8cbdd")
const LOOT := Color("70e5cb")
const INK := Color("15191f")
var host
var plan: Dictionary
var surface: Node2D
var jewel: Node2D

func setup(root_node) -> void:
	host = root_node
	plan = host.plan
	z_index = -5
	surface = load("res://art0/decor_surface.gd").new()
	surface.setup(plan)
	surface.z_index = 3
	add_child(surface)
	jewel = Node2D.new()
	jewel.position = Vector2(plan.prize[0], plan.prize[1])
	jewel.z_index = 4
	jewel.draw.connect(_treasure)
	add_child(jewel)
	queue_redraw()

func _arrow(p: Vector2, axis: Vector2, span: float, tint: Color, width := 2.5) -> void:
	var wing := axis.orthogonal() * span
	var tip := p + axis * span * 0.4
	var tail := p - axis * span * 0.4
	draw_polyline(PackedVector2Array([tail + wing, tip, tail - wing]), tint, width, true)

func _label(p: Vector2, glyph: String, tint: Color, size := 18) -> void:
	var font := ThemeDB.fallback_font
	var offset := font.get_ascent(size) - font.get_descent(size)
	draw_string(font, p + Vector2(-20, offset * 0.5), glyph, HORIZONTAL_ALIGNMENT_CENTER, 40, size, tint)

func _opening(n: int, origin: Vector2, outward: Vector2, span: float) -> void:
	var cross := outward.orthogonal() * span * 0.5
	# Narrow bands fade toward the playable space.
	for i in 24:
		var p := origin - outward * (3.0 + 6.0 * i)
		draw_line(p - cross, p + cross, Color(BRIGHT, 0.17 * pow(1.0 - i / 24.0, 2)), 6)
	var center := origin - outward * 44
	draw_circle(center, 16, BACK)
	draw_circle(center, 16, BRIGHT, false, 1.75, true)
	_label(center, str(n), BRIGHT, 21)
	_arrow(origin - outward * 13, outward, 9, BRIGHT, 3)

func _hook(p: Vector2) -> void:
	draw_circle(p, 18, Color(AIR, 0.09))
	draw_circle(p, 11, INK)
	draw_arc(p, 10, -PI * 0.24, PI * 1.24, 30, AIR, 3.5, true)
	draw_circle(p, 3, AIR)
	draw_line(p + Vector2(0, -9), p + Vector2(0, -17), AIR, 3)

func _branches() -> void:
	for row in plan.hooks:
		_hook(Vector2(row[0], row[1]))
	var first: Array = plan.hooks.front()
	var last: Array = plan.hooks.back()
	for x in [first[0], last[0]]:
		_label(Vector2(x, first[1] + 36), "H", AIR)
	var shaft: Array = plan.shaft
	for i in 2:
		var x := float(shaft[0]) + i * float(shaft[2])
		var d := 1 - 2 * i
		var y := float(shaft[3]) + (90 if i == 0 else 0)
		for j in range(70, int(y), 28):
			draw_line(Vector2(x, j), Vector2(x + d * 9, j - 6), LINE, 2.5, true)
		var marker := Vector2(x + d * 35, maxf(y - 22, 688))
		_label(marker, "W", AIR)
		_arrow(marker + Vector2.UP * 20, Vector2.UP, 8, AIR)
		_arrow(marker + Vector2.UP * 30, Vector2.UP, 8, SOFT)

func _ledge(row: Array) -> void:
	var a := Vector2(row[0], row[1])
	var b := a + Vector2.RIGHT * float(row[2])
	draw_line(a + Vector2.DOWN * 5, b + Vector2.DOWN * 5, Color(AIR, 0.14), 10)
	draw_line(a + Vector2.DOWN * 1.5, b + Vector2.DOWN * 1.5, AIR, 3)
	for p in [a + Vector2.RIGHT * 2, b + Vector2.LEFT * 2]:
		draw_line(p, p + Vector2.DOWN * 9, AIR, 4)
	for i in roundi(a.distance_to(b) / 90):
		_arrow(a.lerp(b, (i + 0.5) / roundi(a.distance_to(b) / 90)) + Vector2.DOWN * 11, Vector2.UP, 5, AIR, 1.8)

func _lane() -> void:
	var path := PackedVector2Array()
	for p in plan.track:
		path.append(Vector2(p[0], p[1]))
	var footprint := PackedVector2Array()
	for p in path:
		footprint.append(p + Vector2.DOWN * 34)
	draw_polyline(footprint, Color("161a1f"), 66, true)
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		draw_dashed_line(a, b, LINE, 2.5, 7, true, true)
		if a.y != b.y:
			for p in [a, b]:
				draw_circle(p, 6, INK)
				draw_circle(p, 4, BRIGHT, false, 2, true)
			continue
		if a.distance_to(b) < 280:
			continue
		var d := 1.0 if a.x < plan.prize[0] else -1.0
		var turn := b if d > 0 else a
		var up := Vector2(d, -1).normalized()
		for j in 3:
			_arrow(turn + Vector2(-d * 26, -67) + up * j * 14.0, up, 12, SOFT.lerp(AIR, j * 0.48), 3)
		var peak: Array = plan.summits[0 if d > 0 else 1]
		var lip := Vector2(peak[0] if d > 0 else peak[0] + peak[2], peak[1])
		for j in 3:
			draw_circle(lip + Vector2(-d * (j * 12 + 8), 0), 2.7 - j * 0.45, LINE)
	for niche in plan.pockets:
		var p := Vector2(niche[0] + niche[2] * 0.5, niche[1] - 30)
		var d := -1.0 if p.x < plan.prize[0] else 1.0
		for j in 3:
			_arrow(p + Vector2.RIGHT * d * j * 12, Vector2.RIGHT * d, 7, SOFT, 2)

func _treasure() -> void:
	var p := Vector2.ZERO
	jewel.draw_line(p + Vector2(-18, 12), p + Vector2(18, 12), LOOT, 3)
	if host.collected:
		return
	for i in 8:
		jewel.draw_circle(p, 12 + 4 * i, Color(LOOT, 0.035))
	var gem := PackedVector2Array([Vector2(0, -13), Vector2(11, 0), Vector2(0, 12), Vector2(-11, 0), Vector2(0, -13)])
	jewel.draw_polyline(gem, INK, 5, true)
	jewel.draw_colored_polygon(gem, LOOT)
	jewel.draw_circle(p, 4, INK)
	jewel.draw_circle(p, 2, Color.WHITE)

func _draw() -> void:
	if plan.is_empty():
		return
	draw_rect(Rect2(-100, -100, 3150, 1900), BACK)
	_opening(1, Vector2(1062, 1700), Vector2.DOWN, 75)
	_opening(2, Vector2(2950, 701), Vector2.RIGHT, 302)
	_opening(3, Vector2(1250, 0), Vector2.UP, 350)
	_opening(4, Vector2(0, 671.5), Vector2.LEFT, 193)
	# An unobstructed reading of the return gap from either summit.
	var gap := Vector2(plan.prize[0], plan.summits[0][1] - 38)
	for d in [-1, 1]:
		for i in 2:
			_arrow(gap + Vector2.RIGHT * d * (26 + 12 * i), Vector2.RIGHT * d, 8, LINE if i else SOFT)
	draw_dashed_line(gap + Vector2.LEFT * 15, gap + Vector2.RIGHT * 15, SOFT, 2, 6)
	# Inside the bends the next takeoff is above the character.
	for p in [Vector2(558, 1440), Vector2(922, 1240), Vector2(1112, 1010)]:
		for i in 2:
			_arrow(p + Vector2(7, -7) * i, Vector2(1, -1).normalized(), 8, LINE if i else SOFT, 2)
	_branches()
	_lane()
	for row in plan.ledges:
		_ledge(row)
	jewel.queue_redraw()

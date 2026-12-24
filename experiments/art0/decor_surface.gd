extends Node2D

# Reconstruct exposed edges from the union of the collision rectangles. A shared
# edge between adjoining boxes should never be mistaken for another step.
const BODY := Color("363b43")
const RIM := Color("d6dce1")
const BORDER := Color("12151a")
const SIDE := Color("838c96")
const BASE := Color("656d77")
var boxes: Array[Rect2] = []
var vents: Array[Rect2] = []
var edges: Array = [[], [], [], []]

func setup(plan: Dictionary) -> void:
	var xs := []
	var ys := []
	for row in plan.ground:
		var r := Rect2(row[0], row[1], row[2], row[3])
		boxes.append(r)
		for x in [r.position.x, r.end.x]:
			if x not in xs:
				xs.append(x)
		for y in [r.position.y, r.end.y]:
			if y not in ys:
				ys.append(y)
	# Cut viewing slits through the four masses crossed by the beast.
	for peak in plan.summits:
		vents.append(Rect2(peak[0] + 12, plan.prize[1] - 48, peak[2] - 24, 90))
	for i in 2:
		var x := float(plan.banks[i])
		vents.append(Rect2(x + (-108 if i == 0 else 12), plan.track.front()[1] - 38, 96, 86))
	xs.sort()
	ys.sort()
	_scan(xs, ys, true)
	_scan(ys, xs, false)

func _inside(point: Vector2) -> bool:
	for box in boxes:
		if box.has_point(point):
			return true
	return false

func _scan(along: Array, across: Array, horizontal: bool) -> void:
	var tangent := Vector2.RIGHT if horizontal else Vector2.DOWN
	var normal := Vector2.DOWN if horizontal else Vector2.RIGHT
	for level in across:
		var prev := -1
		var start: Vector2
		for i in along.size():
			var here := tangent * float(along[i]) + normal * float(level)
			var side := -1
			if i + 1 < along.size():
				var mid := here + tangent * float(along[i + 1] - along[i]) * 0.5
				var before := _inside(mid - normal * 0.1)
				var after := _inside(mid + normal * 0.1)
				if before != after:
					side = (0 if after else 2) if horizontal else (3 if after else 1)
			if prev != side:
				if prev >= 0:
					edges[prev].append([start, here])
				start = here
				prev = side

func _mass(r: Rect2) -> void:
	var cut := Rect2()
	for slot in vents:
		if slot.intersects(r):
			cut = slot.intersection(r)
			break
	if not cut.has_area():
		draw_rect(r, BODY)
		return
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, cut.position.y - r.position.y), BODY)
	draw_rect(Rect2(r.position.x, cut.end.y, r.size.x, r.end.y - cut.end.y), BODY)
	draw_rect(Rect2(r.position.x, cut.position.y, cut.position.x - r.position.x, cut.size.y), BODY)
	draw_rect(Rect2(cut.end.x, cut.position.y, r.end.x - cut.end.x, cut.size.y), BODY)

func _draw() -> void:
	for box in boxes:
		_mass(box)
	for span in edges[2]:
		var a: Vector2 = span[0]
		var b: Vector2 = span[1]
		if a.y < 1700:
			draw_line(a + Vector2.UP * 10, b + Vector2.UP * 10, Color("3d434b"), 20)
	for span in edges[0]:
		var a: Vector2 = span[0]
		var b: Vector2 = span[1]
		if a.y > 0:
			draw_line(a + Vector2.DOWN * 16, b + Vector2.DOWN * 16, Color("3e454d"), 32)
			draw_line(a + Vector2.DOWN * 11, b + Vector2.DOWN * 11, Color("4b535d"), 22)
	for vent in vents:
		draw_rect(vent.grow(2), Color("535b64"), false, 4)
		draw_rect(vent, BORDER, false, 3)
		draw_rect(vent, Color(BORDER, 0.28))
		var slots := roundi(vent.size.x / 16)
		for j in range(1, slots):
			var a := vent.position + Vector2.RIGHT * vent.size.x * j / slots
			var b := a + Vector2.DOWN * vent.size.y
			draw_line(a, b, BORDER, 6)
			draw_line(a, b, Color("484f58"), 3)
	for side in [2, 1, 3, 0]:
		var offset: Vector2 = [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT][side]
		for span in edges[side]:
			var a: Vector2 = span[0]
			var b: Vector2 = span[1]
			if (a.y == b.y and (a.y <= 0 or a.y >= 1700)) or (a.x == b.x and (a.x <= 0 or a.x >= 2950)):
				continue
			if side == 0:
				draw_line(a + offset * 6.5, b + offset * 6.5, Color("59606a"), 7)
				draw_line(a + offset * 4.5, b + offset * 4.5, BORDER, 3)
				draw_line(a + offset * 1.5, b + offset * 1.5, RIM, 3)
				var n := floori(a.distance_to(b) / 22)
				for i in n:
					var p := a.lerp(b, (i + 0.5) / n)
					draw_line(p + Vector2(-3, 10), p + Vector2(1, 6), Color("424850"), 2, true)
			else:
				draw_line(a + offset * 3, b + offset * 3, Color("30353c"), 6)
				draw_line(a + offset, b + offset, BASE if side == 2 else SIDE, 2)

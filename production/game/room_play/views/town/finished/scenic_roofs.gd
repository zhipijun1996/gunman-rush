extends "paint.gd"
## The valley is made of two terraces. The cypresses, dormers and flues
## resolve separately as the player moves past a gap between workshops.
const BANK := preload("res://rooms/plains/p06/visual/bank0.png")

func _draw() -> void:
	rng.seed = 638
	for depth in 2:
		var x := -215.
		while x < 3060:
			var y: float = 672. + sin(.0064*x + depth*4)*26 + 76*depth + r(-27,25)
			var size: float = r(.34, .64)+depth*.41
			place(x, y, 0, size)
			var tint := Color("b49896") if depth == 0 else Color("a1868e")
			if chance(.29):
				_cypress(tint)
			else:
				_roof(tint, chance(.092))
			x += r(73,139)*size
			reset()
		wash(-215, 552+depth*115, 3350, 218, "ffe2bc00", "ffdbb4f6")
	draw_texture_rect(BANK, Rect2(-281, 540, 3500, 776), false, Color("f8f7ffb6"))
	wash(-215, 742, 3350, 147, "ffc09d00", "5c6a74")
	for mark in [316, 875, 1470, 1980, 2560]:
		glow(Vector2(mark, 748), 236, "ffe6b8", .46)

func _cypress(tint: Color) -> void:
	for i in 4:
		var a := Vector2(21*i, 373)
		var tip := a-Vector2(3, r(410,465))
		slash(a, tip, r(16,25), tint)
		for j in 11:
			var b := a.lerp(tip, r(.18, .87))
			slash(b+Vector2(1, -25), b+Vector2(7, 35), r(5,8), tint.lerp(Color("ffdeb0"), .16))

func _roof(tint: Color, tower: bool) -> void:
	if tower: _spire(tint)
	var span: float = 32 if tower else r(38,78)
	var h: float = 65 if tower else r(22,53)
	var light := tint.lerp(Color("ffe0ad"),.32)
	wash(-span, 0, span*2, 180, light, "f3c598")
	box(-span, 0, span*.66, 133, fade(tint, .65))
	box(-span, 0, span*2, 7, fade(tint, .7))
	for k in range(-1,2):
		for j in 2:
			var u := span*.69*k
			var v := 18.+j*34
			var c: Color = mix(tint,"ffe8b1",.64 if chance(.55) else .08)
			box(u-5, v, 11, 17, c)
			box(u, v, 1.4, 17, light)
			box(u-5, v+6, 11, 1.4, light)
	var w := 0.0 if tower else span*.58
	var dark := tint.darkened(.05)
	pane([-span-9,1, -w,-h, w,-h, span+9,1], dark)
	pane([w,-h, span+9,1, span*.1,1], light)
	if tower: return
	for i in 4:
		var rise := -h*(.19+i*.16)
		var d := lerpf(span,w,-rise/h)
		l(Vector2(-d, rise), Vector2(d, rise), fade(light, .36), r(.4, 1.7))
	box(-span*.69, -h-11, 11, h*.7, tint)
	box(-span*.69-2, -h-11, 15, 4, light)
	pane([-10,-9, 0,-32, 11,-9], light)
	box(-2, -18, 5, 9, tint)

func _spire(tint: Color) -> void:
	# Copper spire, vane, two small windows and a band of reflected light.
	box(-23,-120,46,87,tint)
	box(1,-120,21,84,mix(tint,"ffd598",.42))
	for u in [-12,9]:
		box(u-5, -100, 10, 23, tint.darkened(.14))
		dot(Vector2(u, -100), 5, tint.darkened(.14))
	for v in [-118,-73]:
		box(-30, v, 59, 6, tint.darkened(.08))
		box(-30, v, 59, 2, "ffda9f")
	curve([0,-107,0,-207], tint, 2)
	pane([-31,-118, 1,-189, 31,-118], tint)
	pane([0,-118, 1,-189, 31,-118], mix(tint, "fdd89e", .54))
	pane([1,-206, -37,-198, -6,-196, 1,-197], mix(tint,"ed8465",.44))

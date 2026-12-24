extends Node2D
## Feet are the origin. Only the face and the clothes follow the weight shift.
const INK := Color("233345")
const JAM := Color("893947")
const RED := Color("df453c")
const TEAL := Color("248478")
const BLUE := Color("48658a")
const PLUM := Color("754462")
const SKIN := Color("ffa978")
const OCHRE := Color("d58137")
const GOLD := Color("ffc55e")
const PAPER := Color("fff2c9")
const SAGE := Color("9fd6a7")
const WHITE := Color("fffbee")

enum Style { MIRA, KERCHIEF, KID, COOK, CAP, SMITH, BRAID, HOOD }

func place(x: float, y: float, side := 1.0, size := 1.0, tilt := 0.0) -> void:
	draw_set_transform(Vector2(x, y), tilt, Vector2(side * size, size))

func spot(at: Vector2, radius: float, color: Color, outline := 0.0) -> void:
	if outline > 0:
		draw_circle(at, radius + outline, INK, true, -1, true)
	draw_circle(at, radius, color, true, -1, true)

func stroke(points: PackedVector2Array, width: float, color: Color, outline := 0.0) -> void:
	if outline > 0:
		draw_polyline(points, INK, width + 2 * outline, true)
	draw_polyline(points, color, width, true)

func patch(points: PackedVector2Array, color: Color, outline := 0.0) -> void:
	draw_colored_polygon(points, color)
	if outline > 0:
		points.append(points[0])
		draw_polyline(points, INK, outline, true)

func sleeve(base: Vector2, hand: Vector2, color: Color, bend := 5.0) -> void:
	var elbow := (base + hand) * .5 + Vector2(0, bend)
	stroke([base, elbow, hand], 5, color, 1.6)
	spot(hand, 3.4, SKIN, 1.4)
	spot(hand - Vector2(1, 1), 1.5, PAPER)

func person(style: Style, coat: Color, sway: Vector2, beat: float, happy := false) -> void:
	var neck := Vector2(0, -28) + sway
	var face := neck + Vector2(1, -9)
	var wide := style == Style.COOK or style == Style.SMITH
	var hem := 12 if wide else 9
	stroke([Vector2(-13, -1), Vector2(13, -1)], 2, Color(INK, .5))
	for side in [-1, 1]:
		var ankle := Vector2(side * 6, -3)
		stroke([ankle, Vector2(3 * side, -15)], 6, INK)
		stroke([ankle - Vector2(2, 0), ankle + Vector2(5, 0)], 5, INK)
		spot(ankle + Vector2(2, -1), 1.3, GOLD)
	if style == Style.MIRA or style == Style.BRAID:
		for k in 4:
			var hair := face + Vector2(-10 - k + sin(beat + k * .6), k * 4)
			spot(hair, 4.6 - .48 * k, JAM if style == Style.MIRA else INK, 1.4)
		spot(face + Vector2(-14, 16), 2.8, RED, 1.2)
	patch([Vector2(-hem, -9), neck + Vector2(-7, 0), neck + Vector2(6, -2),
			Vector2(hem, -10), Vector2(4, -8)], coat, 2)
	stroke([neck - Vector2(5, 0), Vector2(3 - hem, -13)], 1.6, PAPER)
	if style == Style.COOK or style == Style.SMITH or style == Style.MIRA:
		patch([neck + Vector2(-3, 2), neck + Vector2(4, 2), Vector2(8, -11),
				Vector2(-4, -11)], JAM if style == Style.SMITH else PAPER)
	stroke([Vector2(1 - hem, -16), Vector2(hem - 1, -17)], 3, INK)
	spot(Vector2(3, -17), 1.5, GOLD)
	stroke([neck - Vector2(8, 0), neck + Vector2(1, 2), neck + Vector2(8, 0)],
			4, RED if coat != RED else GOLD, 1)
	spot(face, 10.8, INK)
	spot(face + Vector2(2, 1), 8.3, SKIN)
	spot(face + Vector2(-6, 2), 2.4, SKIN)
	spot(face + Vector2(9, 2), 2.4, SKIN)
	spot(face + Vector2(-2, 3), 2, RED)
	if happy or fposmod(beat, 11.0) < .25:
		stroke([face + Vector2(0, 1), face + Vector2(2, -1), face + Vector2(4, 1)], 1.8, INK)
	else:
		stroke([face + Vector2(2, -1.6), face + Vector2(2, 1.8)], 2.6, INK)
	spot(face + Vector2(8, 0), 1.3, INK)
	stroke([face + Vector2(2, 4), face + Vector2(4, 5), face + Vector2(7, 4)], 1.3, JAM)
	match style:
		Style.MIRA:
			spot(face + Vector2(-6, -9), 8, RED, 1.7)
			spot(face + Vector2(0, -8), 7, RED, 1.7)
			stroke([face + Vector2(-11, -4), face + Vector2(14, -6)], 4, RED, 1.5)
			stroke([face + Vector2(-9, -13), face + Vector2(-5, -14)], 2, PAPER)
			spot(face + Vector2(-7, -5), 3, GOLD, 1)
			spot(face + Vector2(-7, 5), 2.1, GOLD, 1)
		Style.KID, Style.KERCHIEF:
			var cloth := GOLD if style == Style.KID else TEAL
			patch([face + Vector2(-14, 4), face + Vector2(-9, -10), face + Vector2(1, -13),
					face + Vector2(10, -6), face + Vector2(-3, -3)], cloth, 1.7)
			spot(face + Vector2(-13, 0), 3, cloth, 1.3)
			stroke([face + Vector2(-7, -9), face + Vector2(-1, -11)], 2, PAPER)
		Style.COOK:
			spot(face + Vector2(-10, -9), 6, PAPER, 1.7)
			spot(face + Vector2(-2, -6), 7.4, PAPER, 1.6)
			stroke([face + Vector2(-9, -2), face + Vector2(10, -4)], 4, PAPER, 1)
			draw_arc(face + Vector2(3, 1), 3, 0, TAU, 12, INK, 1.3, true)
		Style.SMITH:
			spot(face + Vector2(-4, -11), 5.2, JAM, 1.6)
			stroke([face + Vector2(-10, -5), face + Vector2(9, -7)], 5, OCHRE, 1)
			for x in [0, 8]:
				spot(face + Vector2(x, -7), 3.1, SAGE, 1.5)
		Style.BRAID:
			spot(face + Vector2(-6, -7), 5, JAM)
			stroke([face + Vector2(-10, -3), face + Vector2(5, -9)], 3, PAPER)
			draw_arc(face + Vector2(2, 1), 3.8, 0, TAU, 12, INK, 1.5, true)
		Style.HOOD:
			draw_arc(face, 10, 2.05, 6.1, 20, INK, 8, true)
			draw_arc(face, 10, 2.05, 6.1, 20, coat, 5, true)
		Style.CAP:
			spot(face + Vector2(-2, -7), 6.5, coat, 1.6)
			stroke([face + Vector2(-10, -4), face + Vector2(13, -6)], 4, coat, 1.4)

func bread(x: float, y: float, size := 1.0, tilt := 0.0) -> void:
	place(x, y, 1, size, tilt)
	patch([Vector2(-12, 0), Vector2(-9, -5), Vector2(-4, -7), Vector2(6, -7),
			Vector2(11, -4), Vector2(13, 0), Vector2(10, 5), Vector2(-9, 5)], OCHRE, 2.2)
	stroke([Vector2(-10, 0), Vector2(-7, -3), Vector2(5, -4), Vector2(10, -1)], 4, GOLD)
	for i in [-6, 0, 6]:
		stroke([Vector2(i - 1, -5), Vector2(i + 1, 0)], 2.4, WHITE)

func bell(x: float, y: float, size := 1.0, tilt := 0.0) -> void:
	place(x, y, 1, size, tilt)
	spot(Vector2(0, -6), 2, GOLD, 1.6)
	spot(Vector2(0, 6), 2.5, GOLD, 1.6)
	patch([Vector2(-8, 4), Vector2(-5, -4), Vector2(0, -6), Vector2(5, -4), Vector2(8, 4)], GOLD, 2)
	stroke([Vector2(-4, 1), Vector2(-2, -3)], 2.6, PAPER)

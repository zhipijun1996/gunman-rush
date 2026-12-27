extends "p14_ink.gd"
## Keep the five cut edges tied to the upper contour of quay.
var quay := PackedVector2Array()

func _draw() -> void:
	_tree()
	_gate()
	draw_colored_polygon(quay,Color("182939"))
	patch([0,733,115,706,212,725,395,812,654,716,862,717,1078,774,974,950,0,950],Color("142433"))
	patch([406,872,571,776,693,755,773,780,656,792],Color("1c3040"))
	for i in range(0,10,2):
		var a := quay[i]
		var b := quay[i+1]
		if i == 8: _bridge(a,b)
		else: _soil(a,b)

func _tree() -> void:
	for i in 3:
		var p := Vector2(71+i*28,348-i*31)
		draw_arc(p,38+i*8,-1.31,1.52,27,Color("42654e"),3,true)
		for j in 4:
			var knot := p+Vector2.from_angle(j*.32)*(38+i*8)
			draw_set_transform(knot,j*.29)
			patch([-3,0,-1,-6,6,-11,5,-4],Color("618458"))
			draw_set_transform(Vector2.ZERO)
	patch([-20,414,65,369,94,338,142,332,122,326,174,289,242,279,194,265,132,270,218,219,266,215,239,198,272,189,199,161,113,188,115,-8,-20,-8],Color("6a9955"))
	patch([-20,401,55,362,111,301,185,300,157,285,108,291,167,243,107,256,194,204,249,191,176,181,115,207,156,152,81,169,61,0,-20,0],Color("356854"))
	patch([-20,371,82,326,67,315,121,275,54,291,84,224,139,235,183,212,120,208,157,194,52,208,82,100,129,63,91,-12,-20,-12],Color("204550"))
	patch([-20,333,38,324,71,286,16,304,36,216,22,123,61,39,54,0,-20,0],INK)
	for x in [48,71,127,149,167,190,244]:
		var y: float = 405-x*.48+22*cos(x)
		draw_set_transform(Vector2(x,y),cos(x)*.8)
		patch([-7,1,-1,-2,8,0,0,3],Color("9dae55"))
	draw_set_transform(Vector2.ZERO)

func _gate() -> void:
	var arch := Vector2(1040,426)
	for r in [372,413]:
		draw_arc(arch,r,4.72,6.05,80,IRON,21,true)
		draw_arc(arch,r-10,4.72,6.05,80,BRASS,3,true)
	for i in 10:
		var dir := Vector2.from_angle(4.73+i*.14)
		draw_line(arch+dir*370,arch+dir.rotated(.12)*413,IRON,8,true)
	patch([935,-20,1550,-20,1550,325,1412,325,1371,223,1311,152,1221,81,1122,44,935,22],INK)
	for i in 8:
		var x := 1303+i*30
		draw_rect(Rect2(x,113+15*i,19,82),IRON)
		draw_rect(Rect2(x,113+15*i,3,82),BRASS)
		draw_rect(Rect2(x-6,189+15*i,36,11),INK)
	draw_rect(Rect2(1391,308,135,23),INK)
	for i in 4:
		draw_rect(Rect2(1391+31*i,316,22,6),IRON)
	draw_rect(Rect2(1391,329,135,3),BRASS)
	for i in 3:
		var pin := Vector2(1440+i*30,320)
		draw_arc(pin,97+i*18,1.50,3.3,40,INK,3,true)
	# The railing recedes behind the actor. No ledge over either gap.
	for x in range(976,1510,64):
		draw_rect(Rect2(x,473,7,45),Color("50616a"))
		draw_rect(Rect2(x-2,476,11,4),Color("8d7561"))
	draw_rect(Rect2(971,478,538,6),Color("495c67"))
	draw_rect(Rect2(970,478,538,1),Color("af8a65"))
	draw_rect(Rect2(970,500,538,2),Color("465864"))
	wash(Rect2(971,461,550,61),Color("fed18100"),Color("ffc87742"))

func _soil(a: Vector2, b: Vector2) -> void:
	var length := b.x-a.x
	draw_set_transform(a)
	wash(Rect2(0,0,length,727-a.y),Color("36535a"),Color("182939"))
	var count := ceili(length/55)
	for i in count:
		var width := length/count
		draw_set_transform(a+Vector2(i*width,0))
		var h := 52+25*sin(i*2.34+a.y)
		patch([0,6,width,7,width,h,18,h+13,0,h],Color("293d47"))
		patch([1,6,width-2,4,width-4,h*.58,17,h*.69,11,h,2,h*.83],Color("715447"))
		patch([0,5,width,6,width,20,width*.55,32,12,23,0,44],Color("906348"))
		patch([1,31,4,61,7,43,10,37,7,17],Color("493d3b"))
		patch([0,4,width,7,width,16,width*.44,20,0,17],Color("638048"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(a,Vector2(length,8)),Color("91ac4f"))
	draw_rect(Rect2(a,Vector2(length,3)),HONEY)

func _bridge(a: Vector2, b: Vector2) -> void:
	var length := b.x-a.x
	draw_set_transform(a)
	draw_rect(Rect2(0,0,length,104),INK)
	for i in 7:
		var x := i*81
		draw_rect(Rect2(x,8,78,17),Color("925c47"))
		draw_rect(Rect2(x,8,78,3),BRASS)
		for j in [9,68]:
			bolt(Vector2(x+j,17),3,INK,Color("ae7451"))
		draw_rect(Rect2(x+6,37,70,55),Color("162636"))
		draw_line(Vector2(x+5,91),Vector2(x+76,36),Color("294754"),9,true)
		draw_rect(Rect2(x+6,37,70,4),IRON)
	draw_rect(Rect2(0,0,length,4),HONEY)
	draw_rect(Rect2(0,0,5,108),Color("b78255"))
	patch([0,99,223,99,148,164,148,482,98,482,98,160,0,146],Color("203d50"))
	for shade: Color in [Color("573e3b"),Color("986149"),Color("be7f55")]:
		var width := 21 if shade == Color("573e3b") else 15 if shade == Color("986149") else 4
		draw_line(Vector2(11,127),Vector2(75,127),shade,width)
		draw_arc(Vector2(75,171),44,-PI*.5,0,32,shade,width,true)
		draw_line(Vector2(119,171),Vector2(119,495),shade,width)
	for y in [177,258,339,420]:
		draw_rect(Rect2(100,y,38,14),INK)
		draw_rect(Rect2(100,y,38,3),IRON)
	draw_set_transform(Vector2.ZERO)

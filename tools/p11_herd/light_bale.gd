extends RefCounted
## The last bundle on the stack travels with the carrier. Reed ties bite into
## its flared seed heads. The other side shows the brighter cut stalks.
const TWINE = Color("2c3850")
const CHAFF = [Color("a05144"), Color("d57c51"), Color("efb366"), Color("ffdd86")]

static func draw(n: CanvasItem, center: Vector2, angle := 0., opacity := 1., variation := 0) -> void:
	if opacity <= .001: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1689 + variation
	var stored := variation != 0
	var glint := .17 if stored else 1.
	n.draw_set_transform(center,angle)
	n.draw_colored_polygon([Vector2(-31,-9),Vector2(-22,-14),Vector2(-5,-13),Vector2(1,-15),
			Vector2(19,-14),Vector2(28,-12),Vector2(30,4),Vector2(27,14),Vector2(-23,15),
			Vector2(-30,11),Vector2(-26,9),Vector2(-32,5),Vector2(-28,0)],Color("482d40",opacity))
	n.draw_colored_polygon([Vector2(-29,-7),Vector2(-17,-13),Vector2(22,-12),Vector2(28,-7),
			Vector2(27,10),Vector2(7,12),Vector2(-23,10)],Color("b56143",opacity))
	for i in 15:
		var y := 10.5-i*1.52
		var tip := Vector2(rng.randf_range(23,31),y-rng.randf_range(0,2))
		var head := Vector2(rng.randf_range(-34,-20),y+rng.randf_range(-3.5,3))
		var mid := Vector2(rng.randf_range(-8,10),y+1.2)
		var straw := Color(CHAFF[clampi(int(i*.23)+rng.randi_range(-1,1),0,3)],opacity)
		if stored: straw = straw.lerp(Color("a57657",opacity),.54)
		n.draw_polyline([head,mid,tip],straw,1.75,true)
		n.draw_line(tip-Vector2(4,-1),tip,Color("ffdc99",opacity*.85*glint),1.15,true)
		var seed := Color("ffb176" if i>9 else "d46a5a",opacity)
		if stored: seed = seed.lerp(Color("ae715a",opacity),.66)
		if i%2 == 0:
			n.draw_colored_polygon([head-Vector2(3,2),head+Vector2(8,-1),head+Vector2(12,2),head+Vector2(2,1)],seed)
			n.draw_line(head-Vector2(1,1),head+Vector2(6,0),Color("fff6b9",opacity*.74*glint),.92,true)
	for x in [-12,13]:
		var a := Vector2(x,-13)
		var b := Vector2(x-2,0)
		var c := Vector2(x+1,13)
		n.draw_polyline([a,b,c],Color(Color("495359") if stored else TWINE,opacity),5,true)
		n.draw_polyline([a,b,c],Color("72887a" if stored else "357471",opacity),2.7,true)
		n.draw_line(a+Vector2.LEFT,b+Vector2.LEFT,Color("f9d585",opacity*glint),1.1,true)
		n.draw_line(b-Vector2(2,0),b+Vector2(2,-2),Color("17334a",opacity),2,true)
		n.draw_line(b-Vector2(2,1),b+Vector2(1,-3),Color("ffa353",opacity*glint),1.5,true)
	n.draw_set_transform(Vector2.ZERO)

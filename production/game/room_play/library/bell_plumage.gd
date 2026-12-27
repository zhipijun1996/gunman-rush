extends RefCounted
## Interior planes for the two P02 birds. The shared brush owns their silhouette,
## pose, eye and throat signal, including the turn and tumble transforms.

static func _plane(c: Node2D, frame: Transform2D, points: PackedVector2Array, tone: Color) -> void:
	c.draw_colored_polygon(frame * points, tone)

static func coat(c: Node2D, young: bool) -> void:
	var back := Color("409d9f" if young else "d25231")
	var shade := Color("253e57" if young else "63293c")
	var edge := Color("83d9be" if young else "ffa64f")
	# Split tail quills and a small reflected edge below the folded wing.
	c.draw_colored_polygon([Vector2(-27,-22),Vector2(-15,-20),Vector2(-16,-16),Vector2(-23,-18)],back)
	c.draw_colored_polygon([Vector2(-27,-22),Vector2(-15,-20),Vector2(-22,-20)],edge)
	c.draw_colored_polygon([Vector2(-27,-14.5),Vector2(-17,-17),Vector2(-14,-13)],Color("597088"))
	c.draw_colored_polygon([Vector2(-13,-21),Vector2(-5,-25),Vector2(9,-21),Vector2(10,-10),
		Vector2(2,-8),Vector2(4,-6),Vector2(-4,-7),Vector2(-2,-5),Vector2(-9,-7),Vector2(-13,-12)],shade)
	c.draw_colored_polygon([Vector2(-8,-12),Vector2(-3,-14),Vector2(4,-12),Vector2(7,-8),
		Vector2(2,-9),Vector2(4,-7),Vector2(-2,-8),Vector2(-1,-6)],back)
	c.draw_line(Vector2(-5,-5),Vector2(0,-4),Color("60849a" if young else "b85751"),1.3,true)

static func face(c: Node2D, crest: Vector2, young: bool, side: float) -> void:
	var shade := Color("21627d" if young else "a73632")
	var mid := Color("308e99" if young else "d94a28")
	var lit := Color("85dfbd" if young else "ffa440")
	var rim := Color("e2f6c6" if young else "ffe690")
	var head := Transform2D(0.,crest)
	_plane(c,head,[Vector2(-10,-1),Vector2(-6,2),Vector2(6,3),Vector2(9,1),Vector2(7,7),
		Vector2(1,10),Vector2(-5,8),Vector2(-9,4)],shade)
	_plane(c,head,[Vector2(-10,0),Vector2(-5,-2),Vector2(-6,0),Vector2(0,-2),Vector2(4,3),
		Vector2(1,5),Vector2(-4,4),Vector2(-3,6),Vector2(-8,3)],mid)
	_plane(c,head,[Vector2(-7,-2),Vector2(-1,-4),Vector2(1,1),Vector2(-6,2),Vector2(-4,0)],lit)
	# The crown catches light from screen left, whichever way the bird faces.
	var sun := Transform2D(Vector2(side,0),Vector2.DOWN,crest)
	_plane(c,sun,[Vector2(-10,-1),Vector2(-7,-7),Vector2(-2,-10),Vector2(4,-9),Vector2(7,-6),
		Vector2(1,-7),Vector2(-6,-4),Vector2(-5,-6)],lit)
	_plane(c,sun,[Vector2(-9,-4),Vector2(-6,-8),Vector2(-1,-10),Vector2(3,-9),Vector2(-4,-8)],rim)
	for i in 3:
		var tip := Vector2(-12+i*6,-12-3*(i%2))
		_plane(c,head,[tip+Vector2(-1.2,1),tip+Vector2(1,0),tip.lerp(Vector2(-2,-2),.45)],lit)

static func flights(c: Node2D, tip: Vector2, young: bool) -> void:
	var root := Vector2(-6,-16)
	var span := tip-root
	# The primaries ride the existing stroke. Normalize only the cross section
	# so the folded wing keeps its thickness as the tip rises past the bell.
	var wing := Transform2D(span,Vector2(-span.y,span.x).normalized(),root)
	var shade := Color("235171" if young else "8d3036")
	var mid := Color("338591" if young else "d54926")
	var lit := Color("91e2bc" if young else "ffad43")
	_plane(c,wing,[Vector2(0,-6),Vector2(1,-6),Vector2(1,6),Vector2(.87,3),
		Vector2(.7,0),Vector2(.12,-1)],shade)
	_plane(c,wing,[Vector2(.04,-2),Vector2(.85,-1),Vector2(1,-2.6),
		Vector2(.67,-3.4),Vector2(.86,-5),Vector2(.4,-4.5)],mid)
	_plane(c,wing,[Vector2(.08,0),Vector2(.57,1),Vector2(1,.2),Vector2(.73,-1.6),Vector2(.29,-1.7)],lit)
	_plane(c,wing,[Vector2(.01,1),Vector2(.08,5.7),Vector2(.72,5.7),Vector2(1,3.1),
		Vector2(.46,3.3),Vector2(.62,2.5)],lit)
	c.draw_line(wing*Vector2(.12,5),wing*Vector2(.66,4.8),Color("fff3b3"),1.5,true)

static func brass(c: Node2D, bell: Vector2, side: float) -> void:
	var metal := Transform2D(Vector2(side,0),Vector2.DOWN,bell)
	_plane(c,metal,[Vector2(-5,-1),Vector2(-3,-4),Vector2(0,-5),Vector2(3,-4),
		Vector2(1,-1),Vector2(-3,1)],Color("ffdc6a"))
	_plane(c,metal,[Vector2(-5,1),Vector2(1,2),Vector2(4,-3),Vector2(5,1),
		Vector2(3,4),Vector2(-1,5),Vector2(-4,3)],Color("bd5c29"))
	c.draw_line(metal*Vector2(-3,3),metal*Vector2(1,4),Color("f6ab49"),1.5,true)

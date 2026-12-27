extends RefCounted
## P01 forest threshold. The narrow grille at x=30 blocks passage. The
## weathered screen behind the player is recessed all the way to x=175.
const Dawn = preload("room.gd")
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const MEADOW = preload("res://rooms/plains/dawn/props/meadow.png")
const ROCK = preload("res://rooms/plains/dawn/basalt.png")
const INK := Color("121b32")

var pen: Node2D
var rng := RandomNumberGenerator.new()

# Cached by the original gate, invalidated only on changes of pose and view.
static func paint(art: Node2D, lift: int, travel: float) -> void:
	var jamb := new()
	jamb.pen = art
	jamb.rng.seed = 223
	jamb._recess(960-lift)
	jamb._grille(lift,travel)
	jamb._roots()

func _band(x: float,y: float,w: float,h: float,c: Color) -> void:
	pen.draw_rect(Rect2(x,y,w,h),c)

func _wash(x: float,y: float,w: float,h: float,a: Color,b: Color) -> void:
	pen.draw_polygon([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],[a,a,b,b])

func _taper(a: Vector2,b: Vector2,width: float,c: Color) -> void:
	var v := (a-b).normalized().orthogonal()*width
	pen.draw_colored_polygon([a-v,a+v,b],c)

func _spot(p: Vector2,r: Vector2,c: Color) -> void:
	pen.draw_texture_rect(Dawn.halo,Rect2(p-r,2*r),false,c)

func _fastener(p: Vector2,r: float) -> void:
	pen.draw_circle(p+Vector2(-.5,.65),r+1,INK,true,-1,true)
	pen.draw_circle(p,r,Color("9f614b"),true,-1,true)
	pen.draw_circle(p+Vector2(.22,-.23)*r,r*.73,Color("d19056"),true,-1,true)
	pen.draw_line(p+Vector2(.05,-.7)*r,p+Vector2(.6,-.3)*r,Color("ffdda1"),.89,true)

func _ivy(p: Vector2,size: Vector2,tint: Color) -> void:
	pen.draw_texture_rect_region(MEADOW,Rect2(p,size),Rect2(885,60,342,444),tint)

# Surface cuts in receding blue-green masonry. The brighter bevels approach
# the open air, with a broken contour against the pink grass bank.
func _block(x: float,y: float,w: float,h: float,edge: bool) -> void:
	var stone := Color("32495f").lerp(Color("426065"),rng.randf())
	if edge: stone = stone.lightened(.09)
	var a := Vector2(x,y)
	var b := a+Vector2(w,h)
	var brim := Vector2(b.x,y+2)
	var chamfer := rng.randf_range(2,6)
	pen.draw_polygon([a+Vector2(3,0),brim-Vector2(3,2),brim+Vector2(0,chamfer),b-Vector2(0,2),
			b-Vector2(chamfer,0),Vector2(x,b.y-2),a+Vector2(0,4)],
			[stone,stone,stone,stone.darkened(.25),stone.darkened(.24),stone.darkened(.28),stone.darkened(.15)])
	_taper(brim-Vector2(3,1),a+Vector2(2,.5),1,Color("ffd5a14d"))
	_taper(brim+Vector2(-1,chamfer),b-Vector2(1,3),1,Color("ffc99787") if edge else Color("8bc2b14e"))
	for i in range(2,int(h)-3,4):
		var q := brim+Vector2(-rng.randf_range(2,w*.88),i)
		var offset := Vector2(-rng.randf_range(3,11),rng.randf_range(-2,6))
		_taper(q,q+offset,rng.randf_range(.3,1.5),Color("0a1d3c42") if i%3 else Color("e4efb426"))
	if edge:
		var cut := brim+Vector2(-1,chamfer)
		pen.draw_polygon([cut-Vector2(7,chamfer),cut,b-Vector2(1,3),b-Vector2(10,2)],
				[Color("ffb6811c"),Color("e6b785ad"),Color("ffc26d91"),Color("f6acc622")])
		pen.draw_line(cut,b-Vector2(1,3),Color("ffce8aa9"),1.15,true)
		for i in range(4,int(h)-3,6):
			var chip := brim+Vector2(-2,i)
			_taper(chip,chip+Vector2(-rng.randf_range(2,9),3),1.3,Color("23304998"))
			_taper(chip,chip+Vector2(-4,2),.5,Color("ffda8c76"))
		_taper(b-Vector2(6,3),b-Vector2(14,9),1.2,Color("23304493"))

func _stones(y: float,h: float,split: float) -> void:
	_block(30,y,split-31,h-1,false)
	_block(split,y,144-split,h-1,false)
	_block(146,y,27+rng.randf_range(-1.6,1.8),h-1,true)

func _recess(bottom: int) -> void:
	_band(-85,844,86,116,Color("213e42"))
	if bottom<960:
		_band(-85,bottom,86,960-bottom,Color("76988a"))
		for x in [-49,-11]: _band(x,bottom,5,960-bottom,Color("4667613a"))
	# The lintel masks the top of the sliding section. Moving faces preserve
	# their own grain and all share the bottom of the real collision shape.
	_band(29,bottom-116,142,116,Color("233149"))
	_stones(bottom-116,37,83)
	_stones(bottom-79,43,111)
	_stones(bottom-36,36,67)
	pen.draw_texture_rect_region(ROCK,Rect2(30,bottom-116,141,116),Rect2(291,571,204,168),Color("bbcedf36"))
	_wash(30,bottom-116,141,116,Color("101b3b8a"),Color("6c8d8838"))
	pen.draw_polygon([Vector2(118,bottom-116),Vector2(171,bottom-116),Vector2(171,bottom),Vector2(48,bottom)],
			[Color("ffc58100"),Color("ffcf9d28"),Color("ffca9368"),Color("ffc5811e")])
	_wash(30,bottom-12,141,12,Color("0e213000"),Color("13243993"))
	_ivy(Vector2(139,bottom-79),Vector2(33,41),Color("b8cdad9f"))
	_band(29,625,146,219,Color("1b2b42"))
	_stones(625,45,88)
	_stones(670,48,58)
	_stones(718,45,107)
	_stones(763,47,79)
	_stones(810,34,108)
	pen.draw_texture_rect_region(ROCK,Rect2(30,625,132,219),Rect2(80,220,246,395),Color("d6f4ff6c"))
	_wash(30,625,141,175,Color("14182edb"),Color("04274800"))
	_wash(30,815,141,29,Color("08142a00"),Color("18254361"))
	_band(29,625,4,bottom-625,Color("0d1639a5"))
	pen.draw_polygon([Vector2(30,625),Vector2(74,625),Vector2(64,bottom),Vector2(30,bottom)],
			[Color("10172ac0"),Color("11193400"),Color("0a143900"),Color("0b1736b1")])
	# The grass stays rooted on the original sill as the grille lifts.
	for x in range(31,173,3):
		var p := Vector2(x,960)
		var tip := p+Vector2(-rng.randf_range(1,8),-rng.randf_range(1,8))
		_taper(p,tip,1.5,Color("15404d"))
		if x%2: _taper(p.lerp(tip,.74),tip,1,Color("d3a361"))
	pen.draw_texture_rect_region(MEADOW,Rect2(132,938,36,22),Rect2(648,545,584,372),Color("bbccaece"))
	_spot(Vector2(154,952),Vector2(39,16),Color("f9aa5d35"))
	_ivy(Vector2(135,810),Vector2(42,55),Color("92b6a5be"))

func _grille(lift: int,travel: float) -> void:
	var top := 844-lift
	_band(-54,top,84,116,INK)
	for x in [-51,-30,-9,12]:
		_wash(x,top,16,116,Color("4c3941"),Color("865244"))
		_band(x+1,top,1,116,Color("bb7c5a"))
		_band(x+12,top,3,116,Color("4a3541"))
		for j in 15:
			var p := Vector2(x+rng.randf_range(2,12),top+rng.randf_range(1,94))
			_taper(p,p+Vector2(1,rng.randf_range(5,21)),.75,Color("29133296") if j%3 else Color("ffc98361"))
	for offset in [1,51,101]:
		var y: int = top+offset
		_band(-55,y,85,15,INK)
		_wash(-54,y+1,82,11,Color("476067"),Color("2a324d"))
		_band(-53,y+1,82,1.35,Color("ca9667"))
		_band(-53,y+11,82,1,Color("699185"))
		for x in [-44,-19,18]: _fastener(Vector2(x,y+6),2.2)
	_band(28,top,2,116,Color("f1bb7a"))
	if lift<116:
		var bolt := -59.-88.*smoothstep(0,.2,travel)
		_band(bolt,882,86,22,INK)
		_wash(bolt+2,884,82,15,Color("b77d52"),Color("663d40"))
		_band(bolt+3,884,81,2,Color("f9c17c"))
		_band(7,top+34,11,30,Color("25364a"))
		_band(8,top+35,3,28,Color("74948d"))
		_fastener(Vector2(13,top+39),1.75)
		_fastener(Vector2(13,top+59),1.75)
	_band(-54,625,84,219,INK)

# Bark follows the sweep of a limb. All its ridges share the same taper,
# breaking into finer split ends where the branch meets the stone.
func _limb(points: PackedVector2Array,base: float,tip: float) -> void:
	var smooth := PackedVector2Array([points[0]])
	for i in range(1,points.size()):
		smooth.append(points[i-1].lerp(points[i],.25))
		smooth.append(points[i-1].lerp(points[i],.75))
	smooth.append(points[-1])
	points = smooth
	var normals := PackedVector2Array()
	var across := PackedVector2Array()
	for i in points.size():
		var v := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		normals.append(v.orthogonal().normalized())
	for j in 10:
		var strand := PackedVector2Array()
		for i in points.size():
			var r := lerpf(base,tip,i/float(points.size()-1))
			var amount := (j/9.-.5)+rng.randf_range(-.05,.05)
			strand.append(points[i]+normals[i]*r*amount)
		if j:
			var wood := Color("422e3e").lerp(Color("a9744e"),(j-1)*.11)
			for i in range(1,strand.size()):
				pen.draw_colored_polygon([across[i-1],across[i],strand[i]],wood)
				pen.draw_colored_polygon([across[i-1],strand[i],strand[i-1]],wood)
			pen.draw_polyline(strand,Color("291f346e") if j%3 else Color("e8a16f50"),1.,true)
		across = strand
	pen.draw_polyline(across,Color("dfa15ea0"),1.1,true)

func _roots() -> void:
	# Deep contact shade around the sill and the fork catching the bells.
	_spot(Vector2(40,735),Vector2(99,128),Color("0a142eab"))
	_spot(Vector2(117,652),Vector2(85,74),Color("0d1938a8"))
	_limb([Vector2(-45,781),Vector2(-72,751),Vector2(-117,743),Vector2(-166,704)],28,5)
	_limb([Vector2(-25,821),Vector2(-12,782),Vector2(-22,748),Vector2(0,697),
			Vector2(-21,659),Vector2(-72,615)],73,49)
	_limb([Vector2(2,809),Vector2(9,761),Vector2(7,725),Vector2(27,683),
			Vector2(83,656),Vector2(136,650),Vector2(172,626)],43,6)
	_limb([Vector2(9,739),Vector2(29,764),Vector2(67,776),Vector2(91,806)],27,3)
	_limb([Vector2(2,733),Vector2(26,702),Vector2(59,696),Vector2(91,677)],18,2)
	_limb([Vector2(-43,756),Vector2(-25,706),Vector2(-40,649),Vector2(-12,611)],17,8)
	_limb([Vector2(-64,647),Vector2(-21,640),Vector2(16,655),Vector2(85,635),
			Vector2(146,629)],33,9)
	_wash(-54,625,84,191,Color("062d4b21"),Color("1c283970"))
	for p in [Vector2(-57,628),Vector2(-26,623),Vector2(17,625),Vector2(51,625),Vector2(89,621)]:
		_ivy(p,Vector2(55,61),Color("abca8b"))
	_ivy(Vector2(10,712),Vector2(49,62),Color("90b19c"))
	_ivy(Vector2(39,767),Vector2(39,48),Color("90b99f"))
	_ivy(Vector2(71,768),Vector2(24,29),Color("a2c298"))
	_wash(-54,625,227,39,Color("0b112bd4"),Color("09153700"))
	for x in range(-66,174,3):
		var p := Vector2(x,624)
		_taper(p,p+Vector2(-rng.randf_range(-3,8),rng.randf_range(3,17)),2.7,Color("11172a"))
		if x%2: _taper(p,p+Vector2(-5,rng.randf_range(1,10)),1.4,Color("1e4853"))
	# The stationary headstock crosses the raised grille, not the footpath.
	_band(-72,815,120,29,INK)
	_wash(-70,818,115,20,Color("955743"),Color("453044"))
	_band(-70,818,115,2,Color("bc8053"))
	_band(-65,837,105,1,Color("a36b50"))
	for i in 22:
		var p := Vector2(rng.randf_range(-64,8),rng.randf_range(820,837))
		_taper(p,p+Vector2(rng.randf_range(9,34),1),.8,Color("35213494"))
	for x in [-54,21]:
		_band(x-8,815,16,29,INK)
		_wash(x-6,816,12,25,Color("385762"),Color("1d2c42"))
		_band(x-5,818,11,2,Color("daa266"))
		_fastener(Vector2(x,828),3.1)
	_ivy(Vector2(13,792),Vector2(39,48),Color("a0bca9"))

# The cords stay anchored in their fork and share the meadow's passing swell.
# Leave all three in the retained drawing when the pickup pauses this node.
# An atlas can then widen the view without advancing or repainting the gate.
static func chimes(art: Node2D,tick: int) -> void:
	var t := tick/60.
	for i in 3:
		var x := 108.+i*19
		var a := Vector2(x,[650,651,641][i])
		var y := 711.+(i%2)*24+i*4
		var sweep := Wind.field(x,y,t)
		var b := Vector2(x-3.5*sweep+sin(t*2.25+i),y)
		art.draw_line(a,b,Color("0b192a"),2,true)
		art.draw_line(a+Vector2(.7,0),b+Vector2(.7,0),Color("c88756a3"),.8,true)
		art.draw_circle(a,2.4,INK,true,-1,true)
		art.draw_circle(a,1.35,Color("deb171"),true,-1,true)
		art.draw_set_transform(b,(a-b).angle()+PI*.5+.08*sin(t*2.4+i))
		art.draw_arc(Vector2(0,1),2.5,0,TAU,12,Color("b47948"),1.8,true)
		art.draw_line(Vector2(0,17),Vector2(0,25),Color("95654a"),1.45,true)
		art.draw_circle(Vector2(0,24),2.1,Color("c8925a"),true,-1,true)
		art.draw_circle(Vector2(.5,23.5),.89,Color("f2d18c"),true,-1,true)
		art.draw_colored_polygon([Vector2(-3,2),Vector2(3,2),Vector2(5,6),Vector2(6,14),
				Vector2(8,18),Vector2(8,21),Vector2(-8,21),Vector2(-8,18),Vector2(-6,14),Vector2(-5,6)],INK)
		art.draw_polygon([Vector2(-3,4),Vector2(3,4),Vector2(5,15),Vector2(7,18),Vector2(-7,18),Vector2(-5,15)],
				[Color("397666"),Color("a7c699"),Color("6baf94"),Color("a3c180"),Color("215160"),Color("173451")])
		art.draw_line(Vector2(2.5,6),Vector2(4,15),Color("dcdfaa"),1.1,true)
		art.draw_line(Vector2(-3,7),Vector2(3,7),Color("c39662"),1.4,true)
		art.draw_line(Vector2(-7,18),Vector2(7,18),Color("dab473"),1.65,true)
		art.draw_line(Vector2(1,18),Vector2(6,18),Color("fff0b7"),1,true)
		art.draw_set_transform(Vector2.ZERO)

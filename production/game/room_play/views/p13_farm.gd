extends "p14_ink.gd"
## The clothesline leads across to the roof at the village entrance.
const ROOF := Color("b46951")
const WOOD := Color("756751")
const LINEN := Color("fff0be")
const POST := Color("6e7460")
const HOMES := [Vector3(95,685,1.1),Vector3(226,671,1.32),Vector3(459,624,.86),Vector3(543,615,.62)]
var spindle: Vector2
var time: float

func _draw() -> void:
	_windmill()
	for house: Vector3 in HOMES:
		_house(house)
	patch([-48,694,38,675,272,671,430,603,578,608,694,660,739,779,-48,781],Color("799969"))
	patch([-42,738,51,704,236,694,408,635,506,626,559,644,490,643,323,713,378,806,-42,798],Color("62856a"))
	patch([266,691,314,666,381,643,435,638,461,640,406,646,313,679],Color("dec782"))
	draw_line(Vector2(36,656),Vector2(36,733),POST,5)
	var tie := Vector2(372,628)
	draw_line(tie,tie+Vector2.DOWN*131,POST,5,true)
	_line(Vector2(36,683),tie,7)
	_line(tie,spindle+Vector2(-77,159),6)
	for i in 18:
		var p := Vector2(1090+36*i,420-i*1.95-9*sin(i*.5))
		var t := .5+.5*sin(.53*i-time*3.6)
		for j in 8:
			var b := p+Vector2(j*4,sin(j*1.89)*5)
			var h := 7+4*cos(i*2.3+j)
			var q := b+Vector2(h*(.72+t),-h)
			draw_line(b,q,Color("adbb59"),1.8,true)
			draw_line(q,q+Vector2(5,-2),Color(HONEY,.42+.55*t),2,true)

func _house(home: Vector3) -> void:
	var scale_xy := Vector2.ONE*home.z
	var foot := Vector2(home.x,home.y)
	var chimney := foot+Vector2(-28,-122)*scale_xy
	for i in 11:
		var u := fposmod(time*.26+i/11.0,1)
		var p := chimney+Vector2(42*u*u+5*sin(time*1.4+u*9),-56*(1-exp(-3*u)))
		draw_circle(p,5+7*u,Color(MILK,.45*(1-u)),true,-1,true)
	draw_set_transform(foot,0,scale_xy)
	draw_rect(Rect2(-34,-121,12,54),Color("a35e4b"))
	draw_rect(Rect2(-37,-124,18,8),ROOF)
	patch([-48,-55,-2,-103,46,-55,46,12,-48,12],Color("ffe0a8"))
	patch([15,-84,44,-62,56,-43,60,8,15,8],Color("e9ba83"))
	patch([-62,-57,-8,-111,17,-104,64,-55,30,-55,-7,-93,-44,-56],ROOF)
	patch([-8,-111,17,-104,64,-55,36,-58],Color("914c40"))
	draw_rect(Rect2(-32,-47,20,29),Color("567772"))
	draw_rect(Rect2(-23,-47,2,29),Color("e7bb86"))
	draw_rect(Rect2(-32,-32,20,2),Color("e7bb86"))
	draw_rect(Rect2(11,-42,19,50),Color("776952"))
	draw_set_transform(Vector2.ZERO)

func _windmill() -> void:
	draw_set_transform(spindle,0,Vector2.ONE*1.35)
	patch([-13,-41,12,-41,97,290,-99,290],Color("738878"))
	patch([12,-26,97,290,42,290,9,17],Color("526f69"))
	patch([-11,-21,-13,39,-61,253,-83,257],Color("b0a872"))
	draw_set_transform(Vector2.ZERO)
	for j in 4:
		draw_set_transform(spindle,j*TAU/4+.49+time*.36,Vector2.ONE*1.55)
		draw_line(Vector2(0,0),Vector2(221,0),Color("657e6a"),11,true)
		patch([48,-9,220,-16,220,38,48,18],Color("6c8066"))
		patch([53,-6,217,-12,217,33,53,15],LINEN)
		patch([54,1,217,4,217,16,54,8],Color("eca96b"))
		for x in [75,114,157,192]:
			draw_line(Vector2(x,-8),Vector2(x,8+x*.12),Color("ad794d61"),1.5,true)
	draw_set_transform(Vector2.ZERO)
	bolt(spindle,33,Color("557567"),Color("f4c77f"))
	bolt(spindle,11,Color("878668"),Color("fce194"))

func _line(a: Vector2, b: Vector2, count: int) -> void:
	var rope := PackedVector2Array()
	for j in 25:
		var f := j/24.0
		rope.append(a.lerp(b,f)+Vector2.DOWN*31*sin(PI*f))
	draw_polyline(rope,POST,3,true)
	for i in count:
		var p := rope[roundi(24.0*i/count)]
		var q := rope[roundi(24.0*(i+.74)/count)]
		var curl := sin(time*4-i*1.1)
		var wind := Vector2(11+curl*8,29+i%3*7)
		draw_colored_polygon([p,q,q+wind,p+wind+Vector2(0,curl*5)],LINEN if i%3 else Color("f3ba72"))
		draw_line(p+wind,p+wind+q-p,Color("ffefcd"),2,true)

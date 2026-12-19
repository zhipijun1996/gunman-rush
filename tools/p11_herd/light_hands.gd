extends RefCounted

# The ringer leans away from the passing load. On the opposite bank the
# rake comes forward on the same beat, then dips under the arriving sheaf.
const INK = Color("302a41")
const BOOT = Color("643c41")
const HONEY = Color("eb9e52")
const GILT = Color("ffe596")
const CREAM = Color("fff4c1")
const OCHRE = Color("a7613b")
const BLUE = Color("246269")
const SILK = Color("52ae99")

var pen: Node2D

func _shape(pts: Array, ink: Color) -> void:
	var poly := PackedVector2Array()
	for i in range(0,pts.size(),2):
		poly.append(Vector2(pts[i],pts[i+1]))
	pen.draw_colored_polygon(poly,ink)

func _stroke(a: Vector2, b: Vector2, tint: Color, width: float) -> void:
	pen.draw_line(a,b,tint,width,true)

func _hat(p: Vector2, angle: float, catcher: bool) -> void:
	pen.draw_set_transform(p,angle)
	# Hair, shaded face, one eye under the brim.
	pen.draw_circle(Vector2.ZERO,7.3,INK,true,-1,true)
	pen.draw_circle(Vector2(-6,1),4.,BOOT,true,-1,true)
	_shape([-2,-3,6,-3,7,3,4,6,0,5,-2,2],HONEY)
	_shape([6,0,8,2,6,3,3,5,4,2],CREAM)
	_stroke(Vector2(4,-1),Vector2(4,1.4),INK,1.9)
	pen.draw_circle(Vector2(-2,2),1.5,GILT)
	# High braided crown and a floppy brim, tilted up on the working side.
	_shape([-16,-3,-10,-6,-7,-12,-3,-15,3,-15,7,-12,9,-7,16,-4,12,-2,2,-2,-12,0],INK)
	_shape([-12,-4,-7,-7,-6,-11,-3,-14,3,-14,7,-10,8,-6,1,-5],OCHRE)
	_shape([-8,-7,-5,-12,-3,-14,2,-14,5,-11,-1,-9,1,-8],HONEY)
	_shape([-7,-9,-4,-13,1,-14,4,-12,-2,-12],GILT)
	_shape([-8,-8,0,-7,7,-9,8,-6,0,-4,-10,-6],BLUE if catcher else BOOT)
	_shape([-15,-3,-8,-6,7,-6,14,-4,5,-4,-11,-2],HONEY)
	_stroke(Vector2(-13,-3),Vector2(-3,-5),CREAM,1.3)
	_stroke(Vector2(-9,-5),Vector2(-13,-11),OCHRE,1.2)
	_stroke(Vector2(-12,-10),Vector2(-16,-11),GILT,1.4)

func _arm(p: Vector2, hand: Vector2) -> void:
	var elbow := p.lerp(hand,.52)+Vector2(0,4)
	pen.draw_polyline([p,elbow,hand],INK,6,true)
	pen.draw_polyline([p,elbow,hand],BOOT,3.6,true)
	_stroke(p+Vector2.UP,elbow+Vector2.UP,HONEY,1.6)
	_stroke(elbow,elbow.lerp(hand,.41),GILT,3.3)
	pen.draw_circle(hand,3.5,INK)
	pen.draw_circle(hand,2.2,HONEY)
	pen.draw_circle(hand+Vector2(-1,-1),1.2,CREAM)

func _rake(p: Vector2, tilt: float) -> void:
	pen.draw_set_transform(p,tilt)
	_stroke(Vector2(-17,0),Vector2(34,0),INK,3.7)
	_stroke(Vector2(-17,-1),Vector2(33,-1),HONEY,1.4)
	_stroke(Vector2(28,0),Vector2(33,0),SILK,3.5)
	for y in [-4,0,4]:
		var tine := PackedVector2Array([Vector2(32,0),Vector2(38,y),Vector2(45,y-1),Vector2(49,y-5)])
		pen.draw_polyline(tine,INK,2.1,true)
		_stroke(tine[2],tine[3],GILT,1.2)
	_stroke(Vector2(33,-2),Vector2(33,2),GILT,1.7)

func _bell(p: Vector2, tilt: float, shake: float) -> void:
	pen.draw_set_transform(p,tilt)
	_stroke(Vector2.ZERO,Vector2(0,8),INK,3.2)
	_shape([-9,18,-6,12,-6,9,-3,6,3,6,6,9,6,13,9,18,7,20,-7,20],INK)
	_shape([-7,17,-5,13,-5,9,-1,7,4,9,5,14,7,17],OCHRE)
	_shape([-5,14,-4,9,0,7,2,9,1,13,-1,17,-7,17],HONEY)
	_stroke(Vector2(-2,9),Vector2(-4,14),CREAM,1.8)
	_stroke(Vector2(-7,17),Vector2(7,17),GILT,2)
	pen.draw_circle(Vector2(shake*4,20),2.4,INK)
	pen.draw_circle(Vector2(shake*4,21),1.3,HONEY)

func draw(n: Node2D, base: Vector2, t: float, catcher: bool, reach: float, dip: float, shake: float) -> Vector2:
	pen = n
	var lean := (6 if catcher else -4)*reach+4*dip
	var bob := sin(t*3.2+base.x)*.9+4*dip-2*reach
	var hip := base+Vector2(lean*.39,-14+bob*.47)
	var chest := base+Vector2(lean,-24+bob)
	var neck := chest+Vector2(1,-4)
	var head := neck+Vector2(1,-6)
	for x in [-7,7]:
		var foot := base+Vector2(x,-3)
		var knee := hip.lerp(foot,.5)+Vector2(dip*3,0)
		n.draw_polyline([hip,knee,foot,foot+Vector2(4,1)],INK,6,true)
		_stroke(knee,foot,BOOT,3.6)
		_stroke(knee,knee+Vector2(0,2),HONEY,4.3)
	var hand := chest+Vector2(15+4*reach,-2-22*reach+2*shake)
	var tilt := -.18-reach*.16+dip*.54
	var grip := chest+Vector2(2+4*reach,4-5*reach)
	if catcher: hand = grip + Vector2.from_angle(tilt)*15
	_arm(chest+Vector2(3,0),hand)
	n.draw_set_transform(chest,lean*.036)
	_shape([-13,13,-8,3,-7,-4,5,-6,9,2,11,14,1,17],INK)
	_shape([-10,12,-7,3,-5,-3,4,-3,7,3,8,12,2,15],BLUE)
	_shape([-10,11,-7,4,-4,-2,0,0,-3,8,1,14],SILK)
	_shape([-8,6,8,5,8,8,-9,9],BOOT)
	_shape([-7,7,-2,6,-2,8,-7,8],GILT)
	_shape([-10,11,0,14,8,11,8,13,1,15,-9,13],HONEY)
	# A torn scarf responds to the same westward gust as the flags.
	var flutter := 2.4*sin(5.5*t+base.x*.02)
	_shape([-3,-5,-14,-6,-24,-3+flutter,-18,-2+flutter,-21,1+flutter,-12,-2,-4,-1],OCHRE)
	_shape([-10,-4,-16,-4,-24,-3+flutter,-17,-6,-10,-7],GILT)
	_shape([-8,-4,1,-6,9,-4,6,0,-2,2],HONEY)
	_shape([-8,-4,1,-7,7,-4,0,-4,-2,-1],CREAM)
	_hat(head,.23*dip-.12*reach,catcher)
	n.draw_set_transform(Vector2.ZERO)
	if catcher:
		_rake(grip,tilt)
		n.draw_set_transform(Vector2.ZERO)
		_arm(chest+Vector2(-5,0),grip-Vector2.from_angle(tilt)*4)
	else:
		_arm(chest+Vector2(-5,0),chest+Vector2(-13-6*dip,7-12*dip))
		_bell(hand,-1.04*reach+.45*shake,shake)
		n.draw_set_transform(Vector2.ZERO)
	pen = null
	return hand+Vector2(0,15).rotated(-1.04*reach+.45*shake)

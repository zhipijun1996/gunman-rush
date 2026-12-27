extends "belfry.gd"
## The kingfisher prow, enamel wings and clockwork carriage share the
## encounter's low hull. Separately sprung wheels keep their own bearings.
var thrust := 0.0
var turn := 0.0
var rush := 0.0

func _carriage() -> void:
	var body: Transform2D = pose.body_transform
	facing = float(pose.get("view_direction",pose.direction))
	turn = float(pose.get("view_front",0))
	fall = smoothstep(.05,.94,float(pose.death_progress))
	rush = minf(1,float(pose.speed)/560)
	draw_set_transform(Vector2.ZERO)
	_oval(6,65,80,4,Color("130f256a"))
	for axle: Transform2D in [pose.left_wheel,pose.right_wheel]:
		_oval(axle.origin.x,64,24,2.3,Color("100d21c9"))
	# Spring anchors run all the way to the live gun carriage, including
	# when the bearing crosses the arch during a turn or breaks loose.
	_arch()
	_coupling(body*Vector2(-50,3),pose.launcher_transform.origin,9)
	_coupling(body*Vector2(-31,-2),pose.launcher_transform.origin,5)
	_mortar()
	_behind_wing(body)
	draw_set_transform_matrix(body)
	draw_colored_polygon(PackedVector2Array(BellstriderRigPose.HULL_POINTS),INK)
	_plate([-69,11,-59,-4,48,-5,65,6,69,29,56,42,-56,42,-69,30],DEPTH,INK,2.3)
	_wash([-68,11,-58,-2,48,-3,65,7,67,19,53,14,-63,18],BLUED)
	_line([-67,12,-58,-2,47,-3,65,7],COPPER,2.6)
	_line([-63,6,-58,-2,39,-3],STRAW,1.25)
	_line([-61,32,-53,39,50,39,60,33],TARNISH,3.5)
	_line([-54,36,-25,36,6,35,26,36,56,36],BRASS,1.55)
	_wash([-19,37,34,38,29,41,-27,41],BLUED)
	var far_wheel: Transform2D = pose.left_wheel
	var near_wheel: Transform2D = pose.right_wheel
	if far_wheel.origin.y>near_wheel.origin.y:
		far_wheel = pose.right_wheel
		near_wheel = pose.left_wheel
	_wheel(far_wheel)
	_wheel(near_wheel)
	# Dished blue cowling over the wheel tops. The beak projects only
	# to the actual bevel of the armour, above a grille of copper reeds.
	draw_set_transform_matrix(body)
	_plate([-70,13,-61,1,-53,-5,-36,-8,-18,-6,18,-9,48,-6,64,4,68,13,58,18,
		49,17,36,21,25,30,-19,30,-35,21,-55,20,-67,23],ENAMEL,INK,2.2)
	_wash([-68,13,-57,-1,-42,-5,-20,-4,14,-7,43,-5,57,1,31,4,-29,1,-53,3],GLAZE)
	_wash([-68,18,-47,11,-26,14,2,16,23,13,35,16,26,28,-17,29,-41,18],BLUED)
	_line([-65,7,-55,-2,-39,-6,-20,-4,12,-7,43,-5,56,0],BRASS,1.8)
	_line([-63*facing,4,-51*facing,-3,-31*facing,-5],PEARL,1.3)
	_line([-66,21,-49,17,-34,19,-19,28,24,28,35,20,51,15,64,14],COPPER,1.9)
	_line([-34,18,-19,27,22,27],STRAW,1)
	# Louvres uncovered by the rising wing plates.
	for i in 5:
		var x := -37+i*9
		var heat := open*power
		_plate([x,2,x+5,3,x+1,14,x-4,13],INK,BLUED,1.1)
		_line([x+3,5,x-1,12],TARNISH.lerp(EMBER,heat),2.1)
		_line([x+3,5,x+1,9],COPPER.lerp(STRAW,heat),1.1)
	_halo(Vector2(-19,8),Vector2(37,16),EMBER,.48*open*power)
	_line([8,32,19,32,27,30],GLAZE,.95)
	_line([-27,30,-20,32,-12,32],BLUED,1.1)
	# The front skin covers the edge-on feathers, retaining the actual
	# projected hull width and both loaded wheel centres throughout.
	if turn < .86:
		_prow(body*Transform2D(0,Vector2(48-13*turn,0)))
		_wing(body)
	if turn > .24:
		_front(body)
	_rim_drive(body)
	_bell()

func _coupling(a: Vector2,b: Vector2,width: float) -> void:
	draw_set_transform(Vector2.ZERO)
	draw_line(a,b,INK,width+3,true)
	draw_line(a,b,TARNISH,width,true)
	draw_line(a,a.lerp(b,.69),BRASS,width*.45,true)
	draw_line(a.lerp(b,.55),a.lerp(b,.69),INK,width+1.4,true)

func _behind_wing(body: Transform2D) -> void:
	# Pointed vanes pull out from the boiler as its louvres unlatch.
	var angle := float(pose.panel_angle)*1.8+thrust*.17
	var tr := body*Transform2D(-angle,Vector2(30,1))
	draw_set_transform_matrix(tr)
	_plate([-8,1,-4,-15,12,-19,19,-27,18,-14,9,-2],BLUED,INK,1.8)
	_line([-5,-12,7,-14,18,-24],COPPER,1.4)
	_wash([-3,-11,9,-13,16,-19,12,-12,6,-9],GLAZE)
	_line([-2,-10,7,-13],STRAW,1.1)
	# Long indigo tails respond after the prow has moved.
	var t := float(pose.fight_age)
	var up := 14*rush+2*sin(t*4-.9)
	var fold := 4+sin(t*3.3)*2.8
	var length := lerpf(1,.18,turn)
	var tail := body*Transform2D(.14*open-.4*fall,Vector2(length,1),0,Vector2(-47*(1-turn),0))
	draw_set_transform_matrix(tail)
	_plate([4,1,-12,-9,-21,-6,-33,5-up*.3,-44,fold-up,-54,9-up,
		-42,11-up,-48,20-up,-33,17-up*.3,-22,10,-8,12],BLUED,INK,1.7)
	_wash([-12,-6,-20,-4,-33,7-up*.3,-43,fold+1-up,-50,8-up,-43,10-up,-33,12-up*.3,-20,2],ENAMEL)
	_line([1,2,-14,-7,-20,-5,-33,6-up*.3,-43,fold-up,-51,8-up],BRASS,1.25)
	_line([-13,9,-21,7,-35,14-up*.3,-44,17-up],GLAZE,1.5)

func _front(body: Transform2D) -> void:
	var proportion := lerpf(.37,1.0,smoothstep(.12,.8,turn))
	var brow := body*Transform2D(0,Vector2(proportion,1),0,Vector2(61*(1-proportion),0))
	draw_set_transform_matrix(brow)
	_plate([-60,12,-54,-2,-22,-9,0,-6,22,-9,54,-2,60,12,43,20,17,25,0,34,-17,25,-43,20],
		BLUED,INK,2.2)
	for side: int in [-1,1]:
		draw_set_transform_matrix(brow*Transform2D(0,Vector2(side,1),0,Vector2.ZERO))
		_wash([2,0,23,-8,52,-1,57,10,36,5,9,12],ENAMEL)
		_wash([1,-4,24,-8,52,0,27,-4,6,5],GLAZE)
		_plate([5,9,20,0,49,0,32,13,15,16],INK,INK,1.8)
		_wash([12,10,36,3,29,10,18,13],BRASS)
		_line([16,10,32,5],PEARL,1.6)
		_line([0,12,22,-2,46,-2],BRASS,2.15)
		_line([15,20,40,14,56,8],COPPER,2.1)
		_line([30,20,49,15],STRAW,1.1)
		_rivet(51,5,1.75)
	draw_set_transform_matrix(brow)
	_plate([0,1,17,12,13,23,0,34,-13,23,-17,12],COPPER,INK,2.1)
	_wash([0,2,1,30,-11,20,-16,12],BRASS)
	_line([-15,12,0,2,13,11],STRAW,1.45)
	_line([-12,17,0,23,12,17],TARNISH,1.3)

func _prow(tr: Transform2D) -> void:
	var eye := Color("683746").lerp(Color("ff9f52"),power)
	draw_set_transform_matrix(tr)
	_plate([-19,9,-7,-6,1,-7,16,2,21,12,14,15,-6,15,-18,20],BLUED,INK,2.2)
	_wash([-11,0,0,-6,14,2,19,10,4,3,-8,4],GLAZE)
	_plate([4,6,16,4,21,12,19,23,13,18,5,14],COPPER,INK,1.6)
	_wash([5,6,15,5,20,13,12,11],BRASS)
	_line([7,6,15,5,19,11],STRAW,1.2)
	_line([6,12,18,16],SEAM,1.2)
	_plate([-14,1,-3,3,7,8,1,14,-10,12],INK,INK,1.1)
	_wash([-10,5,4,9,1,12,-7,10],eye)
	_line([-7,7,2,9],TARNISH.lerp(PEARL,power),1.55)
	_line([-16,-1,-7,-1,6,6],BRASS,2.1)
	_line([-16,-2,-7,-2,1,2],PEARL,1.1)
	# Cheek feathers tuck into the curve over the tyre.
	for i in 3:
		var x := -7-i*4
		_line([x,15+i*2,x-5,21+i*2],BRASS if i==0 else COPPER,1.6)
	_halo(Vector2(-3,8),Vector2(16,8),HEAT,.47*thrust)

func _wing(body: Transform2D) -> void:
	# Three separately hinged feathers make the second beat visible
	# beyond the turn. Pivot stays fixed to the escapement.
	var panel := float(pose.panel_angle)
	var delta: Vector2 = pose.armour_vibration
	var pivot := body*Transform2D(0,Vector2(1-turn*.35,1),0,Vector2(17,9)+delta)
	for i in 3:
		var lift := panel*(.56+i*.59)-.15+i*.15
		lift += thrust*(.08+i*.065) + (.24 if i==2 else -.08)*fall
		var tr := pivot*Transform2D(lift,Vector2.ZERO)
		draw_set_transform_matrix(tr)
		var x := -58-i*5
		var c := [BLUED,ENAMEL,GLAZE][i] as Color
		_plate([0,-6, -18,-11, -43,-9, x,-16, x+10,-2, -31,5, -11,9, 0,6],c,INK,2.0)
		_wash([-4,1,-26,-5,x+4,-12, x+12,-2,-30,4,-11,7],BLUED.lerp(ENAMEL,i*.4))
		_line([x+1,-14,-42,-8,-18,-10,-1,-5],BRASS,1.5)
		_line([x+12,-2,-30,5,-13,8],TARNISH,1.4)
		_line([x+9,-6,-29,1,-18,3],GLAZE,1.3)
		if i==2:
			_wash([x+2,-14,-41,-7,-18,-9,-6,-3,-26,-5,-45,-3],Color("efdda4"))
			_line([x+5,-12,-42,-7,-21,-9],PEARL,1.1)
			_line([-31,-3,-15,2],BRASS,1.55)
	draw_set_transform_matrix(pivot)
	_disc(Vector2.ZERO,12.7,INK)
	_disc(Vector2.ZERO,10.8,TARNISH)
	_arc(Vector2.ZERO,10,-2.9,-.3,STRAW,1.7)
	_disc(Vector2.ZERO,8.3,DEPTH)
	for i in 6:
		var a := float(pose.gear_angle)*facing+TAU*i/6
		draw_line(Vector2.from_angle(a)*3.5,Vector2.from_angle(a)*7.4,BRASS,1.8,true)
	_rivet(0,0,3.8)

func _wheel(axle: Transform2D) -> void:
	var centre := axle.origin
	var radius := BellstriderRigPose.WHEEL_RADIUS
	var width := Vector2(axle.x.x,axle.y.x).length()
	var bearing := Transform2D(0,Vector2(width,1),0,centre)
	if turn>.02:
		# Tread comes around in depth behind the turning spoke face.
		draw_set_transform(centre,0,Vector2(turn,1))
		_plate([-9,-20, 9,-20, 12,-13, 12,13, 9,20, -9,20, -12,13, -12,-13],DEPTH,INK,1.9)
		for i in 5:
			var y := -14+7*i
			_line([-10,y,0,y+3,10,y],BLUED,2.45)
		_line([-9,-15,-9,13],COPPER,1.2)
		_line([9,-16,9,14],GLAZE,1.25)
	# Tyre lighting stays vertical while the spokes inherit true travel.
	draw_set_transform_matrix(bearing)
	_disc(Vector2.ZERO,radius,INK)
	_disc(Vector2.ZERO,radius-2,Color("443042"))
	_arc(Vector2.ZERO,18.6,.95,2.34,Color("507080"),1.8)
	_disc(Vector2.ZERO,16.6,COPPER)
	_disc(Vector2.ZERO,14.8,DEPTH)
	_arc(Vector2.ZERO,12,.0,TAU,BLUED,1.2)
	_arc(Vector2.ZERO,16.3,PI*.95,PI*1.72,STRAW,1.7)
	_arc(Vector2.ZERO,15.8,.18,1.73,TARNISH,1.5)
	draw_set_transform_matrix(axle)
	for i in 8:
		var radial := Vector2.from_angle(i*TAU/8)
		var r := radial.rotated(.17)
		draw_line(radial*5,r*14.5,BRASS if i%2==0 else TARNISH,2.75,true)
		draw_line(radial*17.9,radial*20.35,INK,1.7,true)
		_disc(r*15.65,1.0,STRAW if i%2==0 else COPPER)
	draw_set_transform_matrix(bearing)
	_disc(Vector2.ZERO,8,INK)
	_disc(Vector2.ZERO,6.4,BRASS)
	_disc(Vector2.ZERO,5.1,TARNISH)
	_rivet(0,0,2.7)

func _rim_drive(body: Transform2D) -> void:
	# Stays and big ends belong to the two moving axles, not the chassis.
	for axle: Transform2D in [pose.left_wheel,pose.right_wheel]:
		var local := body.affine_inverse()*axle.origin
		var crank := axle*Vector2(8,0)
		var anchor := body*Vector2(local.x*.43,29)
		_coupling(anchor,crank,3.1)
		_rivet(crank.x,crank.y,2.0)
		_rivet(anchor.x,anchor.y,2.6)
	# The sprung leaf and pendant shield occupy the gap below the axle.
	draw_set_transform_matrix(body)
	_plate([-14,31,0,29,14,31,11,43,0,49,-11,43],DEPTH,INK,1.55)
	_line([-13,32,0,30,13,32],COPPER,1.8)
	_line([-10,37,-6,42,0,45,7,41,10,37],BRASS,1.15)
	_wash([-5,35,0,32,5,35,0,42],COPPER)
	_wash([-4,35,0,33,0,40],STRAW)

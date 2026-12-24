extends "life.gd"
## Presentation only. The inherited People session still owns attendance,
## pause/charge timing and the distinction between a return and entering a shop.

func _draw() -> void:
	if not is_instance_valid(session) or not is_visible_in_tree(): return
	if session.interior_id == "mira_shop":
		_mira(550,384,true)
		return
	if not session.interior_id.is_empty(): return
	var frame := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	if frame.intersects(Rect2(452,751,215,305)): _bakery()
	if frame.intersects(Rect2(625,782,244,250)): _mira(815,868,false)
	if frame.intersects(Rect2(873,381,88,68)): _nest()
	if frame.intersects(Rect2(1040,1070,720,128)): _court()
	if frame.intersects(Rect2(1420,790,1430,90)): _street()

func _mira(x: float, y: float, inside: bool) -> void:
	var hello := maxf(welcome,greeting)
	var shoulder := Vector2(-2 * welcome + greeting * 3,sin(age * 3) - 3 * welcome + greeting * 3)
	var root := Vector2(x,y)
	var ring := sin(age * 4) * (.8 + hello)
	var handle := Vector2(-23,-36 + ring)
	var wave := Vector2(21 + 4 * sin(9 * age),-46 - 3 * cos(9 * age))
	var palm := Vector2(15,-21).lerp(wave,hello)
	if returning:
		palm = Vector2(20,-22).lerp(Vector2(25,-32 + sin(age * 3)),welcome).lerp(wave,greeting)
	place(x,y,-1)
	arm(Vector2(-6,-25)+shoulder,handle,SCARLET)
	villager(root,Who.MIRA,-1,shoulder,.05+hello*.09,greeting > .35 or welcome > .7)
	arm(Vector2(4,-24)+shoulder,palm,SCARLET)
	var brass := handle + Vector2(-1,-12)
	stroke([handle,brass],2.3,GILT,1.1)
	chime(root+brass*Vector2(-1,1),1.06,.12 * ring)
	if returning:
		var gift := root+palm*Vector2(-1,1)+Vector2(-1,-5.6)
		loaf(gift,.83,-.22+.09*sin(age*3))
		steam(gift,age)
		if not inside:
			place(653,1013)
			oval(0,0,17,2.5,DUSK)
			oval(0,-1,16,2,LINEN)
			loaf(Vector2(653,1006),1.15,-.04)
			steam(Vector2(653,1006),age+.7)

func _bakery() -> void:
	var t := fposmod(age,11)
	# Keep the two-stage recovery from the slipped first pull. The rope,
	# left hand and cranking wheel all follow the mass in the sling.
	var assist := smoothstep(1.6,2.1,t) - smoothstep(4,4.8,t)
	var effort := sin(PI * clampf((t-.7)/1.3,0,1))
	var pull := .18*effort + .52*smoothstep(1.88,2.86,t) + .48*smoothstep(3,3.9,t)
	pull -= smoothstep(8.25,10.35,t)
	var load := Vector2(580 + 3*sin(t*4)*pull,997 - 151*pull)
	var grip := Vector2(555-assist*6,837+effort*8+sin(t*6)*assist*6)
	_pulley(grip,load,pull)
	var lean := smoothstep(9.8,10.9,t) + 1 - smoothstep(.6,1.3,t)
	var refill := smoothstep(9,9.8,t)
	var cook := Vector2(547,1040)
	var pose := Vector2(4*lean,sin(age*3))
	villager(cook,Who.BAKER,1,pose,-.18*(1-lean),t > 4 and t < 7)
	arm(Vector2(6,-24)+pose,Vector2(17+5*lean,-21-20*lean),MULBERRY)
	arm(Vector2(-6,-23)+pose,Vector2(6,-18),MULBERRY)
	var brace := Vector2(assist*-3+effort*3,effort*4)
	var child := Vector2(535,868)
	var hand := (grip-child)/.72
	villager(child,Who.PIP,1,brace,-.18*assist+.17*effort,t>4 and t<7,.72)
	arm(Vector2(5,-24)+brace,hand,LAGOON,-1)
	arm(Vector2(-3,-24)+brace,hand+Vector2(-5,10),LAGOON)
	var sis := Vector2(496,868)
	var catch := Vector2(6-assist*10,5*assist)
	place(sis.x,sis.y)
	stroke([Vector2(12,-17),Vector2(23,-16+2*assist),Vector2(33,-12)],3.4,ROSE,1.1)
	villager(sis,Who.SIS,1,catch,.09 + assist*.1,t>4 and t<7)
	arm(Vector2(6,-23)+catch,Vector2(21,-16),MULBERRY)
	arm(Vector2(-4,-23)+catch,Vector2(13,-17),MULBERRY)
	_basket(load)
	var reach := smoothstep(4,4.6,t)-smoothstep(6.6,7.4,t)
	var take := smoothstep(5.9,6.7,t)
	var share := smoothstep(4.65,5.35,t)
	var eat := smoothstep(7,7.8,t)
	var chew := sin(t*17)*smoothstep(7,7.3,t)*(1-smoothstep(8.1,8.6,t))
	var porter := Vector2(623,868)
	var bends := Vector2(5*reach,-reach+chew)
	villager(porter,Who.PORTER,-1,bends,.17*reach-.13*eat, eat>.3 and t<9)
	var palm := Vector2(18+10*reach,-20-6*reach-9*eat)
	palm = palm.lerp(Vector2(18,-20),smoothstep(8.2,9,t))
	arm(Vector2(5,-23)+bends,palm,INDIGO)
	arm(Vector2(-6,-24)+bends,Vector2(-19,-25),INDIGO)
	line([-19,-25,-21,-25,-22,-19],1.3,GILT,1)
	chime(Vector2(645,851),.8,-.22+.14*sin(age*3))
	loaf(load+Vector2(-7,-5),.79,-.25)
	var parcel := (load+Vector2(8,-5)).lerp(Vector2(593,836),share)
	parcel = parcel.lerp(Vector2(606,839),take)
	if t < 8.2:
		loaf(parcel,1.0 - take*.36 - .45*eat,.18)
		steam(parcel,age)
	elif refill > 0:
		var added := Vector2(560,1012).lerp(load+Vector2(8,-5),lean*lean)
		loaf(added,refill,.18)
	place(load.x,load.y)
	line([-20,0,-9,1,10,1,20,0],3.5,COPPER,1.3)
	line([-19,-1,-5,0,9,0,19,-1],1.4,GILT)

func _pulley(grip: Vector2, load: Vector2, pull: float) -> void:
	place(0,0)
	fill([603,867,604,774,562,774,561,768,613,767,613,866],WOOD,1.8,COPPER)
	line([562,768,613,767,613,866],1.25,GILT)
	line([608,795,586,772],5,COPPER,1.4)
	line([607,792,586,771],1,GILT)
	for y in [776,794,858]:
		line([602,y,614,y-1],5,INDIGO,1.1)
		stud(609,y,1.6)
	stroke([grip+Vector2(-7,19),grip,Vector2(572,779)],2.6,BRASS,1.2)
	stroke([Vector2(588,779),load-Vector2(0,25)],2.3,BRASS,1.2)
	stroke([Vector2(589,779),load+Vector2(1,-25)],.76,LIGHT)
	place(580,779,1,1,-pull*17)
	dot(0,0,8,COPPER,1.6)
	dot(0,0,6.5,DUSK)
	for i in 3:
		var v := Vector2.from_angle(PI*i/3)*7
		stroke([v,-v],2,BRASS)
	stud(0,0,3)
	place(580,779)
	draw_arc(Vector2.ZERO,8.4,PI,TAU,14,GILT,1.6,true)

func _basket(load: Vector2) -> void:
	place(load.x,load.y)
	line([-18,0,0,-25,18,0],2.1,BRASS,1.1)
	line([-18,0,0,-25,18,0],.88,LIGHT)
	stud(0,-25)
	fill([-19,-1,19,-1,14,13,9,15,-12,15,-15,13],WOOD,1.9,COPPER)
	for j in range(-2,3):
		line([j*7,2,j*5,13],2.5,WOOD)
	for j in 3:
		var y := 4+j*3
		line([-16+j,y,-7,y+1,7,y+1,16-j,y],1.5,BRASS)
		line([4,y+1,12,y],1,LIGHT)
	fill([-12,2,0,2,-2,8,-10,10],MERLOT,1,ROSE)
	line([-10,8,-3,6],1.1,LIGHT)
	line([-12,13,12,13],1.2,COPPER)

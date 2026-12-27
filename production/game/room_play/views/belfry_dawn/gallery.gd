extends "res://rooms/plains/p06/visual/paint.gd"
## The two fixed piers support the central 96 units of each grating.
## Their outer struts and the two lifts leave with the extra floor.
const Yard = preload("res://game/room_play/stage/p21.gd")
const IRON := Color("18172f")
const JAM := Color("543040")
const LAMP := Color("fff3b6")
var rig: Yard.YardRig
var court: Rect2
var veil: Texture2D

func _draw() -> void:
	rng.seed = 2841
	for index in rig.decks.size():
		var body := rig.decks[index]
		if not body.collision_layer: continue
		var slab: Rect2 = body.get_meta(&"world_ground")
		_projection(slab,index)
		if index < 2:
			_hoist(slab,index)
			_plank(slab)
		else:
			_grate(slab,index)

func _projection(rect: Rect2, index: int) -> void:
	var start := rect.position+Vector2(-2,2)
	var end := start+Vector2(rect.size.x+4,0)
	var reach := 133. if index<2 else 72.
	var drop := Vector2(.47,1)*reach
	draw_polygon([start,end,end+drop,start+drop],[Color(IRON,.34 if index<2 else .21)],
		[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],veil)
	var size := Vector2(rect.size.x*.78,20)
	draw_texture_rect(halo,Rect2(rect.get_center()+Vector2(4,7)-size,size*2),false,Color(IRON,.46))

func _socket(a: Vector2, radius: float, sheen: Color) -> void:
	dot(a,radius,IRON)
	dot(a,radius*.77,sheen)
	dot(a+Vector2(0,.38),radius*.44,JAM)
	dot(a-Vector2(.46,.52),radius*.35,LAMP)

func _hoist(rect: Rect2, index: int) -> void:
	for side in 2:
		# The inner cable carries both boards through a common clevis.
		var x: float = rect.position.x+(12 if index==0 else 11) if side==0 else rect.end.x-(10 if index==0 else 11)
		var y := rig.open[0].end.y if index==1 and not side else court.position.y-14.
		var stop := rect.position.y
		box(x-1.5,y,3,stop-y,Color("191b32df"))
		box(x-1.1,y,.7,stop-y,Color("e2a065b0"))
		for k in range(int(y)+3,int(stop)-26,6):
			l(Vector2(x-1,k),Vector2(x+1,k-2),Color("ffcf7663"),.85)
		for k in [y+7,stop-21]:
			box(x-2.8,k,5.6,13,IRON)
			box(x-1.6,k+1,3.2,11,"42686a")
			for off in [0,4,9]:
				box(x-3.5,k+off,7,3.5,IRON)
				box(x-2.7,k+off+.8,5.4,1.6,"d79452")
				box(x-2,k+off+.7,1.8,1.4,LAMP)
		ring(Vector2(x,stop-4),4.3,IRON,2.7)
		ring(Vector2(x,stop-4),4.2,"cf8142",1.1)
		for sign_x in [-1.,1.]:
			l(Vector2(x,stop-11),Vector2(x+sign_x*8,stop+1),IRON,3.1)
			l(Vector2(x-.6,stop-11),Vector2(x-.6+sign_x*8,stop+1),"efa855",1.1)

func _plank(slab: Rect2) -> void:
	var w := slab.size.x
	var h := slab.size.y
	place(slab.position.x,slab.position.y)
	p([Vector2.ZERO,Vector2(w,0),Vector2(w,h-4),Vector2(w-4,h),Vector2(4,h),Vector2(0,h-4)],IRON)
	box(2,2,w-4,8,"904644")
	box(2,3,w-4,4,"cd7646")
	box(2,2,w-4,1,"ffc16a")
	box(5,9,w-10,1,"633341")
	box(7,h-2.5,w-14,1,"446467")
	for i in 17:
		var x: float = r(14,w-26)
		var y: float = r(4,9)
		slash(Vector2(x,y),Vector2(x+r(3,12),y-.8),r(.3,1.1),fade(pick(["eea761","682b35"]),r(.35,.72)))
	for i in 6:
		var x := lerpf(19,w-19,i*.2)
		box(x-1.5,1,3,10,JAM)
		box(x,1,1.1,8,"f2bd6e")
		dot(Vector2(x-1,8),1,IRON)
	for x in [11.,w-11]:
		var at := Vector2(x,6.6)
		p([at+Vector2(-7,-6),at+Vector2(7,-6),at+Vector2(5,6),at+Vector2(-5,6)],IRON)
		box(x-4,1.2,8,10,"c47146")
		box(x-2,1,4,10,"ffc574")
		_socket(at,4.3,Color("e59848"))
	box(0,0,w,1.8,"ffdd83")
	box(0,0,w,.8,LAMP)
	reset()

func _leg(point: Vector2, side: float, extension: float) -> void:
	var height := court.end.y-point.y
	draw_set_transform(point,0,Vector2(side,1))
	# Beyond these slim, blue-grey piers the ground swell is never blocked.
	var base := Color("243049bb")
	var edge := Color("5c9a91b0")
	var copper := Color("c48351d4")
	for sign_x in [1.,-1.]:
		if sign_x<0 and extension==0: continue
		var join := Vector2(0,24)
		var toe := Vector2(34 if sign_x>0 else 4.-extension,0)
		l(join,toe,base,6.2)
		l(join-Vector2(0,1),toe-Vector2(0,1),edge,1.3)
		var kink := Vector2(13*sign_x,0)
		p([Vector2.ZERO,join,kink],base)
		beam(kink,Vector2(1,18),2.3,Color("285557aa"))
	var foot := Vector2(0,height)
	p([Vector2(-6,0),Vector2(6,0),foot+Vector2(3,0),foot-Vector2(3,0)],base)
	box(-4,2,3,height-3,"2c6066")
	box(-4,2,1.2,height-3,edge)
	box(1,0,1.8,height,Color("3c656ea9"))
	for y in [2.,20.,height-17]:
		box(-7,y-1,14,6,base)
		box(-6,y,12,2.7,copper)
		box(-5,y,4,.9,"e9b975")
		dot(Vector2(1,y+1.3),1.2,base)
	p([foot-Vector2(7,12),foot+Vector2(7,-12),foot+Vector2(12,0),foot-Vector2(12,0)],"27364a")
	box(-5,height-11,9,8,"385b65")
	box(-11,height-4,22,2,copper)
	reset()

func _grate(slab: Rect2, index: int) -> void:
	var w := slab.size.x
	var end := slab.end
	var ext := w-Yard.SHORT_WIDTH
	var start := slab.position.x+(ext if index==2 else 0.)
	var stop := start+Yard.SHORT_WIDTH
	_leg(Vector2(start+12,end.y),1.,ext if index==2 else 0.)
	_leg(Vector2(stop-12,end.y),-1.,ext if index==3 else 0.)
	if ext>0:
		if index==2: _lattice(slab.position,ext,slab.size.y,1)
		else: _lattice(Vector2(stop,slab.position.y),ext,slab.size.y,-1)
	_lattice(Vector2(start,slab.position.y),Yard.SHORT_WIDTH,slab.size.y,1 if index==2 else -1)

func _lattice(at: Vector2, w: float, h: float, normal: float) -> void:
	place(at.x,at.y)
	var n := roundi(w/12.)
	for i in n-1:
		var x := w*(i+1)/n
		var a := Vector2(x-2.5*normal,2)
		var b := Vector2(x+2.5*normal,h-1)
		l(a,b,IRON,4.5)
		l(a,b,"387471",2.6)
		l(a-Vector2(.68,0),b-Vector2(.68,0),"ffb15f",1.4)
		l(a,a.lerp(b,.42),"ffdc87",1.)
	box(0,0,w,3.8,IRON)
	box(0,1,w,1.6,"c77140")
	box(0,h-2.8,w,2.8,IRON)
	box(1,h-2.5,w-2,.75,"638888")
	for i in n:
		var x := (i+.5)*w/n
		box(x-1.1,1,1.4,2.3,"512f3c")
		box(x-.6,1,1.1,1.45,"ffc06f")
	for x in [4.,w-4]:
		box(x-4,0,8,h,IRON)
		box(x-2.6,1,5.2,h-3,"ac5f41")
		box(x-2.6,2,5.2,4,"f7ac58")
		box(x-2.6,3,1.4,6,"ffe687")
		_socket(Vector2(x,6),2.8,Color("cd8754"))
	box(0,0,w,1.35,LAMP)
	reset()

extends "res://rooms/plains/p06/visual/paint.gd"
## Thin rails and the little witness bell sit in front of the wreck. The
## grating itself, its moving struts and all atmospheric paint stay behind.
const Yard = preload("res://game/room_play/stage/p21.gd")
const Crest = preload("res://game/combat/weapons/presentation/tide_wave_visual.gd")
const SIGNAL_TIME := .18
const TRAVEL_TIME := .52
const INK := Color("16182f")
var court: Rect2
var rig: Yard.YardRig
var confirmed := false
var echo := -1.
var elapsed := 0.
var bell: Vector2

func sample(delta: float) -> void:
	elapsed += delta
	if not confirmed and rig.fight.session.state.has(rig.fight.encounter.completion_flag):
		confirmed = true
		echo = 0.
	elif echo>=0:
		echo += delta
		if echo>SIGNAL_TIME+TRAVEL_TIME+.3: echo = -1.
	if is_visible_in_tree(): queue_redraw()

func _front(time: float) -> float:
	return lerpf(bell.x,court.end.x,clampf((time-SIGNAL_TIME)/TRAVEL_TIME,0,1))

func wing(time: float) -> float:
	return _front(time)-22*smoothstep(0,.25,(time-SIGNAL_TIME)/TRAVEL_TIME)

func _draw() -> void:
	var arena := rig.fight.arena
	for i in rig.decks.size():
		var body := rig.decks[i]
		if not body.collision_layer: continue
		var slab: Rect2 = body.get_meta(&"world_ground")
		var hero := rig.fight.session.player.position
		# Preserve the launcher's silhouette. Bring the edge forward only
		# where it catches the boots or the rolling body crosses the deck.
		var landing := slab.grow(30).has_point(hero+Vector2(0,18))
		var crossing := false
		if rig.fight.boss and not arena.cleared:
			var motor := rig.fight.boss.encounter.motor
			crossing = absf(motor.position.x-slab.get_center().x)<slab.size.x*.5
		if i<2 or landing or crossing: _front_rail(slab,i)
		if not arena.started or arena.sealed or arena.cleared: continue
		# The inspection plates only lose the OUTER bays. The cross
		# hatching persists until the very tick the collision changes.
		if i>=2:
			if i==3: slab.position.x += Yard.SHORT_WIDTH
			slab.size.x -= Yard.SHORT_WIDTH
		_warning(slab,arena.drop_warning)
	if rig.fight.arena.cleared:
		_chime()
		if echo>=0: _answer()

func _front_rail(slab: Rect2, i: int) -> void:
	var a := slab.position
	var b := Vector2(slab.end.x,a.y)
	var glint := a.lerp(b,.5+.39*sin(elapsed*1.6+i))
	var halo_size := Vector2(36,5)
	draw_texture_rect(halo,Rect2(glint-halo_size,halo_size*2),false,Color("ffbe6561"))
	l(a+Vector2(0,1.9),b+Vector2(0,1.9),INK,2.5)
	l(a+Vector2(0,.8),b+Vector2(0,.8),"ffdf85",1.55)
	l(glint-Vector2(8,-.6),glint+Vector2(8,.6),"fffbd4",1.4)
	for point: Vector2 in [a,b-Vector2(4,0)]:
		box(point.x,point.y+1.5,4,3,INK)
		box(point.x+1,point.y+1,2,2.5,"e7914f")

func _warning(slab: Rect2, remaining: float) -> void:
	var flash := Color("ff6932").lerp(Color("fff5ad"),.5+.5*cos(16*remaining))
	place(slab.position.x,slab.position.y)
	var stop := slab.size.x
	box(0,2,stop,slab.size.y-3,Color("7b2839c7"))
	for x in range(4,int(stop)-7,12):
		l(Vector2(x,slab.size.y-2),Vector2(x+5,3),flash,3.2)
	for side in [7.,stop-7]:
		var base := Vector2(side,slab.size.y+5+2*sin(19*remaining))
		var path := [base+Vector2(-4,3),base,base+Vector2(4,3)]
		line(path,INK,4.5)
		line(path,flash,2)
	reset()

func _chime() -> void:
	var angle := 0.0 if confirmed else sin(elapsed*5)*.24
	var at := bell-Vector2(0,34)
	var center := at+Vector2(0,28).rotated(angle)
	var shine := .5+.5*sin(elapsed*5)
	if not confirmed:
		glow(center,51+shine*14,"ffb455",.46)
		glow(center,24+shine*4,"ffce70",.65)
		for a: float in [-.8,PI-.8]:
			draw_arc(center,15+5*shine,a,a+1.25,18,Color("fffbc1",.88-shine*.5),1.6,true)
	var metal := Crest.SUN if not confirmed else Color("b58a55")
	place(at.x,at.y,angle)
	l(Vector2.ZERO,Vector2(0,22),INK,3.3)
	l(Vector2(-.4,0),Vector2(-.4,21),metal,1.15)
	for y in [2.,16.]:
		dot(Vector2(0,y),4,INK)
		dot(Vector2(0,y),2.5,metal)
		dot(Vector2(-.5,y-.7),1.1,"fff4bb")
	dot(Vector2(0,33),4.1,INK)
	dot(Vector2(0,33),2.5,Crest.FOAM if confirmed else Crest.SUN)
	p([Vector2(-12,32),Vector2(-7,24),Vector2(-6,20),Vector2(0,17),Vector2(6,20),
			Vector2(7,24),Vector2(12,32)],INK)
	p([Vector2(-8,29),Vector2(-5,24),Vector2(-4,21),Vector2(0,19),Vector2(4,21),
			Vector2(5,24),Vector2(8,29)],metal)
	p([Vector2(-1,19),Vector2(4,21),Vector2(7,29),Vector2(2,29)],"a34c36")
	box(-5,25,10,1.6,"8b4931")
	box(-9,29,18,1.2,"ffe69a")
	l(Vector2(-3,22),Vector2(-5,27),"fffac7",1.7)
	reset()
func _answer() -> void:
	if echo<SIGNAL_TIME:
		Crest.charge(self,bell-Vector2(7,0),Vector2.RIGHT,echo/SIGNAL_TIME)
		return
	var t := (echo-SIGNAL_TIME)/TRAVEL_TIME
	if t<.35: Crest.launch(self,bell,Vector2.RIGHT,t/.35)
	if t>=1:
		var u := minf(1,(t-1)*TRAVEL_TIME/.3)
		for i in 12:
			var at := Vector2(court.end.x-4,483+i*8)
			var dir := Vector2(-10-(i*31)%37,sin(i*4.1)*20)
			draw_line(at+dir*u,at+dir*(u+.2),Color(Crest.FOAM if i%2 else Crest.SUN,1-u),2)
		return
	var crest := PackedVector2Array()
	var width := PackedFloat32Array()
	var opening := smoothstep(0,.25,t)
	for i in 25:
		var y := (i-12)/12.0
		crest.append(Vector2(lerpf(_front(echo),wing(echo),y*y),bell.y+y*lerpf(10,49,opening)))
		width.append(.1+.9*sqrt(1-y*y))
	Crest._band(self,crest,width,0,-77*opening-.1,Color(Crest.SEA,.97),Color(Crest.SEA,0))
	Crest._band(self,crest,width,3,-17,Crest.INK,Crest.DEEP)
	Crest._band(self,crest,width,1.5,-15,Crest.FOAM,Crest.SEA)
	Crest._band(self,crest,width,0,-10,Crest.HOT,Crest.SUN)
	Crest._band(self,crest,width,-1,-7,Crest.HOT,Crest.HOT)

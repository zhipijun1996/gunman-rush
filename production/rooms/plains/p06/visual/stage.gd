extends "paint.gd"
## The cached surface remains behind sail shadows. Moving parts sample the room.
const Ground = preload("ground.gd")
const Paint = preload("paint.gd")
const Wind = preload("wind.gd")
const AIR = "6efde3"

var flags: Array[Vector2] = []
var s: Dictionary
var t: float

const NEST := Vector2(1186,572)
var _release_tick := -60
var _wing := 0.0
var _mother: Transform2D
var _flight := 0.0
var _birds: Paint
var _fixed_pose := []

func present(geom: Dictionary, state: Dictionary) -> void:
	g = geom
	s = state
	t = s.time
	if not halo:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var radial := Image.create(96,96,false,Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var a := Vector2(x-47.5,y-47.5).length()/48.
				radial.set_pixel(x,y,Color(1,1,1,pow(maxf(0.,1.-a),2.45)))
		halo = ImageTexture.create_from_image(radial)
		_cache_ground()
		_birds = Paint.new()
		_birds.halo = halo
		_birds.draw.connect(creatures)
		add_child(_birds)
	_pose_birds()
	if _fixed_pose.is_empty() or _fixed_pose != _hardware_pose():
		queue_redraw()
	else:
		_birds.queue_redraw()

# Keep the original vector commands for stationary machinery, including
# the anti-aliased chain links. A visible moving part always draws live.
func _hardware_pose() -> Array:
	if s.atlas or s.phase == "rising" or s.bridge in [1,2]: return []
	var window: Rect2 = s.view.grow(60)
	for a in flags:
		if window.has_point(a): return []
	for side in ["L","R"]:
		if s[side].state == 1 or visible_at(pt(g[side].bell),230): return []
	return [s.view,s.deck,s.phase,s.bridge,s.shortcut,s.latch,
		s.L.state,s.L.hoist,s.R.state,s.R.hoist]

func _cache_ground() -> void:
	# Two 2360 x 2720 targets stay within the 4096 WebGL texture limit.
	# Both viewports render the same immutable world once at camera scale.
	var scenery := Ground.new()
	scenery.g = g
	scenery.halo = halo
	scenery.texture_filter = texture_filter
	flags = scenery.flags
	var landscape := World2D.new()
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	for i in 2:
		var capture := SubViewport.new()
		capture.size = Vector2i(2360,2720)
		capture.transparent_bg = true
		capture.disable_3d = true
		capture.render_target_update_mode = SubViewport.UPDATE_ONCE
		capture.world_2d = landscape
		add_child(capture)
		capture.canvas_transform = Transform2D(0,Vector2.ONE*1.6,0,Vector2(-2360*i,0))
		if i == 0: capture.add_child(scenery)
		var cached := Sprite2D.new()
		cached.z_index = -2
		cached.centered = false
		cached.texture = capture.get_texture()
		cached.scale = Vector2.ONE / 1.6
		cached.position.x = 1475*i
		cached.material = blend
		add_child(cached)

func visible_at(a: Vector2, margin := 90) -> bool:
	return s.view.grow(margin).has_point(a)

func _draw() -> void:
	if s.is_empty(): return
	_fixed_pose = _hardware_pose()
	pennants()
	machines()
	# A room atlas can also request a draw outside present().
	_birds.queue_redraw()

func pennants():
	var dyes=["cd5264","f8d786","30736e"]
	for i in flags.size():
		var a=flags[i]
		if not visible_at(a,60):continue
		var f=Wind.field(a.x,a.y,t)
		var pulse=sin(a.x*.17+t*5.)
		var tip=a+Vector2(-11-19*f+3*pulse,28-12*f+7*cos(i*5.)+3*sin(t*6.+i))
		var mid=a.lerp(tip,.52)+Vector2(-1,2*pulse)
		var n=(tip-a).normalized().orthogonal()
		p([a-n*4,a+n*4,mid+n*2,tip,mid-n*2],fade(dyes[i%3],.86))
		line([a+n*3,mid+n*1.4,tip],"fff1c483",.8)

func chime(side,d):
	var info=s[side]
	var a=pt(g[side].bell)
	if visible_at(a,230):
		var active=info.state!=0
		var c=AIR if active else "ffac42"
		var f=Wind.field(a.x,a.y,t)
		var swing=sin(info.age*11)*exp(-info.age*2.)*d if active else 0.
		for i in 3:
			place(a.x-(61+i*12)*d,a.y-91+max(0,i-1)*8,.035+.10*f+.036*sin(t*3+i)+swing*.2)
			var h=41+i*7
			l(Vector2.ZERO,Vector2(0,h),DEEP,1.65)
			l(Vector2(0,h),Vector2(0,h+34),DEEP,8)
			l(Vector2(0,h+1),Vector2(0,h+32),"ab5651",5)
			l(Vector2(1,h+1),Vector2(1,h+31),GOLD,2)
			box(-2,h+2,4,1.6,EDGE)
			box(-2,h+28,4,1.8,c)
			slash(Vector2(1,h+2),Vector2(1,h+21),.85,LIGHT)
			dot(Vector2(0,h+35),1.7,DEEP)
		place(a.x,a.y-84,.024*sin(t*2)+.47*swing)
		sprite("props/meadow",Rect2(44,40,468,472),Rect2(-37,-2,74,74))
		for i in [-1,0,1]:
			var q=Vector2(i*12,39.5)
			slash(q-Vector2(0,5.4),q+Vector2(0,5.4),3.65,DEEP)
			slash(q-Vector2(0,3.8),q+Vector2(0,3.8),2.15,c)
			dot(q,1.25,LIGHT)
			if active: glow(q,16,c,.7)
		if info.age<1.2 and active:
			for j in 3:
				var u=clampf((info.age-j*.13)*1.2,0,1)
				if u>0 and u<1:
					ring(Vector2(0,53),22+u*126,fade("fffbcd",sin(u*PI)),3.-u*2.6)
		box(-3.8,66,7.6,19,DEEP)
		box(0,67,2,16,GOLD)
		# Striking shoe echoes the three cutouts in the bell skirt.
		p([Vector2(-5,70),Vector2(5,70),Vector2(13,84),Vector2(0,101),Vector2(-13,84)],DEEP)
		line([Vector2(-5,70),Vector2(-13,84),Vector2(0,101),Vector2(13,84),Vector2(5,70)],DEEP,1.3)
		slash(Vector2(0,73),Vector2(0,97),9,c)
		p([Vector2(8,83),Vector2(0,74),Vector2(-1,84),Vector2(0,93)],LIGHT)
		line([Vector2(-11,84),Vector2(0,99),Vector2(11,84)],GOLD,1.5)
		glow(Vector2(0,84),30,c,.51)
		if not active:
			for i in 2:
				var q=Vector2(d*(19+i*8+sin(t*4)*2),84)
				line([q+Vector2(6*d,-6),q,q+Vector2(6*d,6)],DEEP,5)
				line([q+Vector2(6*d,-6),q,q+Vector2(6*d,6)],LIGHT,2.35)
		reset()
	if info.state==1 and visible_at(info.wave,76):
		glow(info.wave,73,AIR,.91)
		dot(info.wave,8,AIR)
		dot(info.wave,5,LIGHT)

func machines():
	var deck=s.deck
	for side in ["L","R"]:
		var info=s[side]
		var d=1 if side=="L" else -1
		chime(side,d)
		var dock=g[side].dock
		var base=pt(dock)+Vector2(44-44*d,0)
		if visible_at(base,102):
			place(base.x,base.y,d*(1.-info.hoist)*1.35)
			var delta=Vector2(88*d,0)
			l(Vector2.ZERO,delta,DEEP,9)
			l(Vector2.ZERO,delta,"67ffee" if info.state==2 else WET,3)
			for j in 6:
				var x=j*14*d if d==1 else -(j+1)*14
				box(x,0,12,9,DEEP)
				box(x+1,1,10,5,WET)
				dot(Vector2(x+6,4),1.55,GOLD)
			reset()
			if info.state==2: plank(pt(dock),88)
			wheel(base,9)
		var q=deck.position+Vector2(13 if d==1 else 147,8)
		if visible_at(q,95):
			wheel(q,13)
			dot(q,6,"52fce2" if info.state==2 else ROSE)
			if info.state!=2:
				for i in 6:
					var v=q.lerp(base,(i+.5)/6.)
					ring(v,6,DEEP,3)
					ring(v,6,GOLD)
	if s.view.intersects(Rect2(1690,975,290,160)):
		var bridgecolor=mix("ff4435","ffbf55",.35+.35*sin(t*18)) if s.bridge in [1,2] else co(EDGE if not s.bridge else WET)
		for i in 2:
			place(1728+i*216,1004,(PI*.5-.07)*(1-2*i) if s.bridge==3 else 0)
			for j in 6:
				var x=j*18 if i==0 else -(j+1)*18
				box(x,0,17,21,DEEP)
				box(x,0,17,4,bridgecolor)
				box(x+2,6,12,8,WET)
				box(x+2,15,12,2,TIDE)
				dot(Vector2(x+8,9.5),2,GOLD)
			wheel(Vector2.ZERO,11)
			reset()
	if s.view.intersects(Rect2(1928,1220,345,42)):
		if s.shortcut: plank(Vector2(1944,1237),308)
		else:
			for x in [1944,2252]: wheel(Vector2(x,1241),10)
	if visible_at(Vector2(134,666),120):
		for x in [119,134,149]:
			box(x-4,575,9,28 if s.latch else 193,DEEP)
			box(x-2,575,3,28 if s.latch else 193,GOLD)
		if not s.latch:
			wheel(Vector2(134,666),25)
			ring(Vector2(134,666),14,LIGHT,3)
	if not visible_at(deck.get_center(),190): return
	plank(deck.position,160)
	var a=deck.position
	line([a+Vector2(14,12),a+Vector2(46,40),a+Vector2(116,40),a+Vector2(146,12)],DEEP,8)
	line([a+Vector2(14,11),a+Vector2(46,39),a+Vector2(116,39),a+Vector2(146,11)],GOLD,2)
	feather_lift(a+Vector2(80,0))

func feather_lift(a):
	var engaged=s.phase!="bound"
	var c=AIR if engaged else "e99f60"
	for d in [-1,1]:
		var powered=s["L" if d<0 else "R"].state==2
		var metal=AIR if powered else "c07948"
		for i in 3:
			var pos=a+Vector2(d*16,17+i*7)
			var tooth=a+Vector2(d*(59-8*i),13+i*9)
			slash(pos,tooth,6,DEEP,-d*2)
			slash(pos,tooth,3,WET,-d*2)
			slash(pos,tooth,2.0 if powered else 1.35,metal,-d*2)
		for j in 3:
			var pos=a+Vector2(d*(15+9*j),38)
			dot(pos,2.3,DEEP)
			dot(pos,1.3,EDGE)
	var centre=a+Vector2(0,24)
	oval(centre,24,23,DEEP)
	for i in 12:
		var e=Vector2.from_angle(i*TAU/12+(t*2.1 if s.phase=="rising" else 0.))
		l(centre+e*19,centre+e*22,c,3)
	wheel(centre,19)
	if engaged:
		glow(centre,48,c,.67)
		ring(centre,11,c,1.6)
		dot(centre,7,LIGHT if s.phase=="rising" else AIR)
	if s.phase=="rising":
		for j in 11:
			var f=fposmod(j*.174+t*.95,1)
			var q=centre+Vector2(cos(j*4.)*(22+41*f),f*124)
			slash(q,q+Vector2(-4,18),1.6,fade(c,sin(f*PI)))
			dot(q,2,fade(LIGHT,sin(f*PI)))


func offer_gift(_amount: int) -> void:
	_release_tick = s.tick + 1

func _pose_birds() -> void:
	_flight = clampf(s.age / s.flight,0,1) if s.phase=="joining" else (1. if s.saved else 0.)
	var angle := sin(t*2.3)*.036 + .15*sin(PI*_flight)
	angle -= smoothstep(.86,1.,_flight)*(.10+.04*sin(t*3.3))
	var origin := NEST + Vector2(28,-6)
	# Crouch, throw the head up and beat the near wing. On write failure
	# hold the anticipation pose until the real drops are issued.
	var windup: float = s.windup
	var elapsed := (float(s.tick)-_release_tick)/60.
	var crouch := sin(PI*windup)
	var toss := smoothstep(.55,1.,windup)
	_wing = smoothstep(.16,.94,windup)
	if elapsed >= 0. and elapsed < .62:
		toss = 1.-smoothstep(.04,.46,elapsed)
		_wing = 1.-smoothstep(.0,.19,elapsed) + .44*sin(PI*smoothstep(.19,.62,elapsed))
	angle = lerpf(angle-.18*crouch,.35,toss)
	origin.y += 3.*crouch
	var tip := Vector2(-24,-27-.52*sin(t*3.))
	origin = origin.lerp(s.beak-tip.rotated(angle),toss)
	_mother = Transform2D(angle,origin)

# Hinge the existing blue primary feathers at the shoulder.
const FEATHERS := [
	Vector2(678,306), Vector2(693,283), Vector2(743,270), Vector2(776,272),
	Vector2(852,303), Vector2(898,314), Vector2(873,329), Vector2(884,351),
	Vector2(856,360), Vector2(874,369), Vector2(828,377), Vector2(786,373),
	Vector2(779,377), Vector2(727,371), Vector2(693,348)
]
func _beat_wing() -> void:
	if _wing <= 0.: return
	var shoulder := Vector2(2,-20)
	var uv := PackedVector2Array()
	var points := PackedVector2Array()
	var texture: Texture2D = ART.crest
	for point: Vector2 in FEATHERS:
		uv.append(point/texture.get_size())
		var feather := (point-Vector2(706,308))*.153
		points.append(shoulder+feather.rotated(-1.48*_wing)*(1.+.33*_wing))
	_birds.draw_colored_polygon(points,Color.WHITE,uv,texture)

func creatures():
	var flying=_flight<1. and s.phase=="joining"
	var chick=(s.deck.position+Vector2(39,0)).lerp(NEST+Vector2(-14,-9),_flight)+Vector2(0,-sin(_flight*PI)*105)
	if visible_at(NEST,130):
		_birds.glow(NEST+Vector2(0,-26),68,"ffcb82",.33)
		_birds.sprite("props/meadow",Rect2(20,644,612,284),Rect2(NEST-Vector2(75,46),Vector2(150,66)),Color("cdc9e3"))
		_birds.draw_set_transform_matrix(_mother)
		var h=sin(t*3.)*1.05
		_birds.sprite("crest",Rect2(530,91,575,359),Rect2(-25,-53-h,88,55+h))
		_beat_wing()
		_birds.reset()
	if visible_at(chick,70):
		if not flying: _birds.oval(chick,12,2.5,"251438bd")
		var angle=sin(t*2.3)*.036
		var h=sin(t*3.)*1.05
		if flying: angle=-.32*cos(PI*_flight)*(1.-smoothstep(.80,1.,_flight))
		angle -= .12*smoothstep(.90,1.,_flight)
		_birds.place(chick.x,chick.y,angle)
		var bounds=Rect2(-18,-30+h,34,31-h)
		for n in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			_birds.sprite("crest",Rect2(1178,168,302,280),Rect2(bounds.position+n*1.1,bounds.size),Color("120e22"))
		_birds.sprite("crest",Rect2(1178,168,302,280),bounds)
		if flying:
			var y=sin(t*24)*14
			for i in 3:
				var target=Vector2(-24+4*i,-18+4*i+y)
				_birds.slash(Vector2(-1,-13),target,4,DEEP)
				_birds.slash(Vector2(-3,-13),target+Vector2(2,1),2.6,"7ac3b2")
		_birds.reset()

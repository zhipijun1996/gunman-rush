extends "../patrol_dawn/enamel.gd"
## The diaphragm is the real pickup sprite. These two banks of pipes play
## into its socket, then close their shutters around an empty, dark grille.
const Study := preload("../p18.gd")
const Wave := preload("res://game/combat/weapons/presentation/tide_wave_visual.gd")
var study: Study

func _draw() -> void:
	var acquisition := study.session.acquisition
	var lifting := acquisition.active and is_instance_valid(acquisition.presentation)
	var held := lifting or study.claimed
	var age := acquisition.elapsed if lifting else 2.
	var open := 1.-smoothstep(.02,.43,age) if held else 1.
	var note := (.58+.26*sin(study.clock*3.6))*open
	var transfer := smoothstep(0,.22,age)*(1.-smoothstep(.54,1.6,age)) if lifting else 0.
	var center := study.session.content_sites.pulse_diaphragm.global_position
	var shimmer := note+transfer
	_halo(center,Vector2(100,76),Color("ffad48"),.42*shimmer)
	_case(center,shimmer)
	_halo(Vector2(0,34),Vector2(68,29),GLAZE,.26 if held else .13)
	_socket(center+Vector2(0,1),open,note)
	draw_set_transform(Vector2.ZERO)
	if lifting:
		_take(center,acquisition.presentation,age,transfer)
	elif not held:
		_crown(center,note)

func _case(at: Vector2, light: float) -> void:
	draw_set_transform(at)
	_oval(4,55.6,58,1.6,Color("1b203878"))
	_plate([-51,50, -46,39, -30,34, -23,10, 23,10, 30,34, 46,39, 51,50],DEPTH)
	# The highest pipes are on the outside. The leaflet mouths, dark bores
	# and bright cut lips face the same upper-left window on both sides.
	for side: int in [-1,1]:
		for j in 3:
			var y := 9.-j*10.+(2. if j==1 else 0.)
			var x := (27.+9.*j)*side
			draw_set_transform(at+Vector2(x,y))
			var h := 42.-y
			var lit := clampf(light+.19*sin(study.clock*3.9-j*1.3),0.,1.) if light>0 else 0.
			_plate([-4,h, -4,3, -5,-1, -5,-3, 5,-6, 5,-2, 4,3, 4,h],TARNISH,INK,1.5)
			_wash([-3.3,2, .8,1, .8,h, -3.3,h],COPPER)
			_wash([-2.9,2, -1.2,2, -1.2,h-6, -2.9,h-3],BRASS)
			_wash([-3.5,-1, -4.2,-3, 4,-5, 2,-2],INK)
			_line([-4.8,-3, 4.8,-5.7],STRAW.lerp(PEARL,lit),1.7)
			_line([-4.3,1.3, 4,0],SEAM,1.5)
			_line([-3.3,2.2, 2.5,1],STRAW,1.1)
			_wash([-2.6,8, .2,5, 2.65,8, 2.3,13, -2.6,13],INK)
			_line([-2,13, 2.2,13],BRASS.lerp(PEARL,lit),1.45)
			_line([2.7,17, 2.7,h-5],BRASS,.75)
			if lit>.02:
				_halo(Vector2(0,-3),Vector2(14,13),STRAW,lit*.7)
				_line([-2,10, .2,8, 2.2,11],Color(PEARL,lit),1.45)
		draw_set_transform(at,0,Vector2(side,1))
		_plate([20,23, 35,30, 46,27, 55,15, 52,33, 41,42, 20,48],ENAMEL,INK,2.1)
		_wash([25,28, 36,31, 46,28, 53,20, 49,30, 39,35],GLAZE)
		_wash([24,33, 36,37, 49,32, 42,40, 19,46],BLUED)
		_line([25,34, 37,36, 48,31, 54,21],STRAW if side<0 else BRASS,1.3)
		_rivet(35,36,1.85)
		_plate([18,46, 14,24, 22,10, 28,16, 26,29, 36,43],BLUED)
		_wash([22,15, 26,18, 24,28, 30,40, 24,37, 20,26],ENAMEL)
		_line([25,19, 24,28, 33,42],BRASS,1.2)
		_rivet(23,28,2.7)
	draw_set_transform(at)
	_plate([-56,55, -56,51, -51,48, -50,44, -28,44, -17,39, 17,39,
			28,44, 50,44, 51,48, 56,51, 56,55],DEPTH)
	_wash([-50,46, 50,46, 49,50, -49,50],ENAMEL)
	_line([-50,44, -31,44, -18,39, 17,39, 30,44, 49,44],BRASS,1.9)
	_line([-54,51, -31,51, -19,49, 20,49, 31,51, 54,51],TARNISH,1.5)
	_line([-54,50, -30,50, -12,48],STRAW,1.)
	for i in range(-3,4):
		var x := i*4.4
		_line([x,20, x,45],INK,3.8)
		_line([x,22, x,42],GLAZE,1.25)
		_line([x,38, x,43],BRASS,1.55)
	for side: int in [-1,1]:
		_rivet(side*45,48,1.75)
		_rivet(side*21,44,2.4)

func _socket(at: Vector2, open: float, light: float) -> void:
	draw_set_transform(at)
	_disc(Vector2.ZERO,24.,INK)
	_disc(Vector2.ZERO,22.6,TARNISH)
	_arc(Vector2.ZERO,22,2.35,5.56,BRASS,1.55)
	_arc(Vector2.ZERO,21.8,3.42,4.7,PEARL,1.25)
	_disc(Vector2.ZERO,20.5,DEPTH)
	_arc(Vector2.ZERO,19.6,0,TAU,ENAMEL,1.65)
	_disc(Vector2.ZERO,17.7,INK)
	# A recessed fan remains after the real emblem has left the recess.
	if open<1.:
		for i in range(-3,4):
			var x := i*4.
			var y := sqrt(259.-x*x)
			_line([x,-y, x,y],BLUED,2.35)
			_line([x-.65,-y, x-.65,y*.5],ENAMEL,.88)
		for side: int in [-1,1]:
			var shift := 10.*open
			draw_set_transform(at+Vector2(shift*side,0),0,Vector2(side,1))
			_plate([2,-15, 10,-10, 16,0, 12,10, 4,15, 7,2],BLUED,INK,1.2)
			_wash([4,-13, 10,-9, 14,-1, 9,-5],GLAZE)
			_line([3,-13, 8,1, 5,14],COPPER,1.25)
	draw_set_transform(at)
	for side: int in [-1,1]:
		var entry := 0. if side>0 else PI
		_arc(Vector2.ZERO,21.6,entry-.64,entry+.64,INK,3.8)
		_arc(Vector2.ZERO,21.6,entry-.62,entry+.62,BRASS.lerp(PEARL,light),1.9)
		_rivet(side*23.3,0,2.35)
		_rivet(side*13.4,18.5,1.8)
	if open>.01:
		_halo(Vector2.ZERO,Vector2(44,46),Wave.SUN,.8*light)
		_arc(Vector2.ZERO,17.8,0,TAU,Color(PEARL,open),1.45)

func _crown(center: Vector2, energy: float) -> void:
	for i in 4:
		var angle := i*PI*.5+.65*study.clock
		_arc(center,21.,angle-.9,angle,Color(Wave.HOT,energy),1.4)
		var pos := center+Vector2.from_angle(angle)*21.
		_spark(pos,Vector2(2.5,4.6)*(.7+energy*.52),Wave.HOT)

# Nothing here changes the native award, icon, hands, clock, camera or caption.
# The hands can be up to one reach away from the socket at acceptance.
func _take(at: Vector2, pose: WorldAcquisitionPresentation, age: float, shine: float) -> void:
	var hand := pose.HANDS_HIGH if pose.progress>=.15 else pose.HANDS_LOW
	hand.x *= pose.direction
	var tip := pose.global_position+hand-Vector2(0,14.4*lerpf(.43,1.,smoothstep(.08,.22,pose.progress)))
	_halo(tip,Vector2(82,83),Wave.SUN,.52*shine)
	for side: int in [-1,1]:
		var turn := .6 if side>0 else PI+.6
		for j in 3:
			var u := clampf((age-j*.04)/.51,0.,1.)
			if u<=.025 or u>=.975: continue
			var offset := Vector2(45-9*j, -15+10*j)
			offset.x *= side
			var start := at+offset
			var middle := start+Vector2(side*15.,-24.)
			var path := PackedVector2Array()
			for k in 9:
				var t := lerpf(maxf(0.,u-.32),u,k/8.)
				path.append(start.bezier_interpolate(middle,tip+Vector2(14*side,-24),tip,t))
			var alpha := sin(PI*u)
			draw_polyline(path,Color(Wave.SUN,alpha),1.9,true)
			draw_set_transform(path[-1],0.,Vector2.ONE*alpha)
			_spark(Vector2.ZERO,Vector2(3,5),Wave.HOT)
			draw_set_transform(Vector2.ZERO)
		if shine>.03:
			var angle := turn+age*2.
			_arc(tip,19.+age*11.,angle,angle+1.68,Color(Wave.FOAM,.8*shine),1.6)

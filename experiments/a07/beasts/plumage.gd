extends Node2D
# Visible eye sockets in the two approved 142 sheets. Locate new joints on
# the actual displayed frame, including the intermediate locomotion cels.
# Ordered as 8 idle, 8 move, 4 anticipation, 4 attack, 4 recovery, 4 hurt.
const HARE := [
	59,36, 59,35, 59,34, 59,33, 59,32, 59,34, 59,36, 59,36,
	63,44, 63,38, 63,31, 63,28, 63,24, 62,34, 61,44, 62,44,
	58,34, 60,37, 61,42, 63,47, 65,36, 63,26, 64,33, 64,49,
	63,47, 60,42, 60,38, 59,35, 54,29, 47,19, 55,34, 59,35
]
const MOTH := [
	58,36, 58,36, 57,36, 58,37, 58,37, 59,37, 59,36, 59,36,
	57,36, 57,36, 57,36, 58,36, 58,36, 59,36, 59,35, 58,35,
	57,37, 57,38, 59,40, 57,43, 56,42, 58,45, 57,47, 57,47,
	58,41, 57,37, 58,36, 59,36, 55,27, 49,23, 58,34, 59,33
]
const INK := Color("#1b1c32")
const IVORY := Color("#fff0ba")
const BRASS := Color("#f5ad4d")
var refined := false
var eye: Vector2
var moth: bool
var time: float
var power: float
var flex: float
var spring: float
var wind: float
var drop := -1.
var hurt: float
var beat: float

func paint(body: PlainsRevisionVisual, t: float, sun: float) -> void:
	var skin := body.rig as PlainsActorSkin
	moth = skin.kind == &"diver"
	if not moth and skin.kind != &"hopper":
		hide()
		return
	var pose := body.pose
	var chosen := skin.frame_selection(pose)
	var motion: bool = chosen.clip in [&"idle",&"move"]
	var sheet := skin.motion_animation if motion else skin.animation
	var frame := sheet.frame_index(chosen.clip,chosen.progress)
	if not motion: frame += 8
	var anchors: Array = MOTH if moth else HARE
	eye = Vector2(anchors[frame*2],anchors[frame*2+1])-sheet.pivot+Vector2(.5,.5)
	var age := float(pose.state_time)
	var phase := clampf(age/maxf(float(pose.phase_duration),.001),0.,1.)
	var rise := smoothstep(0.,.91,phase)
	power = rise if pose.state == &"telegraph" else 0.
	flex = phase if pose.state == &"attack" else -1.
	# Short inertial flick, one softer rebound, then settle with the wind.
	spring = sin(age*32.)*exp(-age*7.) if pose.state == &"recovery" else 0.
	hurt = float(pose.hurt)
	time = t
	var gust := sin(t*3.55-body.actor.motor.position.x*.019)
	wind = (.04+.09*maxf(0.,gust))*body._face
	beat = sin(t*30.+.63*sin(t*5.))
	var flash := body.sample.flash_strength()
	self_modulate = Color(1.,.98,.94).lerp(Color(.7,.83,1.),1.-sun)
	self_modulate.a = 1.-flash
	queue_redraw()

# D1 uses new sockets and a staged fall. The parent draws a mirrored
# texture without mirroring children, so inherit its captured face here.
func fold(body: PlainsRevisionVisual, face: float) -> void:
	var remains := body.remains
	visible = not remains.restored and remains.frame_index == 4 and remains.age < .27
	if not visible: return
	moth = (body.rig as PlainsActorSkin).kind == &"diver"
	scale.x = face
	drop = smoothstep(.035,.27,remains.age)
	self_modulate = Color(.94,.91,.9).lerp(Color(.47,.56,.68),drop)
	self_modulate.a = (1.-drop)*(1.-body.sample.flash_strength())
	queue_redraw()

# Draw tapered brush planes in joint-local coordinates. The pale split at
# the tip and the dark underside are separate from the swept spine.
func _shape(color: Color, xy: Array) -> void:
	var points := PackedVector2Array()
	for i in range(0,xy.size(),2):
		points.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(points,color)

func _leaf(root: Vector2, angle: float, length: float, width: float, coral: bool) -> void:
	draw_set_transform(root,angle,Vector2(length/34.,width/10.))
	var shadow := Color("#6d283f") if coral else Color("#12364a")
	var base := Color("#c54b4c") if coral else Color("#24706f")
	var light := Color("#fc9670") if coral else Color("#77c5a2")
	_shape(INK,[2,1, -2,-4, -8,-6, -16,-6, -24,-4, -34,-6, -28,0, -21,3, -22,4, -13,5, -4,4])
	_shape(shadow,[0,1, -9,-4, -25,-2, -30,-4, -24,0, -17,2, -20,3, -12,4, -4,3])
	_shape(base,[-1,0, -6,-4, -16,-5, -23,-3, -31,-5, -24,-1, -13,0, -17,2, -9,2])
	_shape(light,[-3,-2, -9,-5, -16,-5, -24,-3, -31,-5, -26,-2, -17,-2, -11,-3])
	_shape(IVORY,[-5,-3, -9,-5, -15,-5, -19,-4, -12,-4])
	_shape(BRASS,[0,0, -9,-1, -24,-1, -10,0, -5,1])
	_shape(shadow,[-5,0, -8,0, -15,-3, -9,-1])
	_shape(light,[-6,1, -12,1, -14,2, -9,2])
	draw_circle(Vector2(-3,-1),1.7,INK)
	draw_circle(Vector2(-3.2,-1.4),1.,IVORY)

func _hare() -> void:
	if refined:
		# The native long ears carry the entire leap. A single short,
		# low vane slides over the green collar and leaves the hip exposed.
		var tuck := -.19+.12*power-.17*spring+wind*.32
		if flex >= 0.: tuck = -.08-.16*flex
		if hurt > 0.: tuck = -.34
		_leaf(eye+Vector2(-9,5),tuck,15.,5.8,false)
		return
	var ear := eye+Vector2(-10,-5)
	var tuft := .77-.41*power+wind+.035*sin(time*7.)+.44*spring
	var back := -.1+.39*power-.58*spring+.068*sin(time*8.2)
	if flex >= 0.:
		tuft = .22+.63*smoothstep(.42,1.,flex)+wind
		back = -.33+.86*flex
	if hurt > 0.:
		tuft = .18+sin(hurt*PI)*.28
		back = -.38
	# The scarlet upper ear tilts into the leap. Its green lower vane
	# catches up later and fans out again on landing.
	_leaf(ear+Vector2(-2,1),tuft*.6-.15,26.,8.,false)
	_leaf(ear,tuft,33.,9.,true)
	var shoulder := eye+Vector2(-11,5)
	if hurt > 0.: shoulder += Vector2(2,1)
	_leaf(shoulder,back-.24,23.,8.5,false)
	_leaf(shoulder,back,29.,9.,false)

func _moth() -> void:
	var hinge := eye+Vector2(-11,-1)
	var sweep := .54+.33*beat+.15*power+wind*.42
	var train := -.38+.15*sin(time*9.)+.22*power
	if flex >= 0.:
		# The exposed near wing sculls once then locks along the rush.
		sweep = .28+.52*(1.-smoothstep(0.,.24,flex))+.047*beat
		train = .12+.06*sin(time*17.)
		hinge.y -= 4.
	sweep += spring*.65
	train -= spring*.41
	if refined:
		# Keep the ivory outer primaries and split tail clear. The warm
		# near wing rides inside them and flicks shut during a dash.
		sweep = .47+.21*beat+.18*power+wind*.35+.3*spring if flex < 0. else sweep
		if hurt > 0.: sweep = .14-.18*sin(PI*hurt)
		draw_set_transform(hinge,sweep,Vector2(.79,.69))
	else:
		_leaf(hinge+Vector2(-4,3),train,37.,8.,false)
		draw_set_transform(hinge,sweep)
	_shape(INK,[1,1, -4,-5, -14,-10, -27,-11, -37,-9, -45,-10, -38,-5, -30,-1, -32,1, -22,5, -10,6])
	_shape(Color("#a04248"),[0,0, -13,-8, -37,-8, -29,-2, -19,-1, -29,0, -22,3, -12,5])
	_shape(Color("#ed7b59"),[-4,-3, -17,-9, -39,-9, -29,-3, -20,-2, -9,1])
	_shape(Color("#ffc984"),[-3,-2, -14,-9, -27,-10, -40,-9, -29,-5, -20,-5])
	_shape(IVORY,[-7,-5, -15,-9, -27,-10, -36,-9, -20,-8])
	_shape(Color("#8a374b"),[-5,-2, -15,-3, -34,-8, -24,-4, -18,-3])
	_shape(BRASS,[-11,1, -26,0, -22,2, -17,3])
	_shape(Color("#f5b064"),[-5,0, -16,-2, -25,-2, -12,0])
	_shape(INK,[-16,-5, -20,-8, -25,-7, -22,-5, -18,-4])
	_shape(IVORY,[-18,-5, -20,-7, -23,-7, -21,-5])
	if not refined: _leaf(hinge,sweep*.54-.09,21.,8.,false)

func _draw() -> void:
	if drop >= 0.:
		if moth:
			_leaf(Vector2(9,-18),.51-.68*drop,40.,11.,true)
			_leaf(Vector2(8,-16),-.1-.2*drop,30.,8.,false)
		else:
			_leaf(Vector2(9,-39),.61-.51*drop,33.,9.,true)
			_leaf(Vector2(6,-31),-.04-.31*drop,29.,9.,false)
		return
	if moth: _moth()
	else: _hare()
	draw_set_transform(eye,0.)
	if hurt > 0.: return
	# Enamel brow over the socket. No spill outside the face.
	_shape(INK,[-5,-4, -2,-3, 2,0, 1,2, -2,1, -3,-2])
	_shape(IVORY,[-6,-5, -3,-5, 1,-2, -2,-3])
	draw_circle(Vector2.ZERO,1.28,BRASS.lerp(Color("#ff6040"),power))
	draw_circle(Vector2(-.4,-.3),.63,IVORY)

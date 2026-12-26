extends Node2D
## A rose-wing grasshopper, in world units. Mirror the joints at the midline.
## Its forefeet and tarsus use ground coordinates even when the head bows.
const INK := Color("191631")
const VIOLET := Color("44223f")
const WINE := Color("8a2743")
const ROSE := Color("d74142")
const TANGERINE := Color("ff774e")
const APRICOT := Color("ffc47a")
const MILK := Color("fff2bf")
var hand := Transform2D.IDENTITY

func _joint(origin: Vector2, turn := 0., size := Vector2.ONE) -> void:
	draw_set_transform_matrix(hand * Transform2D(turn,size,0.,origin))

# All silhouettes are fixed local contours. Only the transforms and paint
# change. Share the packed paths across the entire nest.
static var contours := {}

func _plane(color: Color, xy: Array) -> void:
	if not contours.has(xy):
		var points := PackedVector2Array()
		for i in range(0,xy.size(),2):
			points.append(Vector2(xy[i],xy[i+1]))
		contours[xy] = points
	draw_colored_polygon(contours[xy],color)

func _leg(socket: Vector2, elbow: Vector2, foot: Vector2, near: bool) -> void:
	draw_polyline([socket,elbow,foot,foot+Vector2(3,.2)],INK,2.5,true)
	if near:
		draw_line(elbow,foot,Color("b25349"),.86,true)
		draw_circle(elbow,1.65,INK)
		draw_circle(elbow-Vector2(.4,.36),.85,APRICOT)

func _spring(hip: Vector2, knee: Vector2, toe: Vector2, glow: float) -> void:
	var bar := knee-toe
	_joint(toe,bar.angle()+PI*.5,Vector2(1,bar.length()/24.))
	_plane(INK,[-1,1, -2,-18, -4,-21, -2,-21, -2,-24, 2,-24, 1,-3, 3,1])
	_plane(Color("ad474b"),[-1,-22, 1,-22, .4,-3, -.3,-8])
	_plane(APRICOT,[-1,-22, -.2,-21, -.48,-9])
	_joint(toe)
	_plane(INK,[-3,1, -2,-1, 1,-2, 3.5,-.6, 4,1])
	bar = hip-knee
	_joint(knee,bar.angle(),Vector2(bar.length()/20.,1))
	_plane(INK,[-2,-3, 5,-4, 13,-5.2, 19,-3.4, 22,-.1, 20,3, 14,4, 6,2.6, 0,2])
	_plane(WINE,[-1,-2, 8,-3, 15,-4, 19,-2, 20,0, 18,2, 12,2.6, 4,1, 0,0])
	_plane(TANGERINE.lerp(APRICOT,glow),[0,-2, 12,-4, 17,-3, 19,-1, 10,0, 12,1, 5,0])
	_plane(MILK,[1,-2, 11,-4, 15,-3.6, 8,-2, 6,-2.2, 4,-1.2])
	_plane(VIOLET,[12,-3, 16,-2.5, 18,-1, 15,-1.6])
	draw_circle(Vector2.ZERO,2.85,INK)
	draw_circle(Vector2.ZERO,1.57,ROSE)
	draw_circle(Vector2(-.45,-.5),.88,MILK)

func _abdomen(hip: Vector2, tilt: float, open: bool) -> void:
	_joint(hip,tilt)
	_plane(INK,[-17,-3, -9,-8, 4,-9, 10,-6, 9,2, 5,6, -3,6, -12,2])
	_plane(WINE,[-14,-3, -6,-7, 6,-6, 7,1, 4,4, -3,4, -9,1])
	if not open: return
	# The soft pale underside is exposed for the entire vulnerable phase.
	_plane(APRICOT,[-13,-3, -8,-6, 3,-7, 8,-4, 7,1, 4,4.5, -2,4.5, -8,1.5])
	_plane(MILK,[-9,-3, -1,-6, 6,-4, 7,0, 4,3, -1,3, -7,1])
	_plane(Color.WHITE,[-6,-2, -1,-5, 5,-4, 6,-2, 3,0, -3,0])
	_plane(Color("dc7754"),[-8,-4, -5,-2, -3,3, -5,2])
	_plane(Color("e59d68"),[.5,4.5, 2,1, 2,4.5])

func _shell(hinge: Vector2, turn: float, glow: float, open: bool) -> void:
	if open:
		# A translucent pleat opens beneath the hard outer wing.
		_joint(hinge,turn*.51)
		_plane(Color("452341d6"),[-1,1, -8,5, -18,5, -17,3, -22,2, -17,-6, -8,-5])
		_plane(Color("ffae67"),[-1,0, -12,4, -16,4, -13,2, -20,1, -17,-4])
		_plane(MILK,[-4,0, -19,1, -17,-3, -11,-2])
	_joint(hinge,turn)
	_plane(INK,[2,2, -3,6, -10,9, -18,9, -22,7, -18,6, -23,4, -18,-1,
			-11,-5, -4,-6, 0,-4])
	_plane(WINE,[-1,2, -6,6, -13,7.5, -18,7, -13,5, -20,3, -13,-2, -5,-4])
	_plane(ROSE.lerp(TANGERINE,glow),[0,1, -6,4, -13,5, -20,3, -13,-2, -7,-4, -4,-4])
	_plane(TANGERINE.lerp(APRICOT,glow),[-1,0, -8,-.4, -11,1, -17,1, -11,-3, -5,-5])
	_plane(APRICOT,[-2,-3, -6,-5, -12,-3, -18,1, -11,-1, -8,-2.5])
	_plane(MILK,[-6,-4.7, -10,-3.7, -14,-1.6, -9,-3])
	_plane(WINE,[-5,1, -10,3, -18,3, -12,2])
	_plane(MILK,[-5,2, -9,5, -14,6, -10,4.2])

func _feelers(at: Vector2, flex: float, wind: float, aware: bool) -> void:
	_joint(at)
	for i in 2:
		var root := Vector2(1+3*i,-5)
		var tip := root+Vector2(1+8*i+wind+flex*3,-13+4*i+flex*6)
		var bend := root.lerp(tip,.59)+Vector2(-1.7,-2+flex)
		draw_polyline([root,bend,tip],INK,1.92,true)
		draw_circle(tip,1.92,INK,true,-1,true)
		draw_circle(tip-Vector2(.25*hand.x.x,.25),1.08,MILK if aware else TANGERINE,true,-1,true)

func _head(at: Vector2, tilt: float, aware: bool, glow: float, gaze: float) -> void:
	_joint(at,tilt)
	# Forehead, dark cheek, lower mandible. The forward eye stays uncovered
	# by both the wing and near thigh when the head drops.
	_plane(INK,[-9,0, -7,-7, -4,-10, 1,-10, 6,-7, 8,-2, 9,3, 6,3, 6,6,
			2,8, -5,7, -9,4])
	_plane(WINE,[-7,-2, -5,-6, 0,-8.5, 6,-4, 7,1.5, 4,2, 4,5, -1,6, -7,3])
	_plane(ROSE.lerp(APRICOT,glow),[-8,-2, -5,-7, 0,-8.5, 5,-6, 6,-2, 1,-3, -4,1, -7,4])
	_plane(TANGERINE.lerp(MILK,glow),[-8,0, -6,-6, -3,-8, 0,-8.6, 4,-6, 0,-6, -4,-4])
	_plane(MILK,[-6,-5, -4,-8, -.5,-8.6, -3,-7])
	_plane(APRICOT,[0,4, 5,2, 4,5, 1,6, -2,5])
	_plane(INK,[0,3, 5,2, 5,4, 3,3.5])
	var eye := Vector2(1,-1)
	draw_circle(eye,5.78,INK,true,-1,true)
	draw_circle(eye,4.28,MILK if aware else Color("f6b16b"),true,-1,true)
	var pupil := eye+Vector2(1.4,gaze)
	draw_circle(pupil,2.65 if aware else 2.24,INK,true,-1,true)
	draw_circle(pupil-Vector2(.86*hand.x.x,1.1),.94,Color.WHITE,true,-1,true)
	if not aware:
		_plane(VIOLET,[-4,-3, -2,-6, 3,-6, 5,-3, 0,-3])

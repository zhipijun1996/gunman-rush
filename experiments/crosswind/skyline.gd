extends Node2D
## P07 · A drying ground on the outskirts of town.

const Wind = preload("res://art2/wind.gd")
const MIDDLE := Vector2(1150,512.5)
const SAIL_SIZE := Vector2(420,312)
const CORNERS := [Vector2(100,60),Vector2(401,20),Vector2(337,292),Vector2(16,250)]
# Centre, scale, angle, depth, opacity. The drying poles lean away from the gate posts.
const SAILS := [
	[Vector2(429,229),.99,-.154,.23,.90],
	[Vector2(1218,219),.78,.12,.18,.68],
	[Vector2(2115,283),.87,-.146,.14,.89]
]
# Elevation is local to each bank. The nearer ridges move less with the camera.
const BANKS := [
	[0,Vector2(-330,280),Vector2(.19,.27)],
	[2,Vector2(-125,343),Vector2(.13,.18)],
	[3,Vector2(-555,422),Vector2(.07,.09)]
]

var room
var sky: Texture2D
var canvas: Texture2D
var grass: Array[Texture2D] = []
var drift := Vector2.ZERO
var view := Rect2()
var t := 0.

func _load_plate(file: String) -> Texture2D:
	var pixels := Image.load_from_file("res://"+file+".png")
	pixels.generate_mipmaps()
	return ImageTexture.create_from_image(pixels)

func setup(host) -> void:
	room = host
	z_index = -8
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sky = _load_plate("art15/v4/meadows")
	canvas = _load_plate("crosswind/skyline/canvas")
	for bank in BANKS:
		grass.append(_load_plate("art2/vista/bank%d" % bank[0]))
	advance(0.)

func advance(_delta: float) -> void:
	t = room.tick / 60.
	var center: Vector2 = room.camera.position
	drift = center - MIDDLE
	view = Rect2(Vector2.ZERO,2.*MIDDLE) if room.atlas else Rect2(center-Vector2(400,225),Vector2(800,450))
	queue_redraw()

func sun() -> Vector2:
	return Vector2(1654,188) + drift*Vector2(.37,.29)

func _wash(top: float, bottom: float, high: Color, low: Color) -> void:
	draw_polygon([Vector2(-8,top),Vector2(2308,top),Vector2(2308,bottom),Vector2(-8,bottom)],
			[high,high,low,low])

func _clouds() -> void:
	# Keep the disc circular. The elongated western clouds take up most of the sky.
	var source := [0,874,1254,1672]
	var span := [-1710,-254.6,254.6,742]
	var light := sun()
	for i in 3:
		draw_texture_rect_region(sky,Rect2(light+Vector2(span[i],-348.4),Vector2(span[i+1]-span[i],557.44)),
				Rect2(source[i],0,source[i+1]-source[i],416))
	var fog := Color("d2cab6")
	_wash(light.y+124,light.y+209,Color(fog,0),fog)
	draw_rect(Rect2(-8,light.y+209,2316,920),fog)
	draw_arc(light,74,0,TAU,96,Color("fff4bd58"),.9,true)

func _sail_pose(i: int) -> Transform2D:
	var s: Array = SAILS[i]
	return Transform2D(s[2],Vector2.ONE*s[1],0,s[0]+drift*Vector2(s[3],s[3]*.91))

func _billow(pose: Transform2D, local: Vector2) -> Vector2:
	var point := pose * (local - SAIL_SIZE*.5)
	# The upper ties are nearly taut. Gusts lift the looser foot and twist the cloth.
	var pressure := Wind.field(point.x,pose.origin.y,t) - .5
	return point+Vector2(-39.,-19.)*pressure*(.08+.92*local.y/SAIL_SIZE.y)*pose.get_scale().x

# Clockwise from top left. eddies.gd uses the same eyelets for the shadow.
func sail_projection() -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	for i in SAILS.size():
		var pose := _sail_pose(i)
		var outline := PackedVector2Array()
		for corner in CORNERS:
			outline.append(_billow(pose,corner))
		outlines.append(outline)
	return outlines

func _cord(a: Vector2, b: Vector2, sag: float, c: Color) -> void:
	var rope := PackedVector2Array()
	for n in 13:
		var u := n/12.
		rope.append(a.lerp(b,u)+Vector2.DOWN*sag*4.*u*(1.-u))
	draw_polyline(rope,c,1.25,true)

func _rack(pose: Transform2D, strength: float) -> void:
	for side in 2:
		var joint := pose * Vector2(221 if side else -223,-163 if side else -136)
		var foot := joint + Vector2(-32,519)
		var inner := Vector2.RIGHT if side==0 else Vector2.LEFT
		var stain := Color("75515a",.51*strength)
		var dim := Color("93686b",.032)
		draw_polygon([joint-inner*2,joint+inner*2,foot+inner*6,foot-inner*6],[stain,stain,dim,dim])
		draw_line(joint+Vector2.RIGHT*1.6,joint+Vector2(-17,314),Color("ffd799",.47*strength),1.4,true)
		for j in 2:
			var eyelet: Vector2 = CORNERS[side if j==0 else 3-side]
			var eye := _billow(pose,eyelet)
			var still := pose * (eyelet - SAIL_SIZE*.5)
			var anchor := joint.lerp(foot,.036 if not j else (still.y-joint.y+38.)/519.)
			_cord(eye,anchor,4. if not j else 7.,Color("795260",strength*(.74 if not j else .41)))
			for off in [-4,0,3]:
				var at: Vector2 = anchor+Vector2.UP*off
				draw_line(at-inner*4,at+inner*4,stain,2.4,true)
		_cord(joint+Vector2.DOWN*13,joint-184.*inner+Vector2.DOWN*264,10.,Color(stain,.20*strength))

func _sail(i: int) -> void:
	var pose := _sail_pose(i)
	if not view.grow(505.).has_point(pose.origin): return
	var opacity: float = SAILS[i][4]
	_rack(pose,opacity)
	var a: Vector2
	var b: Vector2
	var base: Color
	var toe: Color
	for n in 25:
		var u := n/24.
		var here := _billow(pose,Vector2(u*420,0))
		var foot := _billow(pose,Vector2(u*420,312))
		var gust := Wind.field(foot.x,foot.y,t)
		var light := Color(1,.99,.95,opacity)
		var shade := Color("bdafcd",opacity*.83).lerp(light,.31+.64*gust)
		if n:
			draw_polygon([a,here,foot,b],[base,light,shade,toe],
					[Vector2(u-1./24.,0),Vector2(u,0),Vector2(u,1),Vector2(u-1./24.,1)],canvas)
		a = here
		b = foot
		base = light
		toe = shade

func _bank(i: int) -> void:
	var top: Vector2 = BANKS[i][1] + drift*BANKS[i][2]
	if top.y > view.end.y + 24.: return
	var first := maxi(0,floori((view.position.x-top.x-24.)/24.))
	var last := mini(125,ceili((view.end.x-top.x+24.)/24.))
	var h := grass[i].get_height()
	var left: Vector2
	var shade: Color
	for n in range(first,last+1):
		var here := top+Vector2(24*n,0)
		var wind := Wind.field(here.x,here.y+164.,t)-.5
		var tip := here+Vector2(-23.,14.)*wind*(.78+i*.31)
		var lit := Color("c4d3f0").lerp(Color.WHITE,.57+.83*wind)
		if n>first:
			var u := n/125.
			draw_polygon([left,tip,here+Vector2(0,h),here+Vector2(-24,h)],
				[shade,lit,Color.WHITE,Color.WHITE],
				[Vector2(u-.008,0),Vector2(u,0),Vector2(u,1),Vector2(u-.008,1)],grass[i])
		left = tip
		shade = lit

func _draw() -> void:
	if not sky: return
	_clouds()
	_bank(0)
	_sail(1)
	_sail(0)
	_sail(2)
	var mist := Color("96c0c3")
	_wash(138,412,Color(mist,0.),Color(mist,.37))
	_wash(412,706,Color(mist,.37),Color(mist,.15))
	_bank(1)
	_bank(2)
	_wash(347,585,Color(mist,0),Color(mist,.21))
	_wash(585,921,Color(mist,.21),Color(mist,0))

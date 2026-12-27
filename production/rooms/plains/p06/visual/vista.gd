extends Node2D

const Breeze = preload("wind.gd")
const TOP = [640,815,965,1115,1330]
const PARALLAX = [Vector2(.196,.292), Vector2(.165,.232), Vector2(.136,.18), Vector2(.098,.126), Vector2(.061,.084)]
# x, standing height at the grass line, tower scale, opacity, bank, starting angle
const MILLS = [
	[460,768,.446,.86,0,.31], [2460,906,.489,.82,1,.43],
	[754,771,.22,.49,0,-.56], [2770,797,.188,.51,0,-.2],
	[1150,1200,.263,.57,2,.46], [1780,1289,.156,.46,3,.04],
	[809,1446,.131,.47,4,-.49],
]

const SKY := preload("res://rooms/plains/dawn/meadows.png")
const MILL := preload("res://rooms/plains/dawn/props/mill.png")
const BANKS := [
	preload("bank0.png"), preload("bank1.png"), preload("bank2.png"),
	preload("bank3.png"), preload("bank4.png")
]
var s: Dictionary
var _bank := preload("faces.gd").new()

static func _travel(state: Dictionary) -> Vector2:
	if state.atlas: return Vector2.ZERO
	return state.center - Vector2(1475,850)

static func sun(state: Dictionary) -> Vector2:
	if state.atlas: return Vector2(1685,486)
	return Vector2(1685,486) + (state.center - Vector2(1710,700)) * Vector2(.56,.38)

static func mill_pose(index: int, state: Dictionary) -> Transform2D:
	var m: Array = MILLS[index]
	var k: float = m[2]
	var anchor := Vector2(m[0],m[1]-668*k)
	anchor += _travel(state)*PARALLAX[m[4]]
	var t: float = state.time
	var angle: float = m[5]-t*(.15+.026/k)-.033*sin(1.13*t+m[0])
	return Transform2D(angle,Vector2.ONE*418*k,0,anchor)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func present(state: Dictionary) -> void:
	s = state
	queue_redraw()

func _draw() -> void:
	if s.is_empty(): return
	draw_set_transform(sun(s))
	# Only the first 416 pixels of the meadow plate are sky & distant range.
	var sx := [0,870,1260,1672]
	var dx := [-1715,-388,392,1300]
	for i in 3:
		draw_texture_rect_region(SKY,Rect2(dx[i],-520,dx[i+1]-dx[i],832),Rect2(sx[i],0,sx[i+1]-sx[i],416))
	draw_polygon([Vector2(-1715,266),Vector2(1300,266),Vector2(1300,312),Vector2(-1715,312)],
		[Color("ffcfb000"),Color("ffcfb000"),Color("ffcfb0"),Color("ffcfb0")])
	draw_rect(Rect2(-1715,312,3015,330),Color("ffcfb0"))
	draw_arc(Vector2.ZERO,109,0,TAU,96,Color("fff2ba52"),.8,true)
	draw_set_transform(Vector2.ZERO)
	for j in TOP.size():
		for i in MILLS.size():
			if MILLS[i][4] == j: _windmill(i)
		_grass(j)

func _windmill(i: int) -> void:
	var m: Array = MILLS[i]
	var pose := mill_pose(i,s)
	var k: float = m[2]
	if not s.view.grow(780*k).has_point(pose.origin): return
	var tint := Color(1,.99,.97,m[3])
	draw_set_transform(pose.origin,0,Vector2.ONE*k)
	draw_texture_rect_region(MILL,Rect2(-207,-250,352,750),Rect2(96,26,352,750),tint)
	# Bottom fades into rising ground fog, behind the flowering ridge.
	var uv := PackedVector2Array([Vector2(96,776),Vector2(448,776),Vector2(448,1006),Vector2(96,1006)])
	for j in 4: uv[j] /= MILL.get_size()
	var fog := Color(tint,.17)
	draw_polygon([Vector2(-207,500), Vector2(145,500), Vector2(145,730), Vector2(-207,730)],
			[tint,tint,fog,fog],uv,MILL)
	draw_set_transform(pose.origin,pose.get_rotation(),Vector2.ONE*pose.get_scale().x/482.)
	draw_texture_rect_region(MILL,Rect2(-488,-488,976,976),Rect2(504,10,976,976),tint)
	draw_set_transform(Vector2.ZERO)

func _grass(j: int) -> void:
	var base: Vector2 = _travel(s)*PARALLAX[j]+Vector2(-25,TOP[j])
	var h: int = BANKS[j].get_height()
	if not s.atlas and (base.y>s.view.end.y+13 or base.y+h<s.view.position.y-13): return
	var previous: Vector2
	var old_color: Color
	var start := 0 if s.atlas else maxi(0,floori((s.view.position.x-52.-base.x)/24.))
	var end := 125 if s.atlas else mini(125,ceili((s.view.end.x+52.-base.x)/24.))
	for n in range(start,end+1):
		var here := base+Vector2(n*24,0)
		var wind: float = Breeze.field(here.x,here.y+170,s.time)-.5
		var v := here+Vector2(-21,12)*wind*(.74+j*.25)
		var tint := Color.WHITE.lerp(Color("d5dcff"),.19-wind*.36)
		if n>start:
			var u := n/125.
			_bank.quad([previous,v,here+Vector2(0,h),here+Vector2(-24,h)],
				[old_color,tint,Color.WHITE,Color.WHITE])
			_bank.uv.append_array([Vector2(u-.008,0),Vector2(u,0),Vector2(u,1),Vector2(u-.008,1)])
		previous = v
		old_color = tint
	_bank.submit(self,BANKS[j].get_rid())

extends "res://rooms/plains/p06/visual/paint.gd"
## A roof open to the air. The bronze knees are bolted to the underside
## of each plank, sunk well behind the plane the player passes through.
const Weather = preload("weather.gd")
const BLUE := Color("2a4a60")
const INK := Color("252e4a")
const AIR := Color("759796")
const STRAW := Color("ffd994")
var air: Weather
var shadow: Texture2D

func _draw() -> void:
	rng.seed = 22897
	for shelf in air.platforms:
		_tie(shelf)
		_cast(shelf)
	for i in 2:
		var side := 1 if i==0 else -1
		var point := air.jambs[i].position if side<0 else air.jambs[i].position+Vector2(air.jambs[i].size.x,0)
		draw_set_transform(point,0,Vector2(side,1))
		_stile(air.jambs[i].size.y)
	reset()

func _cast(shelf: Rect2) -> void:
	var a := shelf.position-Vector2(5,-6)
	var b := a+Vector2(shelf.size.x+10,0)
	var d := Vector2(clampf((shelf.get_center().x-Weather.SUN.x)*.0018,-.76,.54),1.)*146.
	draw_polygon([a,b,b+d,a+d],[Color("161c4351")],
		[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],shadow)
	var span := Vector2(shelf.size.x*.73,14.)
	draw_texture_rect(halo,Rect2((a+b)*.5+Vector2(0,10)-span,span*2),false,Color("1c193c86"))

func _tie(shelf: Rect2) -> void:
	var center := shelf.get_center()
	var width := shelf.size.x*.5
	for s in [-1.,1.]:
		var a := center+Vector2(s*(width-9),4)
		var b := center+Vector2(s*(width*.46),47)
		var ankle := center+Vector2(s*(width*.46),142)
		var low := center+Vector2(s*(width*.46),13)
		var end := center+Vector2(-s*(width*.46),105)
		l(a,ankle,Color(INK,.31),1.3)
		l(a+Vector2(2,0),ankle+Vector2(2,0),Color(STRAW,.6),.85)
		l(low,end,Color(INK,.53),3.6)
		l(low+Vector2(1,0),end+Vector2(1,0),Color(AIR,.51),1.35)
		for pair: Array in [[a,b],[low,ankle]]:
			var delta: Vector2 = pair[1]-pair[0]
			var n := delta.normalized().orthogonal()*signf(delta.y)
			l(pair[0],pair[1],Color(INK,.78),7.8)
			l(pair[0],pair[1],BLUE,5.1)
			l(pair[0]+n,pair[1]+n,AIR,2.3)
			beam(pair[0]+n*2,pair[1]+n*2,1.5,STRAW)
		dot(b,6.,INK)
		dot(b,4.,AIR)
		dot(b,2.7,BLUE)
		dot(b-Vector2(.5,.6),1.4,STRAW)
		var hinge := center+Vector2(s*(width*.46),26)
		l(hinge-Vector2(5,1),hinge+Vector2(5,-1),INK,7)
		l(hinge-Vector2(5,2),hinge+Vector2(5,-2),Color("bf8960"),2.1)
		beam(hinge-Vector2(4,2),hinge+Vector2(5,-3),1.2,STRAW)

func _stile(h: float) -> void:
	# Narrow jambs at the true shutter faces. The stay above each cast
	# bronze eye falls away to the back of the mill.
	var head := Vector2(3,6)
	for j in 2:
		var end := Vector2(88+j*43,h+9)
		l(head,end,Color("21244191"),1.5)
		l(head+Vector2(2,0),end+Vector2(2,0),Color("f9c987bb"),.82)
	var foot := Vector2(6,h+8)
	l(head,foot,INK,13.)
	l(head,foot,BLUE,8.)
	l(head+Vector2(4,0),foot+Vector2(4,0),Color("c68557"),2.)
	for k in [31.,h-24]:
		p([Vector2(-12,k-16),Vector2(12,k-9),Vector2(14,k+7),Vector2(-12,k+14)],INK)
		l(Vector2(-2,k-10),Vector2(11,k-7),STRAW,1.75)
		dot(Vector2(6,k),4.1,BLUE)
		dot(Vector2(6,k),2.25,Color("d98955"))
		dot(Vector2(7,k-1),1.21,STRAW)
	for i in 2:
		var toe := Vector2(1,-6)
		var tip := Vector2(6+8*i,-52+18*i)
		var mid := toe.lerp(tip,.54)-Vector2(1,0)
		p([toe-Vector2(5,0),tip,mid+Vector2(5,0),toe+Vector2(5,0)],INK)
		p([toe,tip,mid+Vector2(3,0)],Color("a55e51"))
		beam(tip,mid+Vector2(1,2),1.2,STRAW)
	var at := Vector2(4,0)
	dot(at,14.3,DEEP)
	dot(at,12.3,Color("a45545"))
	ring(at,11.,Color("ffbd74"),1.6)
	ring(at,9.,Color("552944"),2.)
	dot(at,7.,DEEP)
	for index in 6:
		var q := at+Vector2.from_angle(index*TAU/6)*10.1
		dot(q,1.6,INK)
		dot(q,1.,STRAW)

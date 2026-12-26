extends "res://rooms/plains/p06/visual/paint.gd"
## Contact is measured on the same five planes as the visitor. Keep a
## short, soft shadow on the soles, even at the open ends of each deck.
const Weather = preload("weather.gd")
var air: Weather

func _draw() -> void:
	var feet := air.hero+Vector2(0,18)
	for i in air.platforms.size():
		var shelf := air.platforms[i]
		var u := .46+.36*cos(air.gust_clock*1.41+i*17)
		var center := shelf.position+Vector2(shelf.size.x*u,1)
		var gust := air.sample(center)
		_wash(center,Vector2(49,16),Color(Color("ff9555"),.32*gust))
		_wash(center,Vector2(31,3),Color(Color("fff6ab"),.76*gust))
		if air.grounded: _contact(shelf,feet)
	if air.grounded:
		if air.sealed:
			_contact(Rect2(air.ground[0].position,Vector2(air.ground[1].end.x-air.ground[0].position.x,40)),feet)
		else:
			for slab in air.ground: _contact(slab,feet)

func _contact(slab: Rect2,feet: Vector2) -> void:
	if absf(slab.position.y-feet.y)>2.: return
	if feet.x<slab.position.x-13. or feet.x>slab.end.x+13.: return
	var dx := clampf(feet.x-1.,slab.position.x+1.,slab.end.x-1.)
	var q := Vector2(dx,slab.position.y)
	_wash(q,Vector2(21.,3.58),Color("27223ad9"))
	_wash(q+Vector2(1,.32),Vector2(12.,1.86),Color("19172bea"))

func _wash(at: Vector2,radius: Vector2,tint: Color) -> void:
	draw_texture_rect(halo,Rect2(at-radius,2.*radius),false,tint)

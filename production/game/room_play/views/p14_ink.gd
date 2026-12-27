extends Node2D
## Flat colour studies in room units. No collisions or input.
const INK := Color("193344")
const IRON := Color("355567")
const BRASS := Color("c57b49")
const HONEY := Color("ffdb7a")
const MILK := Color("fff8ce")
const HUB := Vector2(1190,415)
const MILL := Vector2(347,430)

func patch(xy: Array, color: Color) -> void:
	var corners := PackedVector2Array()
	for i in range(0,xy.size(),2):
		corners.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(corners,color)

func wash(area: Rect2, top: Color, bottom: Color) -> void:
	var a := area.position
	var b := area.end
	draw_polygon([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)],[top,top,bottom,bottom])

func bolt(at: Vector2, size: float, body: Color, cap: Color) -> void:
	draw_circle(at,size,body,true,-1,true)
	draw_circle(at,size*.55,cap,true,-1,true)

extends Node2D
## Shared silhouettes for the outdoor colour study. All units are world pixels.
const INK := Color("243448")
const DARK := Color("392f41")
const SEA := Color("34796e")
const MINT := Color("91e1ad")
const BLUE := Color("395669")
const BEAM := Color("76443c")
const OAK := Color("b66a42")
const HONEY := Color("ffc568")
const CREAM := Color("fff3c8")
const RED := Color("d64a40")
const WINE := Color("8a3741")
var session: OrdinaryRoomSession

func box(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func wash(x: float,y: float,w: float,h: float,top: Color,bottom: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)]),
		PackedColorArray([top,top,bottom,bottom]))

func cut(points: Array,c: Color) -> void:
	var outline := PackedVector2Array()
	for i in range(0,points.size(),2):
		outline.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(outline,c)

func rod(x: float,y: float,u: float,v: float,w: float,c: Color) -> void:
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func disc(x: float,y: float,r: float,c: Color) -> void:
	draw_circle(Vector2(x,y),r,c,true,-1,true)

func oval(x: float,y: float,w: float,h: float,c: Color) -> void:
	var p := PackedVector2Array()
	for i in 24: p.append(Vector2(x,y)+Vector2(w,h)*Vector2.from_angle(i*TAU/24))
	draw_colored_polygon(p,c)

func glow(x: float,y: float,r: float,c: Color) -> void:
	for i in range(1,11): disc(x,y,r*i*.1,Color(c,c.a*.1))

func chime(x: float,y: float,r: float) -> void:
	disc(x,y+r*.85,r*.29,DARK)
	disc(x,y+r*.85,r*.2,HONEY)
	disc(x,y-r*.56,r*.25,BEAM)
	disc(x,y,r*.71,BEAM)
	cut([x-r,y+r*.81,x-r*.6,y-r*.25,x+r*.6,y-r*.25,x+r,y+r*.81],BEAM)
	disc(x,y,r*.56,HONEY)
	cut([x-r*.8,y+r*.62,x-r*.49,y-r*.15,x+r*.49,y-r*.15,x+r*.8,y+r*.62],HONEY)
	rod(x-r*.22,y-r*.4,x-r*.44,y+r*.33,r*.22,CREAM)
	rod(x-r*.85,y+r*.63,x+r*.85,y+r*.63,r*.17,CREAM)

func wheel(x: float,y: float,r: float,phase := 0.0) -> void:
	var p := Vector2(x,y)
	draw_arc(p,r,0,TAU,40,INK,r*.31,true)
	draw_arc(p,r,0,TAU,40,OAK,r*.16,true)
	draw_arc(p,r*1.1,PI,1.8*PI,24,HONEY,2,true)
	for i in 4:
		var d := Vector2.from_angle(i*PI/4+phase)*r*.91
		draw_line(p-d,p+d,BEAM,r*.17,true)
		draw_line(p-d,p+d,HONEY,1,true)
	disc(x,y,r*.32,INK)
	disc(x,y,r*.19,HONEY)

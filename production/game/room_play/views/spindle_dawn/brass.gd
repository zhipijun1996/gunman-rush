extends "res://rooms/plains/p06/visual/paint.gd"
## Shared materials of the mill, from painted wood to the polished axle faces.
const Sound = preload("../p09_sound.gd")
const Feed = preload("../../stage/p09.gd").Feed
const HINGE := Vector2(0,17)
const INK := "14172e"
const STEEL := "233f54"
const JADE := "38616c"
const PATINA := "62918a"
const BRONZE := "844440"
const COPPER := "bf6a46"
const BRASS := "ed9f56"
const SUN := "ffe7aa"
const MILK := "fff4cb"

func shape(points: Array, tint) -> void:
	var path := PackedVector2Array()
	for i in range(0,points.size(),2):
		path.append(Vector2(points[i],points[i+1]))
	p(path,tint)

func wash(x: float, y: float, w: float, h: float, top, bottom, across := false) -> void:
	var a: Color = co(top)
	var b: Color = co(bottom)
	draw_polygon([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],
		[a,b,b,a] if across else [a,a,b,b])

func arc(a: Vector2,radius: float,start: float,end: float,tint,width: float) -> void:
	draw_arc(a,radius,start,end,maxi(7,ceili((end-start)*radius/5.0)),co(tint),width,true)

func pin(at: Vector2, size: float) -> void:
	dot(at,size,INK)
	dot(at,size*.73,COPPER)
	dot(at-Vector2(.09,.17)*size,size*.51,BRASS)
	dot(at-Vector2(.14,.23)*size,size*.32,MILK)

func metal(a: Vector2,b: Vector2,width: float) -> void:
	var n := (b-a).normalized().orthogonal()
	if n.y>0: n = -n
	l(a,b,INK,width)
	l(a,b,JADE,width*.66)
	l(a+n*width*.21,b+n*width*.21,BRASS,width*.18)

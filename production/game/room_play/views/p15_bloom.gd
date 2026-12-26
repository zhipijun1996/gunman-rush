extends "p14_ink.gd"
## Soft cave flora. Only the separately outlined room polygons support actors.
const SHALE := Color("172636")
const MINT := Color("99edda")
const VIOLET := Color("c9b7fa")

func halo(p: Vector2, rx: float, ry: float, tint: Color) -> void:
	draw_set_transform(p,0,Vector2(1,ry/rx))
	for i in range(16,0,-1):
		draw_circle(Vector2.ZERO,rx*i/16.0,Color(tint,tint.a*.077))
	draw_set_transform(Vector2.ZERO)

func vein(a: Vector2, p: Vector2, q: Vector2, b: Vector2, width: float, color: Color, end := 0.05) -> void:
	var last := a
	for i in range(1,19):
		var t := i/18.0
		var next := a.bezier_interpolate(p,q,b,t)
		var w := width*lerpf(1,end,t*t)
		draw_line(last,next,color,w,true)
		draw_circle(last,w*.5,color)
		last = next

func bud(foot: Vector2, cap: Vector2, r: float, shade: Color, light: Color) -> void:
	# Offset cap and stalk to keep distant silhouettes organic and soft.
	var stem := foot-cap
	var bend := 1 if stem.x>0 else -1
	var a := foot-Vector2(bend*r*.56,stem.y*.27)
	var b := cap+Vector2(-bend*r*.29,stem.y*.45)
	vein(foot,a,b,cap,r*.57,shade,.16)
	vein(foot+Vector2(r*.12,0),a,b,cap,r*.13,shade.lerp(light,.33),.3)
	draw_set_transform(cap,bend*.10,Vector2.ONE*r)
	var canopy := PackedVector2Array()
	for j in 25:
		var t := j/24.0
		canopy.append(Vector2(-1,0).bezier_interpolate(Vector2(-.4,-.68),Vector2(.32,-.81),Vector2(1,0),t))
	for j in range(1,24):
		var t := j/24.0
		canopy.append(Vector2(1,0).bezier_interpolate(Vector2(.43,.24),Vector2(-.29,.27),Vector2(-1,0),t))
	draw_colored_polygon(canopy,shade)
	var gills := PackedVector2Array([Vector2(-.93,0)])
	for j in range(1,13):
		var f := j/12.0
		gills.append(Vector2(-.93+1.86*f,-.085*sin(f*PI)))
	for j in range(1,12):
		var f := j/12.0
		gills.append(Vector2(.93-1.86*f,.14*sin(f*PI)))
	draw_colored_polygon(gills,light)
	draw_set_transform(Vector2.ZERO)

func lamellae(center: Vector2, radius: float, height: float, count: int, brightness: float) -> void:
	# The fan folds into the stem. The lower rim is deliberately curved.
	var throat := center+Vector2(.07*radius,height*.92)
	var fan := PackedVector2Array([throat])
	for i in count+1:
		var f := i/float(count)
		fan.append(center+Vector2((2*f-1)*radius,-.36*height*sin(f*PI)))
	draw_colored_polygon(fan,Color("427785"))
	for i in count:
		var u := i/float(count)
		var v := (i+.64+.12*cos(i*2.64))/count
		var tip := center+Vector2((2*v-1)*radius,-.36*height*sin(v*PI))
		var shine := .65+.28*sin(u*PI)+.07*cos(i*3.24)
		var tint := Color("70bcb8").lerp(Color("baffda"),shine*brightness)
		var foot := throat+Vector2((2*u-1)*radius*.12,-height*.08)
		draw_colored_polygon([fan[i+1],tip,foot],tint)
		draw_line(foot.lerp(fan[i+1],.37),fan[i+1],Color(tint.lightened(.25),.65),1,true)
	var ridge := fan.slice(1)
	draw_polyline(ridge,Color("a0f3df"),2,true)

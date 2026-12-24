extends "../people.gd"
## Foot and hand anchors are in the player's world units. Change the drawing
## transform at the neck, never the floor. Local +X points towards the work.
const PEN := Color("221c31")
const DUSK := Color("33263e")
const WOOD := Color("78404a")
const COPPER := Color("c06c43")
const BRASS := Color("efaa50")
const GILT := Color("ffda7b")
const LIGHT := Color("fff2c6")
const LINEN := Color("fbe6bc")
const CELADON := Color("83c0aa")
const SCARLET := Color("cf4145")
const ROSE := Color("f87654")
const MERLOT := Color("722844")
const LAGOON := Color("21726f")
const INDIGO := Color("385675")
const MULBERRY := Color("794662")
const CREAM := Color("ffdfa7")
const RUST := Color("a65338")

func vertices(coords: Array) -> PackedVector2Array:
	var v := PackedVector2Array()
	for n in range(0, coords.size(), 2):
		v.append(Vector2(coords[n], coords[n + 1]))
	return v

func fill(coords: Array, base: Color, edge := 0.0, light := Color.TRANSPARENT) -> void:
	var p := vertices(coords)
	if light.a == 0.0:
		draw_colored_polygon(p, base)
	else:
		var tones := PackedColorArray()
		var lo := INF
		var hi := -INF
		for v in p:
			lo = minf(lo, v.y)
			hi = maxf(hi, v.y)
		for v in p:
			tones.append(base.lerp(light, inverse_lerp(hi, lo, v.y)))
		draw_polygon(p, tones)
	if edge > 0.0:
		p.append(p[0])
		draw_polyline(p, PEN, edge, true)

func line(coords: Array, w: float, c: Color, edge := 0.0) -> void:
	var p := vertices(coords)
	if edge > 0.0:
		draw_polyline(p, PEN, w + 2 * edge, true)
	draw_polyline(p, c, w, true)

func dot(x: float, y: float, r: float, c: Color, edge := 0.0) -> void:
	if edge > 0.0:
		draw_circle(Vector2(x, y), r + edge, PEN, true, -1, true)
	draw_circle(Vector2(x, y), r, c, true, -1, true)

func oval(x: float, y: float, rx: float, ry: float, c: Color) -> void:
	var p := PackedVector2Array()
	for i in 16:
		p.append(Vector2(x,y) + Vector2.from_angle(TAU * i / 16) * Vector2(rx,ry))
	draw_colored_polygon(p,c)

func stud(x: float, y: float, r := 2.0) -> void:
	dot(x,y,r,COPPER,.9)
	dot(x+.2,y-.4,r*.77,GILT)
	dot(x+.5,y-.8,r*.36,LIGHT)

func chime(at: Vector2, size: float, tilt: float) -> void:
	place(at.x,at.y,1,size,tilt)
	draw_arc(Vector2(0,-6),2.5,PI,TAU,8,PEN,3,true)
	draw_arc(Vector2(0,-6),2.5,PI,TAU,8,BRASS,1.2,true)
	stud(sin(tilt)*4,5.9,2.3)
	fill([-8,4,-5,0,-4,-4,-1,-6,2,-6,5,-4,6,0,8,4,5,5,-5,5],WOOD,2,BRASS)
	fill([-3,1,-2,-3,1,-5,3,-4,4,0,6,2],BRASS,0,LIGHT)
	line([-7,3,0,3.5,7,3],1.7,GILT)
	line([-3,3,1,3.4],1,LIGHT)
	oval(0,4.7,5,.85,DUSK)

func loaf(at: Vector2, size := 1.0, tilt := 0.0) -> void:
	if size < .04: return
	place(at.x,at.y,1,size,tilt)
	fill([-13,0,-11,-4,-7,-6,-1,-7,6,-7,11,-4,13,0,12,3,9,5,-8,5,-12,3],RUST,2.2,BRASS)
	fill([-11,0,-9,-4,-4,-6,4,-6,9,-4,11,-1,11,1,6,2,-7,2],Color("e58635"),0,GILT)
	line([-9,3,-2,3.5,6,3],.9,Color("ffcb64"))
	for i in [-7,-1,5]:
		var y := -5.4 if i != -1 else -6.2
		fill([i-2,y+.9,i-.2,y,i+3,0,i,0],RUST)
		fill([i-1.8,y+.6,i+1,y,i+3,0,i+1,-.4],GILT,0,LIGHT)
	dot(9,-1,.8,LIGHT)
	dot(-8,.4,.65,LIGHT)

func steam(at: Vector2, t: float) -> void:
	for i in 3:
		var u := fposmod(t * .79 + i * .33, 1)
		var root := at + Vector2(i * 7 - 6 - 5 * u, -8 - 13 * u)
		var curl := Vector2(2.4 * sin(t * 4 + i),-4)
		stroke([root,root+curl,root+Vector2(-1,-8)],1.5,Color(LIGHT,.63*sin(PI*u)))

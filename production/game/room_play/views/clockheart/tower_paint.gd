extends Node2D
## Shared pigments for the fixed architecture. The mottling follows each sheet
## of metal and stays in world space when the follow camera pulls out.
const INK := Color("14192d")
const NIGHT := Color("101427")
const INDIGO := Color("203952")
const TEAL := Color("356472")
const COPPER := Color("995443")
const BRASS := Color("e6a457")
const GLINT := Color("ffe4a2")
const SUN := Color("fff4c6")
const OXIDE := Color("583641")
static var tooth: Texture2D
var halo: Texture2D
var veil: Texture2D
var rng := RandomNumberGenerator.new()
var rects: Array[Rect2]
var dial: Vector2
var lamp: Vector2

func prepare(data: Dictionary, light: Texture2D, shadow: Texture2D) -> void:
	halo = light
	veil = shadow
	for r in data.solids: rects.append(FixedWorldProvider.rect(r))
	dial = FixedWorldProvider.rect(data.ledges[0]).get_center()-Vector2(0,23)
	lamp = FixedWorldProvider.point(data.entrance.right)-Vector2(0,159)
	texture_repeat = TEXTURE_REPEAT_ENABLED
	if tooth: return
	var noise := FastNoiseLite.new()
	noise.seed = 371
	noise.frequency = 0.31
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.76
	var grain := noise.get_seamless_image(192,192)
	grain.convert(Image.FORMAT_L8)
	var values := grain.get_data()
	for i in values.size(): values[i] = clampi(194 + (values[i] >> 2), 191, 255)
	grain.set_data(192,192,false,Image.FORMAT_L8,values)
	grain.generate_mipmaps()
	tooth = ImageTexture.create_from_image(grain)

func tint(points: PackedVector2Array, colors: PackedColorArray) -> void:
	var uv := Transform2D(0,Vector2(0.004,0.005),0,Vector2.ZERO) * points
	draw_polygon(points,colors,uv,tooth)

func plate(x: float, y: float, w: float, h: float, a: Color, b: Color, across := false) -> void:
	var p := PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	tint(p,PackedColorArray([a,b,b,a] if across else [a,a,b,b]))

func box(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func face(points: PackedVector2Array, c: Color) -> void:
	draw_colored_polygon(points,c)

func chip(x: float, y: float, w: float, h: float, c: Color) -> void:
	face([Vector2(x-w,y),Vector2(x,y-h),Vector2(x+w,y),Vector2(x,y+h)],c)

func stroke(a: Vector2, b: Vector2, col: Color, width := 1.0) -> void:
	draw_line(a,b,col,width,true)

func wash(p: Vector2,w: float,h: float,c: Color,shade := false) -> void:
	draw_texture_rect(veil if shade else halo,Rect2(p-Vector2(w,h),Vector2(2*w,2*h)),false,c)

func arc(p: Vector2,r: float,col: Color,w: float,start := 0.0,end := TAU) -> void:
	draw_arc(p,r,start,end,maxi(16,ceili((end-start)*sqrt(r)*2)),col,w,true)

func roundel(p: Vector2,r: float,a: Color,b: Color) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var count := maxi(12,ceili(10.0*sqrt(r)))
	for i in count:
		var u := Vector2.from_angle(TAU*i/count)
		points.append(p+u*r)
		colors.append(a.lerp(b,0.5+u.dot(Vector2(0.31,0.39))))
	tint(points,colors)

func stud(p: Vector2,r := 4.0) -> void:
	draw_circle(p+Vector2(1,1),r+1.5,NIGHT,true,-1,true)
	draw_circle(p,r,COPPER,true,-1,true)
	draw_circle(p-Vector2.ONE*r*.22,r*.75,BRASS)
	draw_circle(p-Vector2.ONE*r*.35,r*.34,GLINT)

func flecks(rect: Rect2, n: int, slope: Vector2) -> void:
	for i in n:
		var p := rect.position+rect.size*Vector2(rng.randf(),rng.randf())
		var d := slope*rng.randf_range(.08,1)
		face([p,p+d,p+Vector2(0,rng.randf_range(.8,3.7))],Color("ffe1a526") if rng.randf()<.5 else Color("2d18322c"))


extends "paint.gd"
## Warm shafts in front of the tree and fine windblown petals. No light is
## attached to an unlock, a service state or an idle control.
var age := 0.0
static var tooth: Texture2D

func _ready() -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED
	if not tooth:
		rng.seed = 8336
		var paper := Image.create(128,128,false,Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var ink := Color("f9ce91") if chance(.46) else Color("352a4c")
				paper.set_pixel(x,y,Color(ink,random(0,.061)))
		tooth = ImageTexture.create_from_image(paper)

func _process(delta: float) -> void:
	age += delta
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	var rect := get_canvas_transform().affine_inverse()*get_viewport_rect()
	if rect.position.y < 870:
		_sunbeams()
	draw_texture_rect(tooth, Rect2(-32,-30,2914,1812),true)
	_petals(rect.grow(21))

func _sunbeams() -> void:
	for ray in [[1239,189,367,844,126],[1141,304,317,860,45],[1177,198,678,803,99],
			[1225,201,1158,824,157],[1054,326,638,862,33],[2179,408,1759,830,168]]:
		var wind := 11*sin(age*.87+ray[0])
		var top := Vector2(ray[0],ray[1])
		var base := Vector2(ray[2]+wind,ray[3])
		var span: float = ray[4]
		var start := Color("ffefab0c")
		var end := Color("ffed9f00")
		for j in 4:
			var a := top+Vector2(span*.382*j,0)
			var b := base+Vector2(span*.822*j,0)
			var x := Vector2(span*.3,0)
			draw_polygon([a,a+x,b+x*2,b],[start,start,end,end])
	glow(Vector2(771,618),260,"ffd489",.16)
	glow(Vector2(875,385),183,"ffe190",.21)
	glow(Vector2(523,734),144,"fff8d1",.18)
	glow(Vector2(1012,21),164,"fff4c3",.26)
	for p in [Vector2(426,669), Vector2(1346,661), Vector2(2395,635), Vector2(1815,747)]:
		glow(p,141,"ffd071",.154)

func _petals(rect: Rect2) -> void:
	for i in 292:
		var x := fposmod(i*157.19-age*(42+i%39), 2950.)-50
		var y := fposmod(i*197.52+age*(12+i%10),860.)+sin(age*1.21+x*.017+i)*24
		var here := Vector2(x,y)
		if not rect.has_point(here) or y>=850: continue
		var f := minf(1.,(850.-y)/73.)*(.71+.29*cos(age*2.+i))
		var d := Vector2(1, .42*sin(age*2+x*.016))
		if i%5 == 2 and y<761:
			var shape := Vector2.from_angle(sin(i+age*1.75)*.73)
			slash(here-shape*3, here+shape*4, 1.1+.92*sin(age*3+i), fade("fd7b64",f),1.3)
			slash(here-shape*3, here+shape*3, .72, fade("fff0a4",f))
		else:
			l(here-d*1.2,here+d*(1.2+i%5),fade("fff6bb",f*.84),.75+i%2*.33)
			if i%7 == 3:
				glow(here,7,"ffe59e",f*.48)
				dot(here,1.1,fade("fffcd3",f))
	for i in 106:
		var at := Vector2(290+fposmod(i*149.71-age*6,1650.),895+fposmod(i*177.19-age*6.17,239))
		if not rect.has_point(at) or (at.x<901 and at.y>1033): continue
		var a := .65*maxf(0,sin(age*1.9+i))
		dot(at,1.06,fade("ffd091",a))
		glow(at,6,"ffac4e",a*.38)

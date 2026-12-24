extends "paint.gd"
## The existing timber elevations stay aligned to the campaign interiors.
## Morning light crosses the stained glass, hearth and curtain openings.
var shop := false
var age := 0.0

func _process(delta: float) -> void:
	age += delta
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	wash(-40,-20,920,432,"292b5370","71415513")
	wash(-40,385,920,136,"1e1d410a","111633ef")
	var pulse := sin(age*4.18)*.038+sin(age*9.8)*.012
	if shop:
		_shaft(Vector2(376,173),Vector2(507,383),49,148,"ffba74")
		_shaft(Vector2(647,302),Vector2(555,382),31,63,"ffda8d")
		glow(Vector2(375,181),114,"ffad5c",.56)
		glow(Vector2(522,347),164,"ffac62",.3)
		glow(Vector2(647,302),64,"ffc77f",.49)
		for x in [122,324,427,727]:
			_candle(Vector2(x, 164 if x==122 else (189 if x<700 else 309)),pulse)
		for x in [70,368,612]: _candle(Vector2(x,310),pulse)
		for x in [237,566,683]:
			glow(Vector2(x,182),63,"ffbf71",.19)
		_candle(Vector2(437,349),pulse)
	else:
		_shaft(Vector2(82,155),Vector2(382,381),43,203,"b8deff")
		_shaft(Vector2(474,306),Vector2(394,381),61,112,"ffd37d")
		glow(Vector2(87,163),126,"82b1ff",.33)
		glow(Vector2(477,314),153,"ffc881",.31)
		glow(Vector2(614,361),125,"ff9747",.36+pulse)
		glow(Vector2(619,365),34,"ff9435",.64+pulse*2)
		glow(Vector2(466,154),116,"ffb359",.27+pulse)
		for x in [411,430,456,477,493]: _candle(Vector2(x,150+sin(x)*4),pulse)
		for x in [197,714]: _candle(Vector2(x,313),pulse)
	# Leave the doorway and live rest prompt legible over the background.
	glow(Vector2(133,366),74,"ffe8a7",.29)
	slash(Vector2(47,384),Vector2(237,384),1.5,"fff2b7")
	oval(Vector2(128,384),24,2,"ffed9ecc")
	for i in 64:
		var x := 42+fposmod(i*257.87+age*3.3,747.)+sin(i+age)*8
		var y := 147+fposmod(i*161.25-age*7,233.)
		var opacity := maxf(0.,sin(age*.84+3*i))*.63
		dot(Vector2(x,y),.85,fade("ffe7ad",opacity))
		glow(Vector2(x,y),6,"ffac56",opacity*.4)

func _candle(at: Vector2, pulse: float) -> void:
	glow(at, 41,"ff9733",.36+pulse)
	glow(at, 14,"ffd257",.57+pulse)
	dot(at,1.3,"ffeaad")

func _shaft(a: Vector2, b: Vector2, w: float, h: float, color: String) -> void:
	for i in 4:
		var f := (i-2)*.24
		var u := a+Vector2(w*f,0)
		var v := b+Vector2(h*f,0)
		draw_polygon([u,u+Vector2(w*.21,0),v+Vector2(h*.21,0),v],
			[fade(color,.18),fade(color,.13),fade(color,.02),fade(color,.045)])

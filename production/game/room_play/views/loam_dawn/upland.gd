extends "ink.gd"
## A strip of clear air between the grain fields carries the eye from
## the open river near the freight mill to the face of the hanging bank.
const Plains := preload("res://rooms/plains/p06/visual/vista.gd")
var close := false

func _draw() -> void:
	if close:
		var q := travel*VILLAGE
		flare(q+Vector2(1458,418),Vector2(514,239),Color("ffd5985c"))
		flare(q+Vector2(179,644),Vector2(395,241),Color("ffcd9277"))
		flare(q+Vector2(436,638),Vector2(344,185),Color("f6bd8767"))
		_fold(4,Vector2(.047,.031),207.,Color("fff1e5"))
		wash(Rect2(-65,671,1880,197),Color("16647800"),Color("2c7c87"))
		return
	var sun := SUN+travel*SKY
	draw_rect(view.grow(50),Color("ffd7a6"))
	place(sun.x,sun.y)
	var src := [0.,832.,1298.,1672.]
	var dst := [-1610.,-308.,312.,1430.]
	for j in 3:
		draw_texture_rect_region(Plains.SKY,Rect2(dst[j],-346,dst[j+1]-dst[j],733),
			Rect2(src[j],0,src[j+1]-src[j],552))
	wash(Rect2(-1610,-347,3040,230),Color("1c667465"),Color("1c667400"))
	wash(Rect2(-1610,211,3040,177),Color("ffdea300"),Color("ffd7a6"))
	glow(Vector2.ZERO,195.,"fff4af",.23)
	draw_arc(Vector2.ZERO,67.,0,TAU,112,Color("fff7ae77"),1.,true)
	reset()
	_fold(0,Vector2(.31,.155),354.,Color("fff7e9b6"))
	_fold(1,Vector2(.193,.105),319.,Color("ffe9e4ce"))
	_fold(2,Vector2(.113,.077),258.,Color("fff9edbb"))
	_birds()

func _height(x: float, layer: int) -> float:
	var y := 457.-222.*smoothstep(625.,1530.,x)
	match layer:
		0: y += 29.*sin(.0053*x+.7)-35.
		1: y += 34.*cos(.0067*x+1.2)+5.
		2: y += 17.*sin(.011*x)+94.
		4:
			y += 98.+95.*(1.-smoothstep(736.,1244.,x))+13.*sin(.0105*x)
			y -= 89.*exp(-pow((x-722.)/192.,2))
			y -= 43.*exp(-pow((x-400.)/145.,2))+51.*exp(-pow((x-1550.)/262.,2))
			y += 31.*exp(-pow((x-216.)/132.,2))
	return y

func _fold(layer: int, drift: Vector2, h: float, color: Color) -> void:
	var offset := drift*travel
	var uv := PackedVector2Array()
	var old: Vector2
	var foot: Vector2
	var prev: Color
	var step := 17.
	var span := 2240.
	var start := maxi(-13,floori((view.position.x-offset.x-42.)/step))
	var end := mini(115,ceili((view.end.x-offset.x+42.)/step))
	for j in range(start,end+1):
		var x := j*step
		var q := Vector2(x,_height(x,layer))+offset
		var wind := gust(q)-.5
		var crest := q+Vector2(21.,7.)*wind*(.42+layer*.137)
		var b := q+Vector2.DOWN*h
		var u := (x+225)/span
		var tone := color.lerp(color*Color("b9cbea"),.23-wind*.46)
		var frost := Color("adc3de")
		if j>start:
			marks.face([old,crest,b,foot],[prev,tone,tone*frost,prev*frost])
			uv.append_array([Vector2(u-step/span,0),Vector2(u,0),Vector2(u,1),Vector2(u-step/span,1)])
		old = crest
		foot = b
		prev = tone
	marks.finish(self,uv,Plains.BANKS[layer].get_rid())

func _birds() -> void:
	for i in 6:
		var x := fposmod(time*23.+i*28.+975,1710.)
		var pt0 := Vector2(x,160.+absf(i-2.)*9.+sin(x*.017)*5.)+travel*Vector2(.31,.13)
		if not view.grow(12).has_point(pt0): continue
		var k := 4.1+1.72*sin(i*4.)
		var dy := (.36+.66*cos(time*5.+i*3.1))*k
		var c := Color("fff5cdc7")
		flick(pt0,pt0+Vector2(-1.3*k,-dy),.87,c,.56)
		flick(pt0,pt0+Vector2(k,-dy*.86),.74,c,-.75)
	marks.finish(self)

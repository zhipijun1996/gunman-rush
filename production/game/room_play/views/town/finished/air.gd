extends "paint.gd"
## Wind travels east to west along the clotheslines and past the hearth.
const LINES = [[1395, 1680], [1918, 2208], [2490, 2680]]
const HEMS = ["ffe6bb", "75aca8", "db7661", "f6b468", "ffdeb6"]
var age := 0.0

func _process(delta: float) -> void:
	age += delta
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	var rect := get_canvas_transform().affine_inverse()*get_viewport_rect()
	if rect.intersects(Rect2(310,895,175,156)): _hearth()
	if rect.position.y > 878: return
	for k in LINES.size():
		if rect.intersects(Rect2(LINES[k][0]-20,695,330,123)):
			_laundry(LINES[k][0], LINES[k][1], k)
	for chimney in [Vector2(284,587), Vector2(1176,581), Vector2(2195,574)]:
		if rect.has_point(chimney) or rect.grow(180).has_point(chimney): _plume(chimney)
	for clump in [[7,63],[47,42],[62,67],[166,58],[184,31],[455,46],[655,42],[727,38],
			[1111,39],[1142,65],[1388,67],[1408,49],[1677,82],[1878,55],[1932,33],
			[2117,69],[2188,59],[2213,44],[2512,66],[2553,39],[2681,66],[2708,35]]:
		var x: float = clump[0]
		if not rect.grow(72).has_point(Vector2(x,868)): continue
		var width: float = clump[1]
		var gust := sin(age*2.2+x*.024)
		var size := Vector2(width*(1+.06*gust), width*(.61-.049*gust))
		draw_set_transform(Vector2(x,868), -.055*gust)
		sprite("props/meadow",Rect2(648,545,584,372),Rect2(-size*Vector2(.62,.97),size))
		reset()
		glow(Vector2(x-11,852), 27, "ffac73", .18)

func _plume(pot: Vector2) -> void:
	var prev := pot
	for i in 34:
		var f := i/34.
		var t := age-f*4.4
		var curl := sin(t*2.7+pot.x)
		var a := pot+Vector2((-155*f-22+18*curl)*f,-154*f + cos(t*4.1)*10*f)
		var c := Color("fff4ce")
		var opacity := .19*(1.-f)*(1.1+sin(t*4.2)*.6)
		glow(a, 12+49*f, c, opacity)
		if i>0:
			slash(a,prev+Vector2(1,3),4+13*f,fade(c,opacity*.68),2*curl)
		prev = a

func _hearth() -> void:
	var heat := sin(age*7.8)*.08+cos(age*16.27)*.04
	glow(Vector2(390,995), 116, "ff5c22", .38+heat)
	for j in 8:
		var x := 372+j*5
		var phase := age*7+j*2
		var root := Vector2(x,1007)
		var crest := root+Vector2(6*cos(phase*.63),-14-21*sin(j*.46)-9*sin(phase))
		var middle := root.lerp(crest,.5)+Vector2(3*sin(phase*1.45),0)
		draw_polygon([root-Vector2(5,0),middle-Vector2(4,0),crest,middle+Vector2(4,0),root+Vector2(5,0)],
			[Color("fff8a5"),Color("ff852b"),Color("ff694045"),Color("ff852b"),Color("ffe37f")])
		slash(root+Vector2(0,4),crest.lerp(root,.28),3,"fffbc2",sin(phase)*2)
		glow(middle,25,"ff9c32",.45)
	glow(Vector2(390,1002), 37, "ffef70", .81+heat)
	for b in 3:
		var base := Vector2(376+b*14,1008)
		oval(base, 11,4,"9b3826")
		slash(base+Vector2(-8,0),base+Vector2(10,-4),2.9,"ffd576")
		slash(base+Vector2(-5,-1),base+Vector2(9,-4),1.1,"fff9bb")
	for i in 16:
		var f := fposmod(age*.8+i*.38, 1.)
		var pt := Vector2(368+fposmod(i*8.74,43.)+5*sin(age*4+i),1006-f*62)
		slash(pt, pt+Vector2(.7,2.9), .95, fade(LIGHT,1-f))

func _laundry(a: float, b: float, index: int) -> void:
	var rope := PackedVector2Array()
	for k in 36: rope.append(Vector2(lerpf(a,b,k/35.),707+17*sin(k*PI/35.)))
	line(rope,"51323f",2.4)
	line(rope,"ffe7aa",.8)
	var count := 2 if index == 2 else 3
	var span := (b-a-32)/count
	for j in count:
		var first := a+23+j*span
		var w := span*.81
		var drop := 58+17*cos(index*5+j*3.41)
		var c := Color(HEMS[(index*2+j)%5])
		var hem := c.lerp(Color("763d56"),.58)
		var prev: Vector2
		var tip: Vector2
		var last: Color
		var gust := age*2.2+first*.024
		var offset := drop*(.21+.125*sin(gust))
		for k in 17:
			var u := k/16.
			var x := first+w*u
			var y := 707+sin((x-a)/(b-a)*PI)*17
			var angle := u*13.3+cos(gust-2*u)*.86
			var here := Vector2(x,y)
			var end := here+Vector2(-offset,drop-.18*offset+1.6*sin(angle)+3.8*sin(gust+4*u))
			var tint := c.lerp(Color("fff4bf"),.16+sin(angle)*.26)
			if k:
				draw_polygon([prev,here,end,tip],[last,tint,tint.darkened(.07),last.darkened(.06)])
				for stripe in [.08,.87,.94]:
					l(prev.lerp(tip,stripe),here.lerp(end,stripe),hem,1.5 if stripe==.87 else .85)
				l(prev,here,"fff6d6",1.2)
				l(tip,end, "904345bc", 1.3)
				l(tip-Vector2(0,1),end-Vector2(0,1),"fff9cf", .85)
			if not k or k==16:
				box(x-2,y-5,4,11,"6e3f43")
				box(x,y-5,1.7,10,"f0b772")
			prev = here
			tip = end
			last = tint

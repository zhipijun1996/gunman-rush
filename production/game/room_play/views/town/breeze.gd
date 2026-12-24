extends "brush.gd"
## A single travelling gust bends the hems, grasses and chimney plumes.
var age := 0.0
const LINE := [1395,1680,1918,2208,2490,2680]

func _process(delta: float) -> void:
	age += delta
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	_fire()
	for i in LINE.size()-1: _laundry(LINE[i],LINE[i+1],i)
	for p in [Vector2(284,614),Vector2(1176,608),Vector2(2195,601)]:
		for j in 8:
			var u := fposmod(age*.23+j*.125,1)
			var at: Vector2 = p+Vector2(-137*u*(u+.12)+7*sin(age*2+j),-114*u)
			oval(at.x,at.y,6+30*u,8+10*u,Color(CREAM,.3*(1-u)))
	for j in 175:
		var x := fposmod(j*107.81-age*(35+j%15),2930)
		var y := fposmod(j*201.3+age*15,805)+23*sin(x*.014+age*.56)
		var p := Vector2(x,y)
		var wind := Vector2(3+j%7,3*sin(y*.02+age*2+j))
		draw_line(p,p+wind,Color("ffdf8cbb") if j%2 else Color("fff8d8cb"),1+j%2,true)
	for x in [52,166,443,705,1137,1395,1557,1869,2020,2213,2544,2691]:
		for i in 15:
			var u: float = x+i*4
			var h := 8+21*absf(sin(u*1.4))
			var wind := h*(.34+.27*sin(age*2.2+u*.024))
			rod(u,867,u-wind,868-h,2,Color("516b57"))
			if i%3==1: rod(u-wind,868-h,u-wind*1.6,863-h,3,HONEY if i%2 else Color("f29f76"))
	for i in 3:
		var thread := PackedVector2Array()
		var progress := fposmod(age*.23+i*.33,1)
		var x := 1200-progress*1100
		for j in 25:
			var u := x+j*13
			thread.append(Vector2(u,252+100*i+15*sin(u*.016+age)-u*.082))
		draw_polyline(thread,Color(CREAM,sin(progress*PI)*.32),1.5,true)

func _fire() -> void:
	glow(390,993,95+9*sin(age*6),Color("ff8e2977"))
	for j in 7:
		var x := 367+j*8
		var y := 988+7*sin(age*9+j*4)-17*sin(PI*j/6)
		var d := sin(age*6+j)*8
		cut([x-6,1009,x+d,y-5,x+7,1009],Color("fb6936"))
		cut([x-6,1009,x+2,y+7,x+5,1009],HONEY)
		disc(x,1006,5,CREAM)
	for j in 11:
		var u := fposmod(j*.31+age*.68,1)
		disc(368+j*4+4*sin(age*4+j),1005-u*62,1.5,Color(CREAM,1-u))
	for j in 3:
		var dx := 386+j*14
		oval(dx,1008,11,4,OAK)
		rod(dx-8,1008,dx+5,1006,2,CREAM)

func _laundry(a: float,b: float,index: int) -> void:
	if index==1 or index==3: return
	var count := 3 if b-a>255 else 2
	var rope := PackedVector2Array()
	var width := (b-a-34)/count
	for j in 41:
		var u := j*.025
		rope.append(Vector2(lerpf(a,b,u),707+sin(u*PI)*18))
	draw_polyline(rope,BEAM,2,true)
	for j in count:
		var x := a+23+j*width
		var h := 61+21*sin(index*5+j*3)
		var c: Color = [CREAM,Color("91bab1"),Color("eb9466"),Color("ffd390")][(j+index)%4]
		var w := width*.8
		var y := 707+sin((x-a)/(b-a)*PI)*18
		var dy := 707+sin((x+w-a)/(b-a)*PI)*18-y
		var tip := 9+sin(age*2.2+x*.024)*7
		for k in 5:
			var u := k*.2
			var ax := x+w*u
			var ay := y+dy*u
			var arc := 3*sin(age*2.6+x+u*5)
			var next := 3*sin(age*2.6+x+(u+.2)*5)
			var p := Vector2(ax-tip,ay+h+arc)
			var q := Vector2(ax+w*.2-tip,ay+dy*.2+h+next)
			draw_colored_polygon(PackedVector2Array([Vector2(ax,ay),Vector2(ax+w*.2,ay+dy*.2),q,p]),c.darkened(.08 if k%2 else .0))
			draw_line(p-Vector2(0,7),q-Vector2(0,7),Color("94595279"),3,true)
		box(x-1,y-4,3,11,OAK)
		box(x+w-1,y+dy-4,3,11,OAK)

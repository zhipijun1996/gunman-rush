extends "ink.gd"
## Straw and pollen blown across the yard, fine falling water in the shaft.
## The carrying breeze dies away before the hanging filaments begin.
const Homes := preload("village.gd")
const Spring := preload("spring.gd")

func _draw() -> void:
	if view.position.y<895:
		_open_air()
	if view.end.y>815.:
		_drizzle()
	marks.finish(self)

func _open_air() -> void:
	var local := travel*VILLAGE
	for foot: Vector3 in [Homes.MILL_END[0],Homes.MILL_END[3],Homes.YARDS[2],Homes.YARDS[5]]:
		var q := local+Vector2(foot.x,foot.y)+Vector2(44.,-172.)*foot.z
		if not view.grow(135).has_point(q): continue
		var prev := q
		for j in range(1,18):
			var u := j/17.
			var v := time*1.75-4.5*u+foot.x
			var up := 67.*(1.-exp(-3.*u))
			var out := u*(45.+50.*u+13.*sin(v))
			var a := q+Vector2(out,-up+u*9.*cos(v*1.26))*foot.z
			var color := Color("fff0cd",(.34+.11*cos(time*2.2-14.*u))*(1.-u))
			flick(prev,a+(a-prev)*1.1,(3.1+u*10.)*foot.z,color)
			prev = a
	for i in 71:
		var u := fposmod(time*(.033+.015*cos(i))+i*.389,1.)
		var x := u*1940.-96.
		var y := 258.+.5*(1.+cos(7.43*i))*356.-162.*smoothstep(940.,1280.,x)
		var q := Vector2(x,y+24.*sin(i+u*17.)+12.*cos(time*1.4+i))
		if not view.grow(24).has_point(q): continue
		var strength := gust(q)
		var crest := q+Vector2(4.+strength*5.,2.2*sin(time*4.2+i))
		var gold := Color("ffe0a0") if i%6 else Color("ff8576")
		flick(q,crest,.56+.76*strength,Color(gold,.47+.27*cos(i*2.7+time)),1.)
		if i%4==1:
			flick(q-Vector2(19,-2),crest,.57,Color("fff0bf",strength*.51),.51)
	var sun := SUN+travel*SKY
	for i in range(-4,9):
		var u := .12*i+.052*sin(time*.42+1.73*i)
		var a := sun+Vector2(73*u,12)
		var b := a+Vector2(u,1.)*465
		var w := Vector2(27.+13*cos(i*3.1),0)
		var lit := Color("ffedb3",.035+.022*cos(i*3.2+time))
		var clear := Color(lit,0.)
		marks.face([a,a+w*.25,b+w,b-w],[lit,lit,clear,clear])

func _drizzle() -> void:
	for run: Vector4 in Spring.FALLS:
		var offset := travel*Spring.DRIFT
		var rect := Rect2(run.x-run.z*.56,run.y,run.z*1.12,run.w)
		if not view.intersects(Rect2(rect.position+offset,rect.size)): continue
		for i in 33:
			var line_x := fposmod(i*.28+run.x*.17,1.)-.5
			var t := fposmod(i*.612+time*(.4+.16*sin(i*2.72)),1.)
			var y := lerpf(run.y,run.y+run.w,.04+.86*t*t)
			var at := Vector2(run.x+line_x*run.z*(.94+.46*t),y)+offset
			if not view.grow(52).has_point(at): continue
			var lift := .26*sin(t*PI)
			flick(at,at+Vector2(line_x*1.2,13.+24.*t),.62+.36*cos(i),Color("edfff1",lift))
	for i in 127:
		var u := fposmod(i*.416+time*(.11+.12*absf(sin(i))),1.)
		var q := Vector2(277.+870.*fposmod(.43685*i,1.),864.+1183.*(.5+.5*cos(i*1.633)))
		var at := q+Vector2(9.*sin(i+u*3.13),147.*u*u)
		if not view.grow(12.).has_point(at): continue
		var milk := Color("f7ecbe").lerp(Color("b7efec"),smoothstep(960.,1650.,at.y))
		var alpha := (.33+.32*sin(i))*sin(PI*u)
		flick(at,at+Vector2(1.,2.+9.*u*u),.81,Color(milk,alpha),.31)
		if i%6==0:
			flare(at,Vector2(9.,13.),Color(milk,alpha*.49))

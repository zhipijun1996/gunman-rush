extends "../dawn/vista.gd"
## A single descending ribbon of grass seen through a cool, hollow well.
var drive: WorldOrbitDrive

func landscape() -> void:
	sky(Vector2(428,329),Vector2(.42,.29),.68)
	field(0,Vector2(-469,371),Vector2(.85,.72))
	field(2,Vector2(-259,467),Vector2(.79,.86))
	wash(Rect2(-55,80,1370,890),Color("41889e0e"),Color("27637d94"))
	field(4,Vector2(-80,576),Vector2(.88,.99),Color("dfe5eaff"))
	wash(Rect2(-55,486,1370,502),Color("5485a200"),Color("24465a99"))
	# The cool interior edge eases away from the two shelves.
	for side in [-1,1]:
		var x := 1250. if side>0 else 0.
		var span := 414. if side>0 else 298.
		var a := Vector2(x,-36)
		var d := Vector2(-side*span,0)
		var h := Vector2(0,870)
		draw_polygon([a,a+d,a+d+h,a+h],[Color("283562b9"),Color("24798c00"),Color("24798c00"),Color("213e5eb9")])
	# Old oak piers in the layer behind the axle. Their shadows disappear
	# into the bottom of the meadow, well behind the lowest carrier.
	var c := drive.position
	for sign_x in [-1,1]:
		var a := c+Vector2(sign_x*12,0)
		var b := a+Vector2(sign_x*83,303)
		var w := Vector2(sign_x*22,0)
		draw_polygon([a,b,b+w,a+w*.36],[Color("27324e8f"),Color("24516b44"),Color("24516b44"),Color("27324e8f")])
		l(a,b,"4328486a",4)
		l(a+w*.36,b+w,"29385655",4)
		l(a+w*.36,b+w,"ffcf8b6d",1)
		for j in range(1,6):
			var t := j*.18
			var u := a.lerp(b,t)
			l(u,u+w*(.36+t*.64),"42345677",5)
			l(u,u+w*(.36+t*.64),"ffd79967",1.25)
			l(u,a.lerp(b,t-.18)+w*(.24+t*.64),"35365571",2.5)
	# Luminous dust entering diagonally from the real passage.
	sun = Vector2(825,0)
	for j in 23:
		var k := j/22.
		var a := sun+Vector2(88*k-48,0)
		var b := a+Vector2(-626+774*k+22*cos(clock*.59+j),826+63*cos(j))
		var lit: Color = fade("fff1bc",.111+.034*sin(clock*.72+j*5.))
		var dim := Color(lit,0)
		draw_polygon([a,a+Vector2(8,0),b+Vector2(73,0),b],[lit,lit,dim,dim])
	_chimes(Vector2(362,241),1.)
	_chimes(Vector2(982,37),.85)
	glow(sun+Vector2(0,76),271,"ffedb3",.77)
	glow(Vector2(606,367),336,"ffdd96",.3)

# The small chimes in the eaves take the same gust as the sailcloth below.
func _chimes(anchor: Vector2,k: float) -> void:
	var force := Wind.field(anchor.x,anchor.y,clock)
	for i in 3:
		var a := anchor+Vector2((i-1)*14*k,0)
		var length := (19.+i*12.)*k
		var end := length+(27.-6.*i)*k
		place(a.x,a.y,.04+.19*force+.061*sin(clock*3.+i))
		l(Vector2.ZERO,Vector2(0,length+3),"63505cb6",1.2)
		l(Vector2(0,length),Vector2(0,end),"55425bd2",4.6*k)
		l(Vector2(0,length+1),Vector2(0,end-1),"d39663",2.5*k)
		l(Vector2(1,length),Vector2(1,end-5),"fff8b6e2",.95)
		box(-2*k,end-4,4*k,1.7,"7e5b63")
		if i==1:
			var tip := Vector2(-8-force*29,end+23-force*14)
			var neck := Vector2(0,end)
			var mid := neck.lerp(tip,.5)+Vector2(4,3)
			p([neck,mid+Vector2(3,0),tip,mid-Vector2(4,0)],"bb5456c4")
			line([neck,mid+Vector2(3,0),tip],"ffdb9d",.7)
		reset()

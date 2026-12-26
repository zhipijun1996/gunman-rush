extends "../dawn/shore.gd"
## The curved factory lintel follows the surveyed polygon, including
## the long straight cheek above d220. All fasteners sit inside it.
const IRON := Color("1c344a")
const SCALE := Color("38616c")
const NIGHT := Color("12162b")
const OXIDE := Color("824142")
const BRONZE := Color("ab5b45")
const BURNISH := Color("e09458")
const LEMON := Color("ffe7aa")

func stud(a: Vector2,d: float,bright:=true) -> void:
	dot(a,d+1,NIGHT)
	dot(a,d,BRONZE if bright else IRON)
	dot(a-Vector2(.21,.22)*d,d*.7,BURNISH if bright else SCALE)
	dot(a-Vector2(.28,.32)*d,d*.4,LEMON if bright else Color("8f9f92"))

func _plate(x: float,y: float,w: float,h: float,left: Color,right: Color) -> void:
	draw_polygon([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],
		[left,right,right,left])

func _pipe(x: float,y: float,w: float,h: float,copper: bool) -> void:
	var face := BRONZE if copper else SCALE
	var lit := BURNISH if copper else Color("8aa498")
	var back := OXIDE if copper else IRON
	box(x-w*.5,y,w,h,NIGHT)
	_plate(x-w*.5+2,y,w*.29,h,back,face)
	_plate(x-w*.21,y,w*.58,h,face,back)
	box(x+w*.34,y,w*.09,h,"132136")
	box(x-w*.36,y,w*.067,h,lit)
	box(x-w*.16,y,w*.066,h,Color(lit,.35))
	for i in int(h*.16):
		var q := Vector2(x+r(-.4,.4)*w,y+r(.08,.92)*h)
		slash(q,q+Vector2(r(-1,1),r(2,16)),r(.31,1.5),fade(pick([lit,back]),r(.09,.56)))

func _clamp(x: float,y: float,w: float) -> void:
	place(x,y)
	box(-w*.5-4,-6,w+8,14,NIGHT)
	_plate(-w*.5-2,-4,w+4,8,SCALE,IRON)
	box(-w*.5-1,-4,w+2,1.8,BURNISH)
	box(-w*.5,3,w,1.6,OXIDE)
	stud(Vector2(-w*.31,0),1.57)
	stud(Vector2(w*.31,0),1.57,false)
	reset()

func awning(shape: PackedVector2Array) -> void:
	var points := shape.slice(3)
	points.append(shape[0])
	var normals := PackedVector2Array()
	for j in points.size():
		var span := points[maxi(0,j-1)]-points[mini(j+1,points.size()-1)]
		normals.append(span.normalized().orthogonal())
	# Ribbed arch with a warm return under its outer flange.
	for j in range(1,points.size()):
		var a := points[j-1]
		var b := points[j]
		var n := normals[j-1]
		var m := normals[j]
		var shade := Color("233e52") if j%2 else Color("1f384e")
		draw_polygon([a,b,b+m*96,a+n*96],[shade,shade,NIGHT,NIGHT])
		p([a+n*2,b+m*2,b+m*10,a+n*10],IRON)
		p([a+n*3,b+m*3,b+m*6,a+n*6],BRONZE)
		p([a+n*10,b+m*10,b+m*38,a+n*38],NIGHT)
		draw_polygon([a+n*12,b+m*12,b+m*36,a+n*36],[SCALE,SCALE,IRON,IRON])
		l(a+n*10,b+m*10,BURNISH,1.25)
		l(a+n*12,b+m*12,"68867f",1.63)
		l(a+n*39,b+m*39,SCALE,1.35)
		l(a+n*2,b+m*2,"f7c584",1.35)
		if j>1 and b.y>4:
			l(b+m*12,b+m*38,NIGHT,3)
			l(b+m*39,b+m*96,Color("183146"),5)
			l(b+m*12+Vector2(.7,-.7),b+m*37+Vector2(.7,-.7),SCALE,1.3)
			stud(b+m*11,4)
			stud(b+m*37,2.55,false)
			stud(b+m*58,2.2,false)
	for j in range(4):
		var x := 1745+j*41
		var y := 318-j*37
		var w := 25. if j%2 else 32.
		_pipe(x,y,w,549-y,j==1)
		_clamp(x,y+44,w)
		_clamp(x,510,w)
		for offset in [0,13]:
			var q := Vector2(x,y+offset)
			var arc := PackedVector2Array()
			for i in 14: arc.append(q+Vector2.from_angle(PI+i*PI/26.)*32+Vector2(32,0))
			arc.append(Vector2(1900,y+offset-32))
			line(arc,NIGHT,14)
			line(arc,IRON,10.6)
			line(arc,BURNISH if j==1 else SCALE,2.4)
	# A deep box lintel supports the flues and casts a hard shadow at y575.
	box(1725,531,175,44,NIGHT)
	box(1725,533,175,4,SCALE)
	box(1725,534,175,1.4,"7c8b88")
	box(1725,541,175,21,IRON)
	for j in 5:
		var a := Vector2(1729+34*j,540)
		var b := a+Vector2(30,22)
		var c := a+Vector2(0,22)
		l(a,b,NIGHT,5.4)
		l(c,a+Vector2(30,0),SCALE,4.6)
		l(c,a+Vector2(30,0),BRONZE,2.2)
		l(a,c,NIGHT,3)
		stud(a+Vector2(0,3),2.22)
	box(1725,564,175,6,OXIDE)
	box(1725,568,175,1.8,BURNISH)
	box(1725,572,175,2,LEMON)
	for x in [1735,1811,1886]:
		box(x-9,534,18,35,NIGHT)
		_plate(x-7,535,14,31,SCALE,IRON)
		stud(Vector2(x,540),2.8)
		box(x-4,547,8,14,OXIDE)
		box(x-2,547,4,12,"ffbf70")
		glow(Vector2(x,556),24,"feb06b",.42)

func landing(deck: Rect2,rise: Rect2,lip: Rect2) -> void:
	# The open bay below the ledge remains clear for the arriving bale.
	var x := int(deck.position.x)
	var y := int(deck.position.y)
	box(x,y,350,426,"12192e")
	_plate(x+14,y+4,349,425,IRON,NIGHT)
	for j in 6:
		var a := Vector2(x+25+j*58,y+14)
		var b := a+Vector2(0,54)
		box(a.x-24,a.y+5,53,42,NIGHT)
		box(a.x-21,a.y+8,47,35,IRON)
		box(a.x-17,a.y+12,39,26,NIGHT)
		box(a.x-17,a.y+11,39,2,OXIDE)
		for i in 4:
			var x0 := a.x+9*i-15
			box(x0,a.y+15,5,18,"754348")
			box(x0,a.y+15,5,3,"c9774a")
			box(x0,a.y+15,1,18,"cc7446")
		if j%3==0: glow(a+Vector2(0,16),42,"ed7941",.19)
		l(a+Vector2(-20,2),b+Vector2(-20,0),IRON,4.8)
	for j in 3:
		var a := Vector2(x+j*114,y+82)
		for i in 5:
			var p0 := a+Vector2(9+i*21,7)
			var p1 := p0+Vector2(0,329)
			l(p0,p1,"162039",12)
			l(p0-Vector2(6,0),p1-Vector2(6,0),"273a50",2.35)
		for side in [0,1]:
			var d := Vector2(105*side,0)
			var e := Vector2(105*(1-side),116)
			l(a+d,a+e,NIGHT,18)
			l(a+d,a+e,"2a4657",7)
			l(a+d-Vector2(0,3),a+e-Vector2(0,3),"5f6d6b",1.3)
		var post := a+Vector2(9,0)
		_pipe(post.x,post.y,24,338,false)
		_clamp(post.x,post.y+102,24)
		_clamp(post.x,post.y+199,24)
	for rail_y in [y+60,y+74,y+225,y+284,y+377,y+410]:
		box(x,rail_y,350,16,NIGHT)
		box(x+2,rail_y+2,348,11,OXIDE if rail_y<880 else IRON)
		box(x+2,rail_y+2,348,2,BRONZE if rail_y<880 else SCALE)
		for j in 8: stud(Vector2(x+11+j*46,rail_y+7),2.2,false)
	# The rib stays inset into the bank at the shaft wall.
	l(Vector2(x+2,y+6),Vector2(x+2,rise.position.y),"97574a",3.5)
	for j in 4:
		var point := Vector2(x+12+j*109,y+62)
		box(point.x-12,point.y-13,24,41,NIGHT)
		box(point.x-9,point.y-11,18,36,IRON)
		for dy in [0,14]: stud(point+Vector2(0,dy),3.5)
	for i in 5:
		var pin := Vector2(x+11,y+119+i*51)
		stud(pin,2.8)
		beam(pin-Vector2(6,20),pin+Vector2(-6,16),1.1,SCALE)
	for i in 3:
		var base := Vector2(x+26+114*i,y+302)
		for j in 4:
			var q := base+Vector2(j*22,0)
			box(q.x,q.y,15,72,NIGHT)
			box(q.x+2,q.y+2,11,68,"3a2f3a")
			box(q.x+4,q.y+5,7,26,"70403c")
			box(q.x+5,q.y+7,4,10,"a76347")
			l(q+Vector2(0,21),q+Vector2(14,21),IRON,4)
			l(q+Vector2(0,52),q+Vector2(14,52),IRON,4)
	floor_strip(deck,true)
	floor_strip(rise,false)
	var a := lip.position+Vector2(7,13)
	var b := Vector2(deck.position.x,lip.end.y+56)
	l(a,b,NIGHT,9)
	l(a,b,"416273",5.7)
	l(a-Vector2(0,2),b-Vector2(0,2),BURNISH,2.2)
	for i in range(1,4):
		var q := a.lerp(b,.25*i)
		l(q,Vector2(q.x,lip.end.y),IRON,5)
		stud(q,2.62)
	stud(b,4)

func floor_strip(deck: Rect2,plain: bool) -> void:
	var x := deck.position.x
	var y := deck.position.y
	var w := deck.size.x
	var n := ceili(w/38.)
	var h := 19. if plain else 27.
	if not plain:
		box(x,y,w,56,NIGHT)
		box(x,y+18,w,36,IRON)
		for j in n:
			var a := Vector2(x+j*w/n+3,y+h)
			var b := a+Vector2(w/n-4,23)
			p([a,b,Vector2(a.x,b.y)],NIGHT)
			l(a,b,BRONZE,2)
			stud(a,2.5)
		box(x,y+48,w,6,"0f1427")
	box(x,y,w,h,NIGHT)
	for i in n:
		var start := x+w*i/n+1
		var width := w/n-2
		_plate(start,y+2,width,10,OXIDE,BRONZE)
		box(start,y+3,width,2.7,BURNISH)
		box(start,y+11,width,2,"422639")
		beam(Vector2(start+3,y+5),Vector2(start+width*.85,y+2),1.08,"ffd68e")
		if i%2==0 or i==n-1:
			stud(Vector2(start+6,y+8),2.24)
	box(x,y,w,2,LEMON)

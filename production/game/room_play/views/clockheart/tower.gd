extends "tower_paint.gd"

var axles: Array[Vector2]
var host: FixedWorldRoom
var shelf: Rect2
var rim: PackedVector2Array

func build(data: Dictionary,room: FixedWorldRoom,light: Texture2D,shadow: Texture2D) -> void:
	prepare(data,light,shadow)
	shelf = FixedWorldProvider.rect(data.ledges[0])
	for fixture: Dictionary in data.devices:
		if fixture.id == "hazard.gear": axles.append(Vector2(fixture.x,fixture.y))
	host = room
	for point in data.walls[0]:
		rim.append(FixedWorldProvider.point(point))
	for backdrop in [preload("tower_belfry.gd").new(),preload("tower_clock.gd").new()]:
		backdrop.prepare(data,light,shadow)
		backdrop.show_behind_parent = true
		add_child(backdrop)

func _draw() -> void:
	rng.seed = 178
	_casing()
	for i in [9,10,11]:
		_cables(rects[i],rects[8].end.y if i == 9 else -24.0)
	_pier(rects[6])
	for i in [7,9,10,11]: _weight(rects[i])
	_truss(rects[8])
	_truss(rects[12])
	for center in axles:
		draw_circle(center,28,NIGHT)
		roundel(center,25,GLINT,OXIDE)
		draw_circle(center,20,INK)
		arc(center,16,TEAL,2)
		for i in 8: stud(center+Vector2.from_angle(i*PI/4)*22,1.9)
	# Devices install after build and before the first draw. The spike skin
	# embeds 8 px into the column, leaving the inner edge of the plate visible.
	for strip: Dictionary in host.spike_strips:
		var spike := FixedWorldProvider.rect(strip.bounds)
		if strip.facing != "left" or spike.end.x != rects[7].position.x: continue
		plate(spike.end.x,spike.position.y,15,spike.size.y,Color("e25438"),Color("461e31"),true)
		box(spike.end.x+8,spike.position.y,2,spike.size.y,Color("ff6945"))
	_foot(shelf)
	for p: Vector2 in [Vector2(696,653),Vector2(1039,146),Vector2(1244,1297),Vector2(1495,1547)]:
		draw_circle(p,10,OXIDE)
		arc(p,9,BRASS,2)
		stud(p,4)

func _casing() -> void:
	face(rim,INK)
	for i in range(1,rim.size()):
		var a := rim[i-1]
		var b := rim[i]
		if b.x <= a.x or b.y <= a.y or b.x > 2075: continue
		var n := (b-a).normalized().orthogonal()
		for band in [[34,INDIGO,39],[2,COPPER,4],[5,BRASS,2],[13,TEAL,4],[49,NIGHT,5],[53,COPPER,2]]:
			stroke(a+n*band[0],b+n*band[0],band[1],band[2])
		for j in 11:
			var p := a.lerp(b,(j+.5)/11)+n*31
			stroke(p-n*11,p+n*11,INK,12)
			stud(p,3.3)

func _cables(r: Rect2, top: float) -> void:
	var end := r.position.y
	for x in [r.position.x+17,r.end.x-17]:
		var left := float(x)-2
		box(left,top,4,end-top,Color("392d39"))
		box(left,top,1,end-top,Color("ffcd89"))
		for y in range(int(end)-42,int(top)+5,-126):
			box(left-1,y,6,13,OXIDE)
			plate(left-1,y,5,11,GLINT,COPPER,true)
			box(left-1,y+3,6,1,OXIDE)
		for i in 3:
			var y := end-15+5*i
			box(left-i-2,y,8+2*i,5,INK)
			plate(left-i-2,y,7+2*i,3,GLINT,COPPER,true)

func _foot(r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	box(x,y,w,10,INK)
	plate(x+1,y,w-2,8,GLINT,COPPER)
	box(x,y,w,2,SUN)
	box(x,y+6,w,2,OXIDE)
	var count := maxi(4,roundi(w/33))
	for i in range(count+1):
		var u := x+3+i*(w-6)/count
		box(u-1,y+1,3,8,Color("602f37"))
		box(u-1,y,1,6,BRASS)
		box(u,y,1,3,GLINT)

func _truss(r: Rect2) -> void:
	draw_rect(r,NIGHT)
	var y := r.position.y
	var x := r.position.x
	var w := r.size.x
	var h := r.size.y
	plate(x+3,y+10,w-6,h-14,INK,Color("25324a"))
	var count := roundi(w/(h*.95))
	var size := (w-12)/count
	for i in count:
		var left := Vector2(x+6+i*size,y+12)
		var mid := left+Vector2(size*.5,h-22)
		for p: Vector2 in [left,left+Vector2(size,0)]:
			stroke(p+Vector2(3,1),mid+Vector2(3,1),NIGHT,9)
			stroke(p,mid,TEAL if p.x < mid.x else Color("254659"),7)
			stroke(p-Vector2(2,0),mid-Vector2(2,0),Color("78989282"))
		if i%2==0: stud(mid,2.2)
	box(x+2,y+h-9,w-4,5,Color("29495d"))
	box(x+2,y+h-9,w-4,1,TEAL)
	box(x,y+9,w,4,Color("141227bb"))
	for i in range(count+1):
		if i%4 and i < count: continue
		var px := x+6+size*i
		box(px-6,y+10,12,h-10,INK)
		plate(px-4,y+10,7,h-15,TEAL,INDIGO,true)
		box(px-5,y+9,10,5,COPPER)
		stud(Vector2(px,y+h-12),2.5)
	_foot(r)
	flecks(r.grow(-8),count*6,Vector2(13,-4))

func _rotor(p: Vector2,r: float) -> void:
	draw_circle(p+Vector2(3,5),r+2,NIGHT)
	roundel(p,r,GLINT,OXIDE)
	draw_circle(p,r-3.5,INK)
	arc(p,r-7,Color("466974"),2)
	for i in 8:
		var d := Vector2.from_angle((i+.5)*PI/4)
		var n := d.orthogonal()
		var e := p+d*(r-5)
		tint([p+n*2,e+n*4,e-n*4,p-n*2],[COPPER,BRASS,COPPER,OXIDE])
		stud(e,2.3)
	roundel(p,r*.44,BRASS,OXIDE)
	draw_circle(p,r*.36,INK)
	roundel(p,r*.26,GLINT,COPPER)
	arc(p,r*.215,GLINT,1,3.4,4.6)
	arc(p,r-.8,SUN,1,3.26,4.1)

func _weight(r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	var h := r.size.y
	var w := r.size.x
	var c := r.get_center()
	draw_rect(r,NIGHT)
	plate(x+4,y+5,w-8,h-8,Color("264962"),INK,true)
	plate(x+12,y+11,w-24,h-24,INK,Color("17223a"))
	for i in 4:
		var l := x+16+i*(w-32)/4
		box(l,y+14,(w-34)/4-2,h-32,Color("31596b63"))
		box(l,y+14,1,h-32,Color("66808d50"))
	var count := maxi(1,roundi((h-65)/(w*.89)))
	var span := (h-65)/count
	for i in count:
		var j := y+32+i*span
		for side in [-1,1]:
			var a := Vector2(c.x+side*(w*.5-12),j)
			var b := Vector2(c.x-side*(w*.5-12),j+span)
			stroke(a+Vector2(3,5),b+Vector2(3,5),Color("101327bb"),12)
			stroke(a,b,Color("244756") if side<0 else Color("306174"),10)
			stroke(a-Vector2(0,5),b-Vector2(0,5),Color("6a878b9b"),1.3)
		if i < count-1:
			box(x+8,j+span-4,w-16,9,INK)
			box(x+8,j+span-4,w-16,2,TEAL)
	for px in [x+5,r.end.x-12]:
		plate(px,y+10,7,h-18,TEAL,INK,true)
		box(px,y+9,1.5,h-16,Color("8fa0a1"))
		for i in range(1,count):
			stud(Vector2(px+3,y+32+i*span),2.7)
	for j in [y+8,r.end.y-34]:
		box(x+2,j,w-4,31,INK)
		plate(x+3,j+1,w-6,21,Color("496574"),INDIGO)
		plate(x+3,j+17,w-6,7,BRASS,OXIDE)
		box(x+3,j+17,w-6,1,GLINT)
		for px in [x+4,r.end.x-25]:
			plate(px,j+1,21,26,COPPER,OXIDE,true)
			plate(px+1,j+1,5,26,BRASS,COPPER,true)
			box(px,j+1,21,1,GLINT)
			stud(Vector2(px+11,j+12),4)
		for px in [x+33,r.end.x-33]: stud(Vector2(px,j+9),2.4)
	_foot(r)
	flecks(r.grow(-5),int(h*.31),Vector2(11,-6))
	_rotor(c,minf(w*.37,55))
	box(x+1,y+6,1.5,h-11,Color("ffd98cce"))
	wash(Vector2(x+8,y+24),83,101,Color("ffa85145"))


func _pier(r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	var end := r.end.y
	draw_rect(r,NIGHT)
	# Broken voussoir below the crossing, set back into the haze.
	face([Vector2(x,y+79),Vector2(x-48,y+99),Vector2(x-54,y+119),Vector2(x-35,y+120),Vector2(x,y+181)],Color("48576a"))
	face([Vector2(x,y+79),Vector2(x-48,y+99),Vector2(x-54,y+119),Vector2(x,y+105)],Color("9f8982"))
	for i in 8:
		var l := x+171*i
		plate(l+4,y+65,164,r.size.y-65,INDIGO,NIGHT)
		for j in 17:
			var at := y+82+j*61
			var offset := 40.0 if j%2 else 100.0
			box(l+2,at,166,3,Color("0b112797"))
			box(l+2,at+3,166,1,Color("4f566452"))
			box(l+offset,at,3,61,Color("0b112797"))
		for k in 4:
			var w := 58.0-k*5
			var shape := PackedVector2Array([Vector2(l+85-w,end)])
			for j in range(-12,13):
				var a := j*PI/24
				shape.append(Vector2(l+85+w*sin(a),y+127+k*8+94*(1-cos(a)+.2*absf(sin(2*a)))))
			shape.append(Vector2(l+85+w,end))
			face(shape,[Color("395169"),INK,Color("293048"),NIGHT][k])
		plate(l+6,y+63,15,r.size.y-63,Color("466777"),INDIGO,true)
		box(l+6,y+67,1.5,r.size.y-67,Color("946452"))
		for j in 5:
			var at := y+112+224*j
			box(l+1,at,29,18,INK)
			plate(l+2,at,26,12,TEAL,INDIGO,true)
			box(l+2,at,26,2,COPPER)
			stud(Vector2(l+14,at+6),2.4)
		chip(l+85,y+140,14,31,Color("172036"))
		chip(l+85,y+140,9,21,TEAL)
		flecks(Rect2(l,y+69,164,567),120,Vector2(16,-9))
	plate(x,y+60,r.size.x,89,Color("0f112adb"),Color("11142b00"))
	_truss(Rect2(r.position,Vector2(r.size.x,65)))
	box(x,y+8,2,572,Color("d28a65ad"))
	wash(Vector2(x+6,y+19),139,250,Color("ffc76b6e"))


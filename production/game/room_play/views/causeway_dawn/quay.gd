extends "../dawn/shore.gd"
## Record each rigid strip at its own contact, including the stepped
## polygonal roadway. No undergrowth or landing glint on a bed of thorns.
var scorched: Array[Rect2] = []
var sockets := PackedVector2Array()
var crown: Array[Rect2] = []

func build(data: Dictionary, light: Texture2D) -> void:
	super.build(data,light)
	var stone := preload("eyes.gd").new()
	stone.show_behind_parent = true
	stone.texture_repeat = TEXTURE_REPEAT_ENABLED
	add_child(stone)
	for item in data.devices:
		if item.id == "hazard.spikes":
			scorched.append(Rect2(item.x,item.y,item.params.w,item.params.h))
		if item.id == "hazard.gear":
			sockets.append(Vector2(item.x,item.y))
	for shape in shell:
		for i in shape.size():
			var a := shape[i-1]
			var b := shape[i]
			if a.y != b.y or b.x <= a.x: continue
			var mid := a.lerp(b,.5)
			if not Geometry2D.is_point_in_polygon(mid+Vector2.DOWN,shape): continue
			if rock.any(func(rect): return rect.has_point(mid+Vector2.UP)): continue
			var slab := Rect2(a,Vector2(b.x-a.x,1))
			crown.append(slab)
			receivers.append(slab)
			for x in range(7,int(b.x-a.x)-3,8):
				grass.append(Vector3(a.x+x+r(-2,2),a.y+1,r(4,10)))
	for bed in scorched:
		var y := bed.end.y
		receivers = receivers.filter(func(slab): return slab.position != Vector2(bed.position.x,y))
		grass = grass.filter(func(s): return s.y != y+1 or s.x < bed.position.x or s.x >= bed.end.x)

func _draw() -> void:
	super._draw()
	for slab in crown:
		_garden(slab.position,slab.position+Vector2(slab.size.x,0),52)
	for bed in scorched: _furnace(bed)
	for pivot in sockets: _socket(pivot)
	_strata()
	# The long jambs terminate inside two bank rectangles. Only the portions
	# above the actual return ledges receive wear.
	_cut(Vector2(800,875),Vector2(800,1265),Vector2.LEFT,38)
	_cut(Vector2(1200,1075),Vector2(1200,1265),Vector2.RIGHT,36)

func _garden(a: Vector2,b: Vector2,h: float) -> void:
	if scorched.any(func(bed): return bed.end == b): return
	super._garden(a,b,h)

func _socket(pivot: Vector2) -> void:
	glow(pivot,58,"ffe7aa",.42)
	dot(pivot,28,"28182a")
	ring(pivot,23,"7d2735",6)
	ring(pivot,21,"fc5530",3.6)
	ring(pivot,19,"ffb675",1)
	ring(pivot,13,"e6452e",4)
	ring(pivot,11,"ff9763",1)

func _furnace(bed: Rect2) -> void:
	var w := bed.size.x
	var h := bed.size.y
	var a := bed.position
	place(a.x,bed.end.y)
	var hot := Color("e84a3eb3")
	var cold := Color("ed584600")
	draw_polygon([Vector2(0,-h),Vector2(w,-h),Vector2(w,0),Vector2.ZERO],[cold,cold,hot,hot])
	box(0,0,w,10,"40172b")
	box(0,1,w,3,"e84d35")
	box(0,4,w,1.5,"94283b")
	for i in range(2,int(w)-3,8):
		var end := Vector2(i+4,r(2,8))
		beam(Vector2(i,2),end,2,"ff7c49")
		beam(Vector2(i,0),end*.99,1.1,"ffd18a")
	# Stock thorns cover the first few pixels of their host rock. Leave a
	# scorched wrought-iron tongue visible below them on both kinds of host.
	if w==480:
		box(0,6,w,26,"131629")
		for i in 12:
			var x := i*40
			var corner := Vector2(x+1,14)
			var foot := Vector2(x+20,30)
			var right := Vector2(x+39,14)
			line([corner,foot,right],"284155",4)
			l(corner,foot,"6b4c4c",1.5)
			l(foot,right,"435963",1.3)
			l(Vector2(x,14),Vector2(x,30),"34525f",3)
			dot(foot,1.6,"b5694c")
		box(0,30,w,2,"314256")
	box(0,8,w,8,"21182a")
	box(0,9,w,2,"782a34")
	for i in range(1,int(w)-7,14):
		var face := Vector2(i,10)
		beam(face,face+Vector2(10,1.4),1.3,"c65b43")
		beam(face+Vector2(2,1),face+Vector2(5,5),2.4,"633041")
	var count := ceili(w/53.)
	for j in range(count+1):
		var x := 3+(w-6)*j/count
		box(x-3,7,6,9,"352238")
		box(x-3,8,5,6,"91433f")
		dot(Vector2(x-1,11),1.1,"e98d55")
	reset()

func _basalt(outline: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for v in outline:
		uv.append(Vector2(v.x-.22*v.y,v.y+.17*v.x)/847.)
	draw_colored_polygon(outline,Color("ecf5ff"),uv,ART.basalt)

func tuft(a: Vector2,k: float) -> void:
	# Keep the crest to the inside of the two jambs in the covered shaft.
	if a.y>1240:
		if a.x<830 or a.x>1170: return
		k *= .52
	if a.x>1098 and a.x<1170 and a.y==725: k *= .41
	if a.y in [943,997] and k>.59: k *= .73
	super.tuft(a,k)

func _vine(a: Vector2,k: float) -> void:
	if a.y==867 or a.y>1240 or (a.y==725 and a.x<1170): return
	if (a.x>2950 and a.x<3280) or a.y==75: return
	super._vine(a,k)

func _strata() -> void:
	# Large broken core planes in the solid rock, away from any playable edge.
	var shade := Color("070f26d8")
	var faint := Color(shade,0)
	draw_polygon([Vector2(0,657),Vector2(730,747),Vector2(730,1330),Vector2(0,1330)],[faint,faint,shade,shade])
	draw_polygon([Vector2(1200,1078),Vector2(3450,1020),Vector2(3450,1330),Vector2(1200,1330)],[faint,faint,shade,shade])
	draw_polygon([Vector2(2450,0),Vector2(3450,0),Vector2(3450,515),Vector2(2700,321)],[faint,shade,faint,faint])
	for seam in [Vector3(324,766,1.02),Vector3(751,992,.68),Vector3(1504,945,.65),
			Vector3(2388,1113,.73),Vector3(3159,1091,1.21),Vector3(3075,65,1.04),Vector3(3360,201,1.13)]:
		place(seam.x,seam.y,r(-.11,.12),seam.z)
		var a := Vector2.ZERO
		for j in 8:
			var v := Vector2(r(-41,-5),r(18,44))
			var b := a+v
			var knee := a+Vector2(-20,4)
			var lip := a+Vector2(3,12)
			beam(b,a,7,"0c122482")
			beam(lip,b,r(3,14),"3a556a37")
			beam(knee,b,4,"14243375")
			l(a,b,"090e20cd",3.3)
			l(a+Vector2(2,2),a.lerp(b,.77),"42607455",1.1)
			for sliver in 4:
				var q := a.lerp(b,r(.04,.96))
				slash(q,q+Vector2(r(-65,-7),r(-20,5)),r(1,7),"28465745")
			a = b
		reset()

extends "brass.gd"
## The world document supplies polygonal terrain. Only exposed runs in this
## room receive a crown. In particular the two parts of the quay have one lip.
var stone := {}
var decks := {}

func build(data: Dictionary, light: Texture2D) -> void:
	g = data
	halo = light
	bounds = FixedWorldProvider.rect(data.bounds)
	texture_repeat = TEXTURE_REPEAT_ENABLED
	for part: Dictionary in data.entities.values():
		match part.definition_id:
			"terrain.polygon":
				var shape := PackedVector2Array()
				for raw: Array in part.properties.points:
					shape.append(FixedWorldProvider.point(raw))
				stone[part.id] = shape
			"platform.timber":
				var deck := FixedWorldProvider.rect(part.properties.rect)
				decks[part.id] = deck
				receivers.append(deck)
	for key in ["bank","step","threshold","east_bank"]:
		var edge: PackedVector2Array = stone[key]
		var end: Vector2 = stone.step[0] if key=="bank" else edge[1]
		receivers.append(Rect2(edge[0],Vector2(end.x-edge[0].x,1)))
	rng.seed = 908
	for run in [Vector3(150,296,1328),Vector3(344,550,1462),Vector3(400,1340,1200)]:
		for x in range(int(run.x)+7,int(run.y)-5,7):
			grass.append(Vector3(x+r(-2,2),run.z+1,r(5,13)))

func _draw() -> void:
	rng.seed = 9014
	for shape: PackedVector2Array in stone.values(): _basalt(shape)
	_cut(Vector2(150,550),Vector2(150,1500),Vector2.LEFT,46)
	_cut(Vector2(550,1200),Vector2(550,1500),Vector2.RIGHT,61)
	_garden(Vector2(550,1200),Vector2(1340,1200),86)
	_hollow()
	awning(stone.roof)
	landing(_face("east_bank"),_face("step"),decks.quay)
	for id in decks: _tread(decks[id],id)
	_town()

func _face(id: String) -> Rect2:
	var edge: PackedVector2Array = stone[id]
	return Rect2(edge[0],edge[2]-edge[0])

func _tread(deck: Rect2,id: String) -> void:
	var a := deck.position
	var w := deck.size.x
	var h := deck.size.y
	var east := id in ["quay","west_bridge","east_bridge"]
	var sill := id in ["high_lip","low_lip","south_sill"]
	var red := Color("96463c") if not east else Color("914739")
	var deep := Color("461e2e") if not east else Color("10233c")
	if not east:
		var right := id in ["high_lip","south_sill"]
		var q := Vector2(deck.end.x if right else deck.position.x,deck.end.y-1)
		var sign_x := -1. if right else 1.
		var depth := 40. if id!="tea" else 55.
		if id=="south_sill": depth = 30
		var end := q+Vector2(sign_x*(w-11),0)
		var foot := q+Vector2(0,depth)
		var cut := q.lerp(end,.4)+Vector2(0,19)
		l(end,cut,deep,6)
		l(cut,foot,deep,7)
		l(cut,foot,SCALE if sill else red,3)
		l(end,cut,SCALE if sill else red,2.7)
		l(foot+Vector2(0,-3),cut+Vector2(0,-3),"b97f5d",1.25)
		var tongue := Vector2(q.x+sign_x*11,q.y)
		l(tongue,tongue+Vector2(0,depth),deep,9)
		l(tongue,tongue+Vector2(0,depth),SCALE if sill else red,4)
		for j in range(1,4):
			var pin := foot.lerp(cut,j*.25)
			var head := Vector2(pin.x,q.y)
			l(head,pin,IRON if sill else deep,3)
			stud(pin,1.7)
		for pin: Vector2 in [cut,foot]: stud(pin,3.2)
		if id=="eave":
			p([q,foot,cut,end],Color("53263aab"))
	box(a.x,a.y,w,h,NIGHT)
	var n := ceili(w/24.)
	for i in n:
		var left := a.x+w*i/n+1
		var dx := w/n-2
		var y := a.y
		box(left,y+2,dx,h-4,IRON if sill else red)
		_plate(left+1,y+2,dx-2,h*.45,BRONZE,BURNISH)
		box(left,y+2,dx,1.6,"f4bc7a")
		box(left,y+h-4,dx,2,SCALE if sill else deep)
		if sill: beam(Vector2(left+4,y+h-4),Vector2(left+10,y+3),2.1,"4fa799")
		if not east: slash(Vector2(left+2,y+5),Vector2(left+dx*.7,y+4),.73,"ffd89c")
	for x in [a.x+5,a.x+w-5]:
		box(x-5,a.y,10,h,NIGHT)
		stud(Vector2(x,a.y+h*.51),minf(3.14,h*.245))
	box(a.x,a.y,w,2,LEMON)
	box(a.x+6,a.y,w-12,.9,LIGHT)

func _town() -> void:
	var face := _face("threshold")
	floor_strip(face,true)
	for i in 5:
		var y := 394+i*30
		for j in 4:
			var x := -25+j*53-(i%2)*22
			var w := minf(51,150.-x)
			if w<=0: continue
			_plate(x,y,w,28,"29233c",Color("493044"))
			beam(Vector2(x+3,y+2),Vector2(x+w,y+1.6),1.13,"6d4541")
	_pipe(125,389,26,160,false)
	for y in [402,484,541]: _clamp(125,y,26)
	l(Vector2(148,391),Vector2(148,566),"7c4340",3.2)
	glow(Vector2(151,459),122,"ffa56b",.27)

func _hollow() -> void:
	# A pair of half-arches cut into the old basalt below the wheel.
	# Their slotted backs stay dark even at the edge of a cast of light.
	for bed: Vector3 in [Vector3(833,1514,196),Vector3(1254,1491,173),Vector3(1697,1433,239)]:
		var q := Vector2(bed.x,bed.y)
		var r0 := bed.z
		if q.y<1500: box(q.x-r0,q.y,2*r0,80,"0d1327")
		dot(q,r0,"0d1428")
		for i in range(-8,9):
			var x := i*r0*.11
			var y := q.y-sqrt(r0*r0-x*x)+14.
			if y>=1500: continue
			box(q.x+x-4,y,9,1501-y,"182139")
			box(q.x+x-1,y,3,1501-y,"222840")
		for j in 4:
			draw_arc(q,r0-13+j*6,PI,TAU,82,[Color("1a2339"),Color("0d152b"),Color("1c2940"),Color("131e33")][j],6.2,true)
		for j in 20:
			var a := PI+j*PI*.05
			var dir := Vector2.from_angle(a)
			var mid := q+dir*r0
			l(mid-dir*6,mid+dir*6,NIGHT,2)
			if j%3==0: dot(mid,2.3,"684342")
	for i in 3:
		var origin := Vector2(88+22*cos(i),773+221*i)
		place(origin.x,origin.y,-.29)
		for j in 17:
			var point := Vector2(r(-29,8),r(-47,61))
			beam(point,point+Vector2(-29,29),r(.62,8),"29526843")
			l(point,point+Vector2(-21,19),"27435c61",r(.72,2.1))
		reset()
	for q: Vector2 in [Vector2(142,752),Vector2(140,1127),Vector2(144,1356),Vector2(564,1301)]:
		_vine(q,.92)

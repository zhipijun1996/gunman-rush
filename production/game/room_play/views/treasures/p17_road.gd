extends "../dawn/shore.gd"
## The west roof shares a whole curve with the road. Merge the faces so
## no seam, growth or reflected light can run along that buried edge.
var terrain := {}

func survey(doc: Dictionary,spill: Texture2D) -> void:
	g = doc
	halo = spill
	texture_repeat = TEXTURE_REPEAT_ENABLED
	rng.seed = 935
	for entity: Dictionary in doc.entities.values():
		if entity.definition_id != "terrain.polygon": continue
		var path := PackedVector2Array()
		for pair: Array in entity.properties.points: path.append(FixedWorldProvider.point(pair))
		terrain[entity.id] = path
	terrain.grass_bank = Geometry2D.merge_polygons(terrain.grass_bank,terrain.west_roof)[0]
	terrain.erase("west_roof")
	for path: PackedVector2Array in terrain.values():
		for i in path.size():
			var a := path[i-1]
			var b := path[i]
			if a.y!=b.y or b.x<=a.x or a.y<=0: continue
			receivers.append(Rect2(a,Vector2(b.x-a.x,1)))
			if a.y==168 or a.y==318: continue
			for j in range(6,int(b.x-a.x)-5,8):
				grass.append(Vector3(a.x+j+r(-2,2),a.y+1,r(3,9)))

func _draw() -> void:
	rng.seed = 651
	for key in terrain:
		var path: PackedVector2Array = terrain[key]
		var uv := PackedVector2Array()
		var drift := Vector2(93,215) if key=="east_roof" else Vector2.ZERO
		if key=="valley": drift=Vector2(-336,121)
		for v in path: uv.append((v+drift)/756.)
		draw_colored_polygon(path,Color.WHITE,uv,ART.basalt)
		for i in path.size():
			var a := path[i-1]
			var b := path[i]
			if a.y==b.y and (a.y==0 or a.y==725 or b.x>a.x): continue
			if a.x==b.x and a.x in [0.,1925.]: continue
			_facet(a,b)
	for pin: Vector2 in [Vector2(707,144),Vector2(1080,144),Vector2(1328,144),Vector2(1625,144)]:
		var neck := pin+Vector2(0,-13)
		l(neck,pin,DEEP,11)
		l(neck,pin,WET,6)
		l(neck+Vector2(2,0),pin+Vector2(2,0),"e3aa73",1.1)
		dot(neck,4,DEEP)
		dot(neck,2.1,GOLD)
		dot(pin,8.4,DEEP)
		dot(pin,6.7,"ad6846")
		ring(pin,5.8,"fac07b",1.15)
		dot(pin,3.7,TIDE)
		dot(pin,1.6,EDGE)
	for slab in receivers:
		var a := slab.position
		if a.y==168:
			_landing(a,slab.size.x)
		elif a.y==318:
			_span(a,slab.size.x)
		else:
			_sward(a,slab.size.x)
	for q in [Vector3(333,284,1.26),Vector3(396,284,.74),Vector3(747,284,.88),
			Vector3(12,586,1.52),Vector3(58,586,.78),Vector3(1160,600,1.07),Vector3(1319,462,.62),
			Vector3(1919,482,1.24),Vector3(1865,482,1.57),Vector3(1775,482,.91)]:
		tuft(Vector2(q.x,q.y),q.z)
	for q in [Vector3(295,51,.91),Vector3(634,43,.72),Vector3(1038,376,.78),
			Vector3(1541,380,.48),Vector3(1720,183,1.25),Vector3(351,488,.57),Vector3(24,493,.71),Vector3(1885,292,.97)]:
		_vine(Vector2(q.x,q.y),q.z)
	glow(Vector2(1031,341),135,"ffac74",.26)
	glow(Vector2(1373,458),95,"e89969",.23)

func _facet(a: Vector2,b: Vector2) -> void:
	var inward := (a-b).normalized().orthogonal()
	var length := a.distance_to(b)
	var count := ceili(length/94.)
	var hue := "2b6273" if inward.x>=-.2 else "468f87"
	if a.x>900 and a.x<1115 and a.y>318: hue = "aa635e"
	for j in count:
		var q := a.lerp(b,(j-.24*sin(j*TAU/count))/count)
		var v := a.lerp(b,(j+1.-.24*sin((j+1.)*TAU/count))/count)
		var depth: float = minf(length/count*.46,r(6,27))
		var hip := q.lerp(v,r(.34,.86))+inward*depth
		var shoulder := q.lerp(v,.15)+inward*depth*.56
		draw_polygon([q,v,hip,shoulder],[fade(hue,.64),fade(hue,.19),fade(hue,0),fade(hue,.31)])
		slash(q,v,1.22,fade(hue,.74))
		for i in 4:
			var u: Vector2 = q.lerp(v,r(.06,.72))
			slash(u,u.lerp(v,r(.32,.85))+inward*r(.5,depth*.49),r(.6,2.5),pick([fade(hue,.6),"312e5379","20647a6f"]))

func _landing(a: Vector2,width: float) -> void:
	for s in [-1,1]:
		var pin := Vector2(475+s*95,28)
		var heel := Vector2(475+s*72,a.y)
		l(pin,heel,"523b52",2.4)
		l(pin+Vector2.RIGHT,heel+Vector2.RIGHT,EDGE,.79)
		var brace := Vector2(pin.x+s*101,47)
		l(pin,brace,DEEP,10)
		l(pin,brace,WET,6)
		l(pin,brace,"ad6f50",2.4)
		l(pin+Vector2.UP,brace+Vector2.UP,EDGE,.9)
		for u in [.47,.96]:
			var q := pin.lerp(brace,u)
			dot(q,5,DEEP)
			dot(q,3,GOLD)
			dot(q+Vector2.UP,1.66,EDGE)
		wheel(pin,11)
		wheel(heel+Vector2(0,8),9)
	for s in [-1,1]:
		var q := Vector2(a.x+width*.5,a.y+24)
		var b := q+Vector2(71*s,-9)
		l(q,b,DEEP,5)
		l(q,b,"c97951",1.5)
	_bridge(Rect2(a,Vector2(width,13)))
	wheel(a+Vector2(width*.5,15),12)

# The leanest grass grows on the patrol floor, without the tall heads
# around the two caches. Keep a continuous, narrow line at the sole.
func _sward(a: Vector2,width: float) -> void:
	var b := a+Vector2(width,0)
	for i in range(2,int(width)-2,2):
		var q := a+Vector2(i,0)
		var d: float = r(9,27)+6*sin(i*.042)
		beam(q,q+Vector2(-minf(i,r(1,11)),d),r(1,5),pick([TIDE,TIDE,ROCK,WET]))
		beam(q,q+Vector2(-minf(i,r(1,9)),d*.5),r(1,4),pick(["247165","337d67","18505a"]))
	for i in range(19,int(width)-12,21):
		var x: float = a.x+i+r(-6,6)
		if a.y==654 or (a.y==586 and absf(x-132)<50) or (a.y==482 and x<1510): continue
		if sin(.038*x+.1*a.y)+sin(.13*x)>.33:
			tuft(Vector2(x,a.y),r(.18,.51))
	l(a+Vector2.DOWN*2,b+Vector2.DOWN*2,"f69582",4)
	l(a+Vector2.DOWN*.75,b+Vector2.DOWN*.75,"fff4be",1.8)
	for i in range(2,int(width)-1,3):
		var q := a+Vector2(i+r(-1,1),0)
		beam(q+Vector2(0,r(1,4)),q+Vector2(-minf(i,r(-2,8)),r(5,13)),r(.8,2),pick(["ff8279","b35569","ffbc84","ffe89c"]))

func _span(a: Vector2,width: float) -> void:
	var right := width<300
	var dir := 1 if right else -1
	var lip := a+Vector2(0 if right else width,0)
	var foot := lip+Vector2(dir*38,62)
	var back := lip+Vector2(dir*(width-34),28)
	var root := lip+Vector2(dir*8,25)
	var path := PackedVector2Array([root,foot,back])
	line(path,DEEP,12)
	line(path,"235762",7)
	line(path,"c47554",2)
	for i in 4:
		var q := foot.lerp(back,i*.25)
		var e := Vector2(q.x+dir*24,a.y+24)
		l(q,e,DEEP,7)
		l(q,e,WET,3.1)
		l(q,e,"8b8e70",1.2)
		dot(q,5.3,DEEP)
		dot(q,3.2,GOLD)
		dot(q+Vector2.UP,1.55,EDGE)
	trestle(a,width)
	l(a+Vector2.DOWN,a+Vector2(width,1),"fff2ac",1.7)
	var lights := ceili(width/33.)
	for i in range(1,lights):
		var x := a.x+width*i/lights
		box(x-1.8,a.y,3.8,6,"61394b")
		box(x+.6,a.y,1.2,5,"ee9f62")
		box(x-1.45,a.y,1.5,2.3,"ffd785")
	for u in [8,width*.5,width-8]:
		var pin := a+Vector2(u,0)
		l(pin,pin+Vector2(0,31),DEEP,15)
		l(pin+Vector2(0,4),pin+Vector2(0,26),WET,10)
		l(pin+Vector2(3,4),pin+Vector2(3,25),"789078",1.3)
		box(pin.x-8,pin.y,16,5,GOLD)
		box(pin.x-8,pin.y,16,2,EDGE)
		for h in [8,25]:
			var stud := pin+Vector2(0,h)
			dot(stud,4.3,DEEP)
			dot(stud,2.6,GOLD)
			dot(stud+Vector2.UP,1.23,LIGHT)
	tuft(lip+Vector2(dir*(width-36),0),.68)

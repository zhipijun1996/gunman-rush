extends "res://rooms/plains/p06/visual/paint.gd"
## Continuous rock grain in world space. Resolve the outline first, so adjacent
## boxes don't grow seams, moss or misleading landing lights inside a wall.
var bounds: Rect2
var rock: Array[Rect2] = []
var timber: Array[Rect2] = []
var boards: Array[Rect2] = []
var shell: Array[PackedVector2Array]
var rims: Array = []
var grass: Array[Vector3] = []
var receivers: Array[Rect2] = []

func build(data: Dictionary, light: Texture2D) -> void:
	g = data
	halo = light
	texture_repeat = TEXTURE_REPEAT_ENABLED
	bounds = FixedWorldProvider.rect(data.bounds)
	if g.has("shortcut"): bounds = bounds.expand(Vector2(-640,0))
	shell = preload("../../terrain.gd").contours(data)
	for i in data.solids.size():
		var slab := FixedWorldProvider.rect(data.solids[i])
		rock.append(slab)
		if i in data.get("timber",[]): timber.append(slab)
	for raw in data.ledges:
		var board := FixedWorldProvider.rect(raw)
		# Some one-way records coincide with solid shoulders.
		if not rock.any(func(s): return s.encloses(board)):
			boards.append(board)
			receivers.append(board)
	rng.seed = 678
	for slab in rock:
		if not slab.intersects(bounds): continue
		for side in 4: _edges(slab,side)

func _edges(slab: Rect2, side: int) -> void:
	var horiz := side%2 == 0
	var axis := 0 if horiz else 1
	var normal := 1-axis
	var height := slab.position[normal] if side in [0,3] else slab.end[normal]
	var start := maxf(bounds.position[axis],slab.position[axis])
	var stop := minf(bounds.end[axis],slab.end[axis])
	if height<=bounds.position[normal] or height>=bounds.end[normal] or stop<=start: return
	var runs := [Vector2(start,stop)]
	var sample := height+(-.1 if side in [0,3] else .1)
	for other in rock:
		if sample < other.position[normal] or sample >= other.end[normal]: continue
		var lo := other.position[axis]
		var hi := other.end[axis]
		for i in range(runs.size()-1,-1,-1):
			var span: Vector2 = runs[i]
			if hi<=span.x or lo>=span.y: continue
			runs.remove_at(i)
			if lo>span.x: runs.append(Vector2(span.x,lo))
			if hi<span.y: runs.append(Vector2(hi,span.y))
	for run: Vector2 in runs:
		var a := Vector2(run.x,height) if horiz else Vector2(height,run.x)
		var b := Vector2(run.y,height) if horiz else Vector2(height,run.y)
		var inward := [Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.RIGHT][side] as Vector2
		if shell.any(func(shape): return Geometry2D.is_point_in_polygon(a.lerp(b,.5)-inward*.1,shape)): continue
		if slab in timber: continue
		rims.append([a,b,inward,slab.size[normal]])
		if side != 0: continue
		receivers.append(Rect2(a,Vector2(run.y-run.x,1)))
		if slab.size.y < 20: continue
		for x in range(7,int(run.y-run.x)-3,8):
			grass.append(Vector3(a.x+x+r(-2,2),a.y+1,r(5,13)))

func _basalt(outline: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for v in outline: uv.append(v/655.)
	draw_colored_polygon(outline,Color.WHITE,uv,ART.basalt)

func _draw() -> void:
	rng.seed = 3407
	for shape in shell: _basalt(shape)
	for slab in rock:
		var a := slab.position
		var b := slab.end
		_basalt([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
	for shape in shell:
		var winding := -1 if Geometry2D.is_polygon_clockwise(shape) else 1
		for i in shape.size():
			var a := shape[i-1]
			var b := shape[i]
			if not bounds.grow(5).intersects(Rect2(a,b-a).abs().grow(1)): continue
			var n := (a-b).normalized().orthogonal()*winding
			if rock.any(func(s): return s.has_point(a.lerp(b,.5)-n*.1)): continue
			_cut(a,b,n,17)
	for edge in rims:
		if edge[2] != Vector2.DOWN: _cut(edge[0],edge[1],edge[2],edge[3])
	for edge in rims:
		if edge[2] == Vector2.DOWN: _garden(edge[0],edge[1],edge[3])
	for slab in timber: _frame(slab)
	for board in boards: _bridge(board)
	for raw in g.get("devices",[]):
		if raw.id == "zone.environment": _intake(FixedWorldProvider.rect(raw.params.bounds))

func _cut(a: Vector2,b: Vector2,n: Vector2,h: float) -> void:
	var length := a.distance_to(b)
	if length < .5: return
	var along := (b-a)/length
	var bright := n.x<-.25
	var rim := WET if bright else "24415a"
	l(a+n,b+n,rim,2.2)
	for i in int(length*.16):
		var x: float = r(0,length)
		var q := a+x*along
		var v := a+along*clampf(x+r(-21,6),0,length)
		beam(q,v+n*r(3,minf(h,22)),r(.7,4.3),pick([rim,TIDE,ROCK]))
	if n.y<-.95 and length>76 and h>20:
		for i in int(length/145.)+1:
			if chance(.46): _vine(a.lerp(b,r(.15,.85)),r(.45,.87))

func _vine(a: Vector2,k: float) -> void:
	place(a.x,a.y,r(-.11,.13),k)
	sprite("props/meadow",Rect2(885,60,342,444),Rect2(-41,-7,61,79))
	reset()

func _garden(a: Vector2,b: Vector2,h: float) -> void:
	var w := b.x-a.x
	if h>16:
		for i in range(2,int(w)-2,2):
			var q := a+Vector2(i,0)
			var d := minf(h-1,r(11,32)+sin(i*.048)*6)
			beam(q,q+Vector2(-minf(i,r(1,11)),d),r(1,5),pick([TIDE,TIDE,ROCK,WET]))
			beam(q,q+Vector2(-minf(i,r(1,9)),d*.48),r(1,5),pick(["247165","337d67","18505a"]))
		for i in range(15,int(w)-10,36):
			var q := a+Vector2(i,0)
			if chance(.17) and h>54: _vine(q,r(.43,minf(1.26,h/80.)))
			var k: float = r(.22,.48)
			if i==15 and w>81: k=r(.59,.88)
			tuft(q,k)
	l(a+Vector2.DOWN*2,b+Vector2.DOWN*2,"f69582",4)
	l(a+Vector2.DOWN*.75,b+Vector2.DOWN*.75,"fff4be",1.8)
	for i in range(2,int(w)-1,3):
		var q := a+Vector2(i+r(-1,1),0)
		beam(q+Vector2(0,r(1,4)),q+Vector2(-minf(i,r(-2,8)),r(5,minf(h,13))),r(.8,2),pick(["ff8279","b35569","ffbc84","ffe89c"]))

func tuft(a: Vector2,k: float) -> void:
	var sz := Vector2(81,50)*k
	sprite("props/meadow",Rect2(648,545,584,372),Rect2(a-sz*Vector2(.62,.95),sz))
	glow(a-Vector2(sz.x*.22,sz.y*.5),sz.y*.9,"ff9a74",.28)

func _bridge(board: Rect2) -> void:
	var count := ceili(board.size.x/249.)
	var w := board.size.x/count
	for i in count:
		var a := board.position+Vector2(w*i,0)
		var h := board.size.y
		box(a.x,a.y,w,h,DEEP)
		sprite("crest",Rect2(39,880,1458,58),Rect2(a,Vector2(w,h)))
		l(a+Vector2(2,1),a+Vector2(w-2,1),LIGHT,1.5)
		for x in [5,w-5]:
			dot(a+Vector2(x,h*.54),minf(3,h*.36),DEEP)
			dot(a+Vector2(x,h*.54),1.5,EDGE)

func _intake(zone: Rect2) -> void:
	var origin := Vector2(zone.position.x,zone.end.y)
	place(origin.x,origin.y)
	var w := zone.size.x
	box(0,0,w,27,DEEP)
	for i in range(6,int(w)-5,10):
		box(i,4,5,17,TIDE)
		box(i,4,1.6,13,WET)
		box(i,0,6,3,EDGE)
		box(i,0,2,3,GOLD)
	box(0,22,w,3,GOLD)
	for x in [0,w-8]:
		box(x,0,8,27,TIDE)
		box(x,0,8,3,LIGHT)
		dot(Vector2(x+4,19),2,GOLD)
	reset()

func _frame(slab: Rect2) -> void:
	var w := slab.size.x
	var h := slab.size.y
	place(slab.position.x,slab.position.y)
	box(0,0,w,h,DEEP)
	if slab.size.y >= 96:
		# The existing hay shutter owns the stack, its lintel and shafts
		# of light. Only the cap and a few ears show above the bales.
		for a in [Vector2(17,0),Vector2(w-14,0)]: tuft(a,.84)
	else:
		sprite("props/meadow",Rect2(32,1044,1190,128),Rect2(0,0,w,h))
	l(Vector2(2,1),Vector2(w-2,1),EDGE,1.4)
	reset()

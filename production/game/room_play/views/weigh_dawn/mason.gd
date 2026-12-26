extends "../dawn/shore.gd"
## The shell closes behind the cut edge on the left. Work from the union
## of the actual stone shapes so the steps, spurs and vault merge cleanly.
var thorns: Array[Dictionary] = []
var ears: Array[Vector3] = []
var cuts: Array = []

func build(data: Dictionary, light: Texture2D) -> void:
	g = data
	halo = light
	texture_repeat = TEXTURE_REPEAT_ENABLED
	bounds = FixedWorldProvider.rect(data.bounds).grow_individual(92,28,42,24)
	for row: Dictionary in g.entities.values():
		var prop: Dictionary = row.properties
		match row.definition_id:
			"hazard.spikes":
				thorns.append(prop)
			"terrain.polygon":
				var poly := PackedVector2Array()
				for v in prop.points: poly.append(pt(v))
				_add_body(poly)
			"platform.timber":
				boards.append(FixedWorldProvider.rect(prop.rect))
	_add_body([Vector2(-92,-28),Vector2(0,-28),Vector2(0,3024),Vector2(-92,3024)])
	rng.seed = 1078
	for shape in shell:
		var side := -1 if Geometry2D.is_polygon_clockwise(shape) else 1
		for i in shape.size():
			var a := shape[i-1]
			var b := shape[i]
			if not Rect2(-5,-4,1410,3008).intersects(Rect2(a,b-a).abs().grow(.1)): continue
			var n := (a-b).normalized().orthogonal()*side
			if n.y < .999 or minf(a.x,b.x)<-5 or a.y<=.1 or a.y>2999 or a.y in [1620.,1670.]:
				cuts.append([a,b,n])
				continue
			var top := Rect2(minf(a.x,b.x),a.y,absf(b.x-a.x),1)
			receivers.append(top)
			for j in range(4,int(top.size.x)-1,7):
				var x: float = top.position.x+j+r(-1.5,1.5)
				grass.append(Vector3(x,a.y+1,r(5,11)*(.84+.24*sin(x*.08))))
	receivers.append_array(boards)
	for knot in [[15,1980,.49],[109,1980,.58],[834,2018,1.1],[890,2018,.42],[1118,2018,.76],
			[1262,2018,1.26],[1325,2018,.4],[428,2200,.68],[469,2200,.38],[688,2345,.46],
			[43,2400,1.04],[99,2400,.55],[244,2530,.58],[56,2660,.77],[281,2660,.42],
			[396,2660,.94],[600,2660,.42],[733,2660,1.04],[1100,2945,1.16],
			[62,1320,1.21],[211,1320,.58],[337,1440,.66],[481,1440,.51],[707,1110,1.14],
			[779,1110,.61],[903,990,.42],[1082,990,1.24],[1139,990,.55],[691,675,.59],
			[778,675,1.13],[468,553,.76],[213,317,1.05],[419,188,.78]]:
		ears.append(Vector3(knot[0],knot[1],knot[2]))

func _add_body(poly: PackedVector2Array) -> void:
	var idx := 0
	while idx<shell.size():
		var joined := Geometry2D.merge_polygons(poly,shell[idx])
		if joined.size()!=1:
			idx += 1
			continue
		shell.remove_at(idx)
		poly = joined[0]
		idx = 0
	shell.append(poly)

func _basalt(outline: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for v in outline: uv.append(Vector2(v.x-.195*v.y,v.y+.145*v.x)/836.)
	draw_colored_polygon(outline,Color("eefaff"),uv,ART.basalt)

func _draw() -> void:
	rng.seed = 191140
	_cantilever()
	for shape in shell: _basalt(shape)
	for cut in cuts: _edge(cut[0],cut[1],cut[2])
	_jamb()
	for slab in receivers:
		if slab.size.y>1: continue
		var a := slab.position
		_lawn(a,a+Vector2(slab.size.x,0))
	for tuft_at in ears:
		tuft(Vector2(tuft_at.x,tuft_at.y),tuft_at.z*.65)
	for drops in [[858,2018,.8],[1121,2018,1.19],[1210,2018,.56],
			[438,2200,.68],[454,2200,.98],[51,2400,.9],[274,2660,.58],
			[400,2660,1.12],[722,2660,1.25],[1117,2945,.57],[66,1320,.93],[96,1320,.56],
			[493,1440,.59],[695,1110,.69],[807,1110,1.27],[1081,990,.94],[744,675,.78],
			[766,675,1.14],[220,317,.92],[405,188,.73]]:
		_vine(Vector2(drops[0],drops[1]),drops[2])
	for board in boards: _shelf(board)
	for strip in thorns: _forge(FixedWorldProvider.rect(strip.bounds),strip.facing)

func _edge(a: Vector2,b: Vector2,n: Vector2) -> void:
	if a.y == b.y and a.y in [0.,3000.]: return
	if a.x == b.x and a.x >= 1399: return
	var length := a.distance_to(b)
	if length < 2: return
	var along := (b-a)/length
	var light: float = clampf(n.dot((a.lerp(b,.5)-Vector2(576,-100)).normalized()),0.,1.)
	var rim: Color = mix("1b3247","398288",.18+light*.48)
	l(a,b,"10152c",3.1)
	l(a+n,b+n,rim,1.65)
	var flip := -1. if along.y<0 else 1.
	for i in int(length*.21):
		var t: float = r(0,length)
		var q := a+along*t
		var tail := a+along*clampf(t+r(3,23)*flip,0,length)
		beam(q,tail+n*r(2,17),r(.9,4.7),pick(["101427d0","1e4155ab","1a3445ac",rim]))
		if chance(.26):
			beam(q,tail-n*r(1,5),r(.7,2.7),pick(["112b40","21575c","133d49"]))
		if chance(.17): l(q,q.lerp(tail,.32),mix(rim,"79ac98",r(.23,.6)),1.1)

func _jamb() -> void:
	# A continuous battered arris survives when the atlas crops the
	# section outside x=0. No daylight behind the west prize or steps.
	for span in [[700,1320],[1780,1980],[2100,2400],[2500,2660]]:
		var y: float = span[0]
		while y<span[1]:
			var h := minf(span[1]-y,r(44.,94.))
			var a := Vector2(0,y)
			var b := a+Vector2(0,h)
			p([a+Vector2(-2,-1),a+Vector2(5,0),b+Vector2(4,1),b+Vector2(-2,2)],"102134")
			beam(a+Vector2(4,2),b+Vector2(5,-1),2,"215264")
			beam(a+Vector2(-5,0),a+Vector2(-23,minf(36,h)),6,"22344c")
			if h>41:
				l(a+Vector2(-27,0),a+Vector2(3,0),"0e1829",3)
				l(a+Vector2(-2,3),a+Vector2(3,1),"759887",1.2)
			y += h

func _lawn(a: Vector2,b: Vector2) -> void:
	var w := b.x-a.x
	var cap := 22. if a.y in [2330.,2530.] else 37.
	var down := Vector2(0,cap)
	draw_polygon([a,b,b+down,a+down],[Color("091625"),Color("091625"),Color("08142500"),Color("08142500")])
	for i in range(2,int(w)-2,2):
		var q := a+Vector2(i,0)
		var d: float = minf(cap,r(15,34)+6*sin(i*.083))
		var v := Vector2(-minf(i,r(1,12)),d)
		beam(q,q+v,r(1.1,4.5),pick(["15334b","103d49","17223b","1d5763"]))
		beam(q,q+v*.62,r(1.2,4.2),pick(["206e6b","2f7166","15525b"]))
		if chance(.41): slash(q+v*.14,q+v*.78,r(.56,1.6),pick(["668473","428580","19415b"]))
	l(a+Vector2(0,3),b+Vector2(0,3),"ec7e78",5.5)
	l(a+Vector2(0,1),b+Vector2(0,1),"fff4ba",2.1)
	for i in range(2,int(w)-1,3):
		var q := a+Vector2(i+r(-1,1),0)
		var toe := q+Vector2(-minf(i,r(-1,9)),r(5,14))
		beam(q+Vector2(0,r(1,4)),toe,r(.8,2),pick(["ff8570","b95868","ffbb87","ffeba6"]))
		if chance(.4): l(q,q+Vector2(-1,4),"fff6bf",.97)

func _shelf(board: Rect2) -> void:
	var w := board.size.x
	var h := board.size.y
	place(board.position.x,board.position.y)
	# Open joints on a thin dark strap contrast with continuous turf.
	box(0,2,w,h-2,"132336")
	var count := roundi(w/24.)
	var step := w/count
	for i in count:
		var x := i*step
		var a := Vector2(x+1,0)
		var b := a+Vector2(step-2,0)
		var d := Vector2(0,h*.6)
		draw_polygon([a,b,b+d,a+d],[Color("ffe5a4"),Color("fff9d2"),Color("aa6855"),Color("846054")])
		l(a,b,"fff2ba",1.7)
		beam(a+d*.66,b+d*.39,1.26,"d58453")
		l(a+d+Vector2(2,1),b+d+Vector2(-3,1),"516073",1.3)
		if i%2==0: dot(a+Vector2(4,4),1.25,"69443a")
	for x in [6,w-6]:
		box(x-6,0,12,h,"182238")
		box(x-4,0,8,h-1,"41606b")
		box(x-4,0,8,2,"ffe29e")
		dot(Vector2(x,6),3.6,DEEP)
		dot(Vector2(x,5.6),2.3,"e39962")
		dot(Vector2(x-.4,5),1.25,"fff4ba")
	reset()

func _cantilever() -> void:
	# The entire fork slopes down to the visible pivot, clear of the
	# next standing edge and of the nearest hook.
	for pair in [[581,826,739,725,21],[611,804,671,735,13],[627,798,767,742,13]]:
		var a := Vector2(pair[0],pair[1])
		var b := Vector2(pair[2],pair[3])
		var w: float = pair[4]
		l(a,b,"243344",w)
		l(a,b,"405461",w-5)
		var n := (b-a).normalized().orthogonal()
		l(a+n*(w*.39),b+n*(w*.39),"978265",1.75)
		l(a-n*(w*.25),b-n*(w*.25),"172637",3)
		for j in range(2,int(a.distance_to(b)),14):
			var q := a+a.direction_to(b)*j
			beam(q+n*w*.28,q-n*w*.26+r(-3,4)*(b-a).normalized(),2,"7183835e")
	for at in [Vector2(617,802),Vector2(659,780)]:
		dot(at,7.5,"1c293e")
		dot(at,5,"87624c")
		dot(at-Vector2(1,1),3,"cca570")
		dot(at-Vector2(1,2),1.65,"fed897")

func _forge(bed: Rect2, facing: String) -> void:
	var side: int = {"up":PlatformThornDefinition.Face.TOP,"down":PlatformThornDefinition.Face.BOTTOM,
		"left":PlatformThornDefinition.Face.LEFT,"right":PlatformThornDefinition.Face.RIGHT}[facing]
	var skin := TerrainMaterialRegistry.texture(TerrainMaterialRegistry.spike_atlas(g.root.properties.terrain_material))
	UnderworldHazardTiles.draw_band(self,bed,side,bed.grow(9),skin)
	var basis := UnderworldHazardTiles._axes(side)
	basis.origin = UnderworldHazardTiles._origin(bed,side)
	draw_set_transform_matrix(basis)
	var dimensions := (basis.basis_xform_inv(bed.size)).abs()
	var h := dimensions.y
	var w := dimensions.x
	box(0,0,w,12,"21182c")
	box(0,0,w,3,"ef6046")
	box(0,4,w,2,"633141")
	var count := roundi(w/23)
	var step := w/count
	for j in count:
		var x := (j+.5)*step
		var tip := Vector2(x+r(-2,2),-h*(1. if j%3!=1 else .92)+.4)
		var a := Vector2(x-step*.48,0)
		var b := Vector2(x+step*.48,0)
		var ridge := Vector2(x-step*.06,-4)
		var knee := Vector2(x-step*.32,-h*.31)
		var hip := Vector2(x+step*.36,-h*.24)
		p([a,knee,tip,hip,b],"471933")
		p([a,knee,tip,ridge],"b2363e")
		p([ridge,tip,hip,b],"612039")
		p([tip,knee,knee.lerp(ridge,.63)],"fe7248")
		p([ridge,knee.lerp(tip,.33),a.lerp(ridge,.39)],"ec503d")
		l(tip,knee,"ffad66",1.5)
		beam(tip,tip.lerp(ridge,.74),1.25,"ffdfa2")
		l(tip,hip,"80233c",1.6)
		beam(hip,tip,r(1.9,3.4),"dc4440")
		l(a,b,"ad3439",2)
		if j%2==0:
			box(x-4,3,8,10,"452039")
			box(x-3,3,6,8,"943a3c")
			dot(Vector2(x,6),1.6,"ffa061")
	reset()

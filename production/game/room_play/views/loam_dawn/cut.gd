extends "../dawn/shore.gd"
## Merge the abutting pieces of each bank before lighting their edge. The
## creel has its own material but its polygon belongs to the same document.
const Marks := preload("../causeway_dawn/strokes.gd")
var marks := Marks.new()

func build(data: Dictionary, light: Texture2D) -> void:
	bounds = FixedWorldProvider.rect(data.bounds)
	halo = light
	texture_repeat = TEXTURE_REPEAT_ENABLED
	for item: Dictionary in data.entities.values():
		if item.definition_id!="terrain.polygon" or item.id=="basket": continue
		var strip := PackedVector2Array()
		for q: Array in item.properties.points:
			strip.append(FixedWorldProvider.point(q))
		for i in range(shell.size()-1,-1,-1):
			var union := Geometry2D.merge_polygons(shell[i],strip)
			if union.size()!=1: continue
			strip = union[0]
			shell.remove_at(i)
		shell.append(strip)
	for shape in shell:
		if Geometry2D.is_polygon_clockwise(shape): shape.reverse()
		for j in shape.size():
			var a := shape[j-1]
			var b := shape[j]
			if not bounds.grow(2).intersects(Rect2(a,b-a).abs().grow(1)): continue
			if a.y==b.y and a.x<b.x:
				receivers.append(Rect2(a,Vector2(b.x-a.x,1.)))
			else:
				rims.append([a,b,(a-b).normalized().orthogonal()])

func _draw() -> void:
	rng.seed = 126
	for shape in shell:
		_basalt(shape)
	_strata()
	for edge in rims:
		_cut(edge[0],edge[1],edge[2],19.)
	marks.finish(self)
	for slab in receivers:
		_garden(slab.position,slab.position+slab.size*Vector2.RIGHT,39.)
	marks.finish(self)
	_tendrils()

func _basalt(outline: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	var tint := PackedColorArray()
	for v in outline:
		uv.append(Vector2(v.x-v.y*.14,v.y+v.x*.08)/823.)
		tint.append(Color("eef6ff").lerp(Color("d1d2ff"),smoothstep(1050.,2120.,v.y)))
	draw_polygon(outline,tint,uv,ART.basalt)

func _cut(a: Vector2,b: Vector2,n: Vector2,h: float) -> void:
	var length := a.distance_to(b)
	var along := (b-a)/length
	var rim := Color("286173") if n.x<-.2 else Color("273953")
	var bright := Color("5aa896") if n.x<-.2 else Color("416679")
	var depth := smoothstep(1100.,2090.,a.y)
	rim = rim.lerp(Color("4f486f"),depth*.67)
	bright = bright.lerp(Color("8578a6"),depth*.62)
	marks.mark([a,b,b+n*2,a+n*2],rim)
	for i in int(length*.29):
		var x: float = r(2.,length-2)
		var at := a+x*along
		var root := a+along*clampf(x+r(-19,7),0.,length)
		var color: Color = pick([rim,Color("113548"),Color("172539"),Color(rim,.55)])
		var tip: Vector2 = root+n*r(6,h)
		marks.mark([at,at+along*r(.4,4.5),tip],color)
		if i%7==0:
			marks.mark([at,at+along*r(1.4,4),tip.lerp(at,.57)],Color(bright,.7))
		if n.y<-.4 and i%4==0:
			marks.mark([at,at+along*4,at+Vector2(r(-6,5),r(1,8))],rim)

func _garden(a: Vector2,b: Vector2,h: float) -> void:
	var width := b.x-a.x
	var depth := smoothstep(942.,2110.,a.y)
	var teal := Color("147368").lerp(Color("514b7e"),depth)
	var wet := Color("2c907b").lerp(Color("657db1"),depth)
	var dark := Color("123749").lerp(Color("303051"),depth)
	var petal := Color("ff9279").lerp(Color("e993ac"),depth)
	var gold := Color("fff6b9").lerp(Color("ffedc5"),depth)
	marks.mark([a,b,b+Vector2.DOWN*8,a+Vector2.DOWN*8],dark)
	for i in range(2,int(width)-2,2):
		var q := a+Vector2(i,0)
		var d := minf(h-1,r(10,30)+6*sin(i*.1+.033*a.y))
		var tip := q+Vector2(-minf(i,r(2,13)),d)
		var shade: Color = pick([dark,teal,dark,Color("2f3852"),wet])
		marks.mark([q-Vector2(2,0),q+Vector2(3,0),tip],shade)
		marks.mark([q-Vector2(3,0),q+Vector2(1,0),tip.lerp(q,.47)],wet if i%6 else teal)
	marks.mark([a,b,b+Vector2.DOWN*4,a+Vector2.DOWN*4],petal)
	marks.mark([a,b,b+Vector2.DOWN*1.85,a+Vector2.DOWN*1.85],gold)
	for i in range(1,int(width)-2,3):
		var at := a+Vector2(i,r(1,4))
		var tip := at+Vector2(-minf(i,r(-2,7)),r(3,9))
		marks.mark([at,at+Vector2(2.4,0),tip],pick([petal,Color("d96c75"),Color("ffbc84"),gold]))

func _strata() -> void:
	# Long dark, shale-filled faults near the margins of the cut. Their
	# oblique incidence breaks up the continuous blue grain beneath them.
	var ink := Color("070e25cd")
	var clear := Color(ink,0.)
	draw_polygon([Vector2(0,970),Vector2(273,970),Vector2(273,2150),Vector2(0,2150)],
		[ink,clear,clear,ink])
	draw_polygon([Vector2(1150,612),Vector2(1750,612),Vector2(1750,2150),Vector2(1150,2150)],
		[clear,Color(ink,.53),ink,clear])
	draw_polygon([Vector2(226,1500),Vector2(625,1700),Vector2(625,2150),Vector2(226,2150)],
		[clear,clear,Color(ink,.31),ink])
	for crack: Vector3 in [Vector3(160,847,.56),Vector3(197,983,.94),
			Vector3(233,1274,.71),Vector3(413,1557,.55),Vector3(551,1654,.98),
			Vector3(607,1900,1.14),Vector3(1298,546,.7),Vector3(1587,567,1.14),
			Vector3(1410,886,.99),Vector3(1508,1175,1.23),Vector3(1344,1447,.81),
			Vector3(1386,1785,1.1),Vector3(1593,1880,1.33),Vector3(1680,14,.86)]:
		var a := Vector2(crack.x,crack.y)
		for j in 7:
			var b := a+Vector2(r(-37,5),r(17,43))*crack.z
			marks.mark([a-Vector2(9,-3),a+Vector2(21,12),b],Color("33567543"))
			marks.mark([a-Vector2(30,-7),a+Vector2(5,0),b],Color("090b1e76"))
			marks.mark([a,a+Vector2(7,1),b],Color("080d20c8"))
			for k in 6:
				var spot := a.lerp(b,r(.06,.97))
				var tip := spot+Vector2(r(6,25),r(-13.,5))
				marks.mark([spot,spot+Vector2(1,r(1.,4.)),tip],Color("33517258"))
			a = b
	marks.finish(self)

func _tendrils() -> void:
	for sprig: Vector3 in [Vector3(28,549,.47),Vector3(134,548,.71),Vector3(192,468,.56),
			Vector3(255,282,1.1),Vector3(402,87,.77),Vector3(1437,222,.64),
			Vector3(1473,222,.43),Vector3(1634,223,1.13),Vector3(1700,222,.65),
			Vector3(244,776,.76),Vector3(483,758,.47),Vector3(590,787,.64),
			Vector3(858,753,.63),Vector3(1038,643,.67),Vector3(1195,567,.74),
			Vector3(1273,451,.89),Vector3(1544,449,.66),Vector3(1618,446,1.2),
			Vector3(329,1095,.56),Vector3(1087,1095,.73),Vector3(315,1297,.72),
			Vector3(515,1294,.81),Vector3(876,1292,.52),Vector3(1104,1298,.63),
			Vector3(429,1487,.68),Vector3(638,1488,.62),Vector3(905,1490,.4)]:
		_vine(Vector2(sprig.x,sprig.y),sprig.z)
	for stand: Vector3 in [Vector3(11,768,.62),Vector3(269,768,.45),Vector3(462,750,.72),
			Vector3(964,744,.64),Vector3(1067,633,.43),Vector3(1174,536,.55),
			Vector3(1389,443,.57),Vector3(1667,443,.57),Vector3(292,1090,.73),
			Vector3(1144,1090,.56),Vector3(402,1288,.49),Vector3(999,1288,.4),
			Vector3(310,1482,.86),Vector3(605,1482,.58),Vector3(1104,1674,.52)]:
		tuft(Vector2(stand.x,stand.y),stand.z)

func _vine(a: Vector2,k: float) -> void:
	place(a.x,a.y,r(-.36,.16),k)
	sprite("props/meadow",Rect2(885,60,342,444),Rect2(-41,-7,61,79),
			Color.WHITE.lerp(Color("adbbeb"),smoothstep(800.,1500.,a.y)))
	reset()

func tuft(a: Vector2,k: float) -> void:
	draw_set_transform(a,0,Vector2(-1,1)*k)
	sprite("props/meadow",Rect2(648,545,584,372),Rect2(-50,-47,81,50),
			Color.WHITE.lerp(Color("a2b7e1"),smoothstep(800.,1600.,a.y)))
	reset()

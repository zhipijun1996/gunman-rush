extends RefCounted
## The little seed heads on the steps still indicate which way the bed lies.
## Roots sit on the far lip. Only the free length gives way in the downdraft.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const INK := Color("16263a")
const BRASS := Color("ed9959")
const GLINT := Color("ffeaa7")
const LEFT := [2158,2038,1560,1000,808,445,330]
# Position along the board and tallest culm in each clump. Keep the flower at
# x316 in the clear, and leave breaks in the silhouette at the landing sites.
const BEDS := {
	2158: [Vector2(.10,10),Vector2(.24,14),Vector2(.51,6),Vector2(.73,12),Vector2(.89,9)],
	2038: [Vector2(.14,9),Vector2(.29,12),Vector2(.63,7),Vector2(.85,13)],
	1800: [Vector2(.11,12),Vector2(.35,8),Vector2(.81,10)],
	1560: [Vector2(.13,11),Vector2(.26,8),Vector2(.65,10),Vector2(.85,14)],
	1240: [Vector2(.07,8),Vector2(.16,13),Vector2(.37,10),Vector2(.65,14),Vector2(.79,7)],
	1000: [Vector2(.38,7),Vector2(.61,11),Vector2(.78,14),Vector2(.92,8)],
	808: [Vector2(.07,9),Vector2(.52,8),Vector2(.65,12),Vector2(.84,9),Vector2(.93,14)],
	565: [Vector2(.36,9),Vector2(.59,13),Vector2(.70,10),Vector2(.88,6)],
	445: [Vector2(.10,12),Vector2(.26,8),Vector2(.62,7),Vector2(.75,12),Vector2(.90,10)],
	330: [Vector2(.12,8),Vector2(.28,12),Vector2(.50,9),Vector2(.88,7)],
	974: [Vector2(.51,8),Vector2(.69,13),Vector2(.86,7)]
}
const TWINS := [Vector2(272,1440),Vector2(266,808),Vector2(340,1000),Vector2(273,565)]

static func paint(canvas: Node2D, t: float, ledges: Array, field: Rect2, hero: Node2D = null) -> void:
	var feet := hero.position + Vector2(0,18) if is_instance_valid(hero) else Vector2.INF
	var clip := field.grow(32)
	for slab in ledges:
		var y := int(slab[1])
		if not clip.intersects(Rect2(slab[0],y,slab[2],slab[3])): continue
		var side := -1. if y in LEFT else 1.
		for bed: Vector2 in BEDS.get(y,[]):
			var root := Vector2(slab[0]+slab[2]*bed.x,y)
			if clip.has_point(root): _tuft(canvas,root,bed.y,side,feet,t)
	for root: Vector2 in TWINS:
		if not clip.has_point(root): continue
		for side in [-1.,1.]:
			_tuft(canvas,root+Vector2(4*side,0),21. if side<0 else 17.,side,feet,t)
	_chimes(canvas,t,field)

static func _tuft(c: Node2D, p: Vector2, height: float, side: float, feet: Vector2, t: float) -> void:
	var gust := Wind.field(p.x,p.y,t)
	var step := (1.-smoothstep(6,20,absf(p.y-feet.y)))*(1.-smoothstep(6,29,absf(p.x-feet.x)))
	var h := height*(1.-.77*step)
	var lean := side*(.65+.11*sin(p.x)+step*1.3)-.36*(gust-.35)
	var reach := Vector2(lean,-1.+.24*gust)*h
	var base := p+Vector2(side*.6,0)
	# Cool folded leaves under the silks catch the same wave as the far grass.
	var bend := base+Vector2(reach.x*.43,h*-.44)
	var tip := bend+Vector2(side*h*.69,h*(-.24+.34*gust))
	c.draw_line(base,bend,Color("275659"),1.69,true)
	c.draw_polygon([bend-Vector2(0,1.14),tip,bend+Vector2(0,1.07)],
		[Color("438475"),Color("94c09b"),Color("194655")])
	c.draw_line(bend-Vector2(0,.73),tip,Color("99b998"),.63,true)
	c.draw_polyline([p,p+Vector2(-side*1.7,-h*.31),p+Vector2(-side*h*.58,-h*.43)],Color("397269"),1.21,true)
	if height>=10:
		_seed(c,p+Vector2(-side*4,0),reach*Vector2(.46,.72),side,.83,gust)
	if height>=12 and height<16:
		_seed(c,p+Vector2(side*6,0),reach*Vector2(.8,.5),side,.67,gust)
	_seed(c,p,reach,side,1.,gust)

static func _seed(c: Node2D, p: Vector2, reach: Vector2, side: float, weight: float, gust: float) -> void:
	var neck := p+reach*Vector2(.26,.62)
	var tip := p+reach
	var normal := (tip-neck).normalized().orthogonal()*side
	var light := Color("fff3cd").lerp(Color("fffef0"),gust)
	var w := minf(2.7,-reach.y*.105+.84)*weight
	c.draw_polyline([p,neck,tip],Color("264d52"),1.5*weight,true)
	c.draw_line(p,neck,Color("96a565"),.79*weight,true)
	var crest := neck.lerp(tip,.46)
	c.draw_line(neck,tip,Color("815050"),w*1.95,true)
	c.draw_line(neck,tip+normal*w*.17,Color("ffc197"),w*1.45,true)
	c.draw_line(neck+normal*w*.28,tip+normal*w*.37,light,w,true)
	# Shorter, turned grains break the outline. A fine whisker extends the arc.
	c.draw_line(crest-normal*w*.38,tip+(tip-neck)*.18,light,w*.71,true)
	var silk := smoothstep(5.,9.,-reach.y)
	if silk>0:
		c.draw_line(neck,crest+normal*w*1.21,Color(Color("ffe0a8"),silk),w*.63,true)
		c.draw_line(crest,tip+Vector2(side*w*1.64,-.16*w),Color(Color("fffbe1"),.79*silk),.81,true)

static func _chimes(c: Node2D, t: float, field: Rect2) -> void:
	if field.intersects(Rect2(676,2323,80,73)):
		# The three clasps bite into the bottom of the spine.
		for j in 3:
			var pin := Vector2(696+21*j,2329)
			c.draw_line(pin-Vector2(4,1),pin+Vector2(4,-1),INK,5,true)
			c.draw_line(pin-Vector2(3,1),pin+Vector2(2,-1),BRASS,1.4,true)
			_pendant(c,pin,[15.,37.,19.][j],1. if j==1 else .77,t)
	if field.intersects(Rect2(930,1395,90,80)):
		# Bent canes keep the mouths clear of the turf at the east landing.
		var foot := Vector2(1006,1467)
		for j in 3:
			var pin := Vector2(948+21*j,[1428,1406,1420][j])
			var stem := PackedVector2Array()
			for i in 11:
				var u := i*.1
				stem.append(foot.bezier_interpolate(foot+Vector2(-j*3,-31),pin+Vector2(10,-19),pin,u))
			c.draw_polyline(stem,INK,2.9,true)
			c.draw_polyline(stem,Color("ae7043"),1.36,true)
			c.draw_polyline(stem.slice(6,10),GLINT,.81,true)
			_pendant(c,pin,[21.,22.,24.][j],1. if j==1 else .77,t)
		for y in [-10,-6]:
			c.draw_line(foot+Vector2(-6,y),foot+Vector2(1,y-1),INK,3,true)
			c.draw_line(foot+Vector2(-6,y),foot+Vector2(1,y-1),BRASS,1.7,true)

static func _pendant(c: Node2D, pin: Vector2, length: float, k: float, t: float) -> void:
	var gust := Wind.field(pin.x,pin.y,t-length*.006)
	var sway := .23*gust+.065*sin(t*3.4+pin.y)
	var eye := pin+Vector2.DOWN.rotated(sway)*(length-7*k)
	var clapper := Vector2(-1.1*sin(t*4.7+pin.x)-gust,10)
	c.draw_line(pin,eye,INK,1.55,true)
	c.draw_set_transform(eye,sway,Vector2.ONE*k)
	c.draw_circle(Vector2.ZERO,2.6,INK,true,-1,true)
	c.draw_arc(Vector2.ZERO,1.8,1.1,5.6,14,BRASS,1.13,true)
	c.draw_set_transform(eye+Vector2.DOWN.rotated(sway)*7*k,sway,Vector2.ONE*k)
	c.draw_line(Vector2.ZERO,clapper,INK,2,true)
	c.draw_circle(clapper,2.9,INK,true,-1,true)
	c.draw_circle(clapper,2.1,BRASS,true,-1,true)
	c.draw_circle(clapper-Vector2(.6,.7),1.,GLINT,true,-1,true)
	# A narrow lit facet on the blue enamel and a rolled brass lip.
	var shade := Color("174058")
	var teal := Color("267f91")
	var rim := PackedVector2Array([Vector2(-9,6),Vector2(-6,1),Vector2(-5,-4),Vector2(-2,-6),
		Vector2(2,-6),Vector2(5,-4),Vector2(6,1),Vector2(9,6),Vector2(5,7),Vector2(-5,7)])
	c.draw_polygon(rim,[teal,teal,Color("61c4bf"),teal,shade,shade,INK,shade,shade,teal])
	rim.append(rim[0])
	c.draw_polyline(rim,INK,1.85,true)
	c.draw_line(Vector2(-4,-3),Vector2(-5.4,3),Color("77d9cc"),1.87,true)
	c.draw_line(Vector2(-4.4,-3),Vector2(-4.9,-1),Color("f5ffe0"),1.2,true)
	c.draw_line(Vector2(-5,-3),Vector2(5,-3),BRASS,1.12,true)
	c.draw_line(Vector2(-4,-3),Vector2(-1,-3),GLINT,1.24,true)
	c.draw_colored_polygon([Vector2(-2,0),Vector2(0,-2),Vector2(2,0),Vector2(0,2)],BRASS)
	c.draw_polyline([Vector2(-8,5),Vector2(-4,4.1),Vector2(4,4.1),Vector2(8,5)],BRASS,1.85,true)
	c.draw_line(Vector2(-7.5,4.6),Vector2(-2,4),GLINT,1.2,true)
	c.draw_line(Vector2(-6,6),Vector2(6,6),INK,1.35,true)
	c.draw_set_transform(Vector2.ZERO)

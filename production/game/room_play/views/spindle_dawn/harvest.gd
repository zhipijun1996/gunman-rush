extends "brass.gd"
## A carrier passes the heads in the meadow every two seconds. They stay
## with its pin up the windward side and leave it on a tangent for the hopper.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const Study = preload("../p09.gd")
# Raise the last shaft around its neighbour at the same pitch distance.
# This leaves the runner's hood clear of the teeth at the foundry threshold.
const AXLES := [Study.COGS[0],Study.COGS[1],Study.COGS[2],Vector2(1868,670)]
const TEETH := [19,16,12,10]
const Cog = preload("cog.gd")
const RELEASE := 9.85
const CONTACT := 10.+Sound.DROP-.12
var frame: Rect2:
	set(value):
		if frame==value: return
		frame = value
		queue_redraw()
var drive: WorldOrbitDrive
var gears: Array[Cog] = []
var phases: Array[float] = []

func mount() -> void:
	# At each contact the crest of one wheel faces the valley of its neighbour.
	for j in AXLES.size():
		var cog := Cog.new()
		cog.position = AXLES[j]
		cog.teeth = TEETH[j]
		cog.pitch = Study.RADII[j]
		var phase := 0.
		if j:
			var axis := (cog.position-gears[-1].position).angle()
			phase = PI+axis+((axis-phases[-1])*TEETH[j-1]-PI)/cog.teeth
		phases.append(phase)
		cog.z_index = -1
		add_child(cog)
		gears.append(cog)

func refresh() -> void:
	# Two teeth trains loop together. Keep the angular rates in the ratio
	# of tooth counts so the four castings remain meshed indefinitely.
	for j in gears.size():
		var dir := 1 if j%2 else -1
		gears[j].rotation = phases[j]+dir*drive.motion_clock*TAU*2./gears[j].teeth
	queue_redraw()

func _draw() -> void:
	var t := drive.motion_clock
	var origin := drive.position+HINGE
	var radius := drive.radius
	# Sun glides over the varnish. The highlight does not spin with the spar.
	# Both arcs occupy the upper sector, from -2.65 to -1.29 radians.
	var glint := Rect2(origin-Vector2.ONE*radius,Vector2(1.31,.56)*radius)
	if frame.intersects(glint.grow(8.)):
		arc(origin,radius+2.,-2.65,-1.29,"ffe9ab9b",2.)
		arc(origin,radius-29.,-2.18,-1.56,"fffbce99",1.6)
	for board in drive.carriers:
		var axis := board.position-drive.position
		var angle := axis.angle()
		var n := axis.normalized()
		var d := -n.orthogonal()
		var age := fposmod(Vector2.DOWN.angle_to(axis)*drive.period/TAU+1,drive.period)-1
		if age<CONTACT+.31: _ears(origin,radius,age,t)
		# A narrow streamer on the clew bends after the fixed canvas.
		var knot := origin+n*394+d*190
		if not frame.grow(64.).has_point(knot): continue
		var gust := Wind.field(knot.x,knot.y,t)
		var drift := Vector2.LEFT*(8+10*gust)+Vector2.DOWN*(5+3*sin(t*9+angle))
		var mid := knot-d*13+drift*.28
		var end := knot-d*29+drift
		p([knot,mid+n*4,end,mid-n*2],"c57655")
		l(knot,mid+n*2,"ffe7a4",1.15)
	for j in gears.size():
		var cog := gears[j]
		var at := cog.position
		var r := cog.pitch
		# Include the far edge of each halo and the entire tilting receiver.
		var hopper := j==0 and frame.grow(86.).has_point(Vector2(1521,391))
		if not hopper and not frame.grow(1.64*r+8.).has_point(at): continue
		var strike := t-Sound.DROP-j*Sound.PULSE
		var age := fposmod(strike,2.)
		var hit := 1.-smoothstep(.035,.36,age) if strike>=0 else 0.
		arc(at,r-9.,-2.92,-1.2,"fbd79e",1.7)
		arc(at,r-16.,.36,2.22,"e7b07b",1.5)
		if hit>0:
			glow(at,r*1.64,"ff9d46",hit*.52)
			arc(at,r-12.,0,TAU,fade(SUN,hit*.89),3.2)
			arc(at,r-9.,-2.72,-1.28,fade(MILK,hit),2.7)
		var cap := r*.19
		dot(at,cap,"434156")
		dot(at,cap-2.,mix("b37861",BRASS,hit))
		dot(at,cap*.61,mix("87505a",MILK,hit))
		dot(at-Vector2(2,3),cap*.26,mix("d29b6a",MILK,hit))
		if hit>0:
			glow(at,cap*2.2,SUN,hit)
		if hopper: _mouth(hit)

func _flight(origin: Vector2,r: float,age: float) -> Vector2:
	var bottom := origin+Vector2(0,r+8)
	if age<0:
		return Vector2(700,1170).bezier_interpolate(Vector2(790,1158),Vector2(1010,1132),bottom,clampf(1.+age,0,1))
	var v := Vector2.DOWN.rotated(minf(age,RELEASE)*TAU/drive.period)
	var at := origin+v*(r+8)
	if age<=RELEASE: return at
	return at.bezier_interpolate(Vector2(1292,196),Vector2(1480,233),Vector2(1521,391),
		clampf((age-RELEASE)/(CONTACT-RELEASE),0,1))

func _ears(origin: Vector2,r: float,age: float,t: float) -> void:
	for j in range(2,-1,-1):
		var u := age-.12-j*.085
		if u<-.99 or u>CONTACT: continue
		var q := _flight(origin,r,u)
		var n := (_flight(origin,r,u+.065)-_flight(origin,r,u-.065)).normalized()
		var flank: float = [0.,1.,-1.][j]
		var tip := q+n.orthogonal()*flank*(7.+1.6*cos(t*7.1+j))
		var size := (.97-j*.18)*smoothstep(-1.,-.65,u)
		if size<.03 or not frame.grow(36.).has_point(tip): continue
		place(tip.x,tip.y,n.angle()+.14*sin(8*t+j)-flank*.27,size)
		# A bent awn and paired grains, with a darker amber shell on the
		# underside so the ear keeps its outline against the bright sky.
		l(Vector2(-23,2),Vector2(18,-1),"894846",2.5)
		l(Vector2(-23,1),Vector2(18,-2),"ffdb70",1.35)
		for k in 3:
			var x := k*8
			for side: int in [-1,1]:
				var root := Vector2(x+2,0)
				var end := Vector2(x-10,side*(8-k))
				l(root,end,"a25742",6.-k)
				l(root,end-Vector2(0,.7),"ffa83b" if side>0 else "ffe489",3.9-k*.66)
				l(end,end+Vector2(-6,side*2),"f7ca63",1.1)
		l(Vector2(4,-1),Vector2(17,-1),"ffe588",2.4)
		l(Vector2(12,-1),Vector2(21,-1),"fff0a4",1.15)
	reset()

func _mouth(hit: float) -> void:
	# The first tooth drives a small spring-loaded receiver. Its lip dips
	# at the same instant the first head reaches the mouth.
	place(1521,391+5*hit,-.023*hit)
	shape([-69,-34,-38,-6,5,0,41,-16,64,-46,44,8,18,35,14,53,-8,57,-18,36,-44,17],"5e4859")
	shape([-57,-22,-22,0,3,5,16,39,0,48,-21,25],"b56c4e")
	shape([2,3,29,-7,58,-32,34,13,15,37],"885259")
	shape([-45,-9,-14,8,-4,23,-8,35],"e69554")
	shape([8,7,19,5,11,37],"d38551")
	var lip := [Vector2(-67,-35),Vector2(-38,-10),Vector2(-6,2),Vector2(22,-5),Vector2(45,-20),Vector2(65,-45)]
	line(lip,"644658",9.)
	line(lip,mix("e39156",SUN,hit),5.)
	line(lip,mix("ffc873",MILK,hit),2.)
	glow(Vector2(0,-2),72,SUN,.2+hit*.72)
	for i in 3:
		var y := 34+i*7
		box(-11,y,31,6,"494459")
		box(-10,y+1,29,1.8,"d68857")
	for q in [lip[0],lip[-1]]:
		dot(q,6,"66495a")
		dot(q,3.3,"ffd388")
	reset()

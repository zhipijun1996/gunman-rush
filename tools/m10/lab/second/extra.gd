extends Node2D
# A pollen porter has two feeding stations and one physical, one-way shell.
# This component knows nothing about replays, goal sensors, or input.
const Bell = preload("res://study/scenery_bell.gd")
const CROUCH := .52
const TRIP := 2.24
const SIP := 1.05
const RING := .60

class Shell extends WorldCarrierSurface:
	func _draw(): pass

class Recorder extends Node:
	func _physics_process(_delta):
		get_parent().observe()

var lab: Node
var hero: PlayerMotor
var shell := Shell.new()
var stations: Array[Vector2] = []
var bells: Array[Vector2] = []
var faces := []
var struck := {}
var flash := [0.,0.]
var state := "ready"
var station := 0
var dest := 0
var age := 0.
var clock := 0.
var riding := false
var journey := []
var draw_view := false
var boarded := -10.
var departed := -10.
var facing := -1

func setup(room,player,ctrl,_policy,novel):
	lab = room
	hero = player
	z_index = -4
	process_physics_priority = -110
	draw_view = room.get_meta("capture")
	station = int(novel.get("start",0))
	dest = station
	facing = 2*station-1
	for row in novel.docks:
		stations.append(Vector2(row[0],row[1]+6))
		bells.append(Vector2(row[2],row[3]))
		var face := StaticBody2D.new()
		face.position = bells.back()
		face.collision_layer = 8
		face.collision_mask = 0
		var hit := CollisionShape2D.new()
		hit.shape = RectangleShape2D.new()
		hit.shape.size = Vector2(30,34)
		face.add_child(hit)
		add_child(face)
		faces.append(face)
	shell.platform_size = Vector2(98,12)
	shell.one_way = true
	shell.controller = ctrl
	shell.position = stations[station]
	add_child(shell)
	var recorder := Recorder.new()
	recorder.process_physics_priority = 3800
	add_child(recorder)

func mechanism_shot(packet:Dictionary) -> bool:
	var side := faces.find(packet.get("collider"))
	var key := str(packet.get("packet_id",""))
	if side < 0 or key == "" or struck.has(key) or packet.get("source_faction") != "player": return false
	struck[key] = true
	ring(side,"shot",int(packet.shot_id))
	return true

# The same entry point can accept a drop once it reaches the flower.
func ring(side:int, source:String, receipt:int):
	flash[side] = RING
	var reason := state if state != "ready" else ("same" if side == station else "accepted")
	journey.append(["ring",side,source,receipt,reason])
	if reason != "accepted": return
	dest = side
	state = "crouch"
	age = 0.

func _physics_process(delta):
	clock += delta
	age += delta
	for i in 2: flash[i] = maxf(0,flash[i]-delta)
	match state:
		"crouch":
			if age > .14: facing = 2*dest-1
			if age >= CROUCH:
				state = "fly"
				journey.append(["takeoff",station,dest])
				age = 0.
		"fly":
			# Cruise between short, symmetric ramps.
			var p := minf(1.,age/TRIP)
			var r := .16
			var u := (p-r*.5)/(1.-r)
			if p<r: u = p*p/(2.*r*(1.-r))
			elif p>1.-r: u = 1.-(1.-p)*(1.-p)/(2.*r*(1.-r))
			shell.position = stations[station].lerp(stations[dest],u)
			if p >= 1.:
				state = "eat"
				station = dest
				age = 0.
				journey.append(["arrive",station])
		"eat":
			if age >= SIP:
				state = "ready"
				journey.append(["ready",station])
				age = 0.

func observe():
	var loaded := shell.carries_player()
	if loaded != riding:
		journey.append(["board" if loaded else "leave",state,shell.position.x])
		if loaded: boarded = clock
		else: departed = clock
		riding = loaded
	lab.set_meta("extra_trace",{"state":state,"from":station,"to":dest,"x":shell.position.x,"top":shell.position.y-6,"loaded":riding,"events":journey})
	journey = []
	if draw_view: queue_redraw()

const INK := Color("#19172a")
const WARM := Color("#fff2ba")
const AMBER := Color("#ffb847")
const GILT := Color("#ffe385")
const RED := Color("#bd553d")
const AQUA := Color("#61ffdb")
const BLUE := Color("#225965")
const TEAL := Color("#56998b")

func poly(xy:Array, color:Color, stroke:float=0.):
	var points := PackedVector2Array()
	for j in range(0,xy.size(),2):
		points.append(Vector2(xy[j],xy[j+1]))
	draw_colored_polygon(points,color)
	if stroke > 0:
		points.append(points[0])
		draw_polyline(points,INK,stroke,true)

func oval(p:Vector2,rx:float,ry:float,color:Color,stroke:float=0.):
	var points := PackedVector2Array()
	for j in 24: points.append(p+Vector2.from_angle(j*TAU/24)*Vector2(rx,ry))
	draw_colored_polygon(points,color)
	if stroke>0:
		points.append(points[0])
		draw_polyline(points,INK,stroke,true)

func petal(a:Vector2,b:Vector2,width:float,col:Color):
	var n := (a-b).normalized().orthogonal()*width
	var c := a.lerp(b,.48)
	var p := PackedVector2Array([a,c+n,a.lerp(b,.77)+n*.63,b,c-n*.8,a])
	draw_colored_polygon(p,col)
	draw_polyline(p,INK,1.5,true)
	draw_line(a,a.lerp(b,.85),GILT,1,true)

func bloom(i:int):
	var p := bells[i]
	var s := 2*i-1.
	var base := Vector2(131,354) if i==0 else Vector2(680,318)
	var bend := p+Vector2(27*s,-31)
	var branch := PackedVector2Array()
	for j in 33: branch.append(base.bezier_interpolate(base+Vector2(54*s,-67),bend+Vector2(48*s,-15),bend,j/32.))
	branch.append(p+Vector2(6*s,-26))
	branch.append(p+Vector2(0,-14))
	draw_polyline(branch,INK,6,true)
	draw_polyline(branch,BLUE,3.5,true)
	draw_polyline(branch,TEAL,1.3,true)
	var gust := sin(clock*2.+i)
	petal(branch[4],branch[4]+Vector2(51*s,-9+gust*3),9,BLUE)
	petal(branch[6],branch[6]+Vector2(-32*s,-31+gust*2),8,TEAL)
	petal(branch[15],branch[15]+Vector2(21*s,-28+gust),6,BLUE)
	petal(bend,bend+Vector2(-14*s,-16+gust),4,TEAL)
	var pulse:float = flash[i]/RING
	if pulse>0:
		for j in 2:
			var a := 1.-pulse-.21*j
			if a<0: continue
			for angle in [0.,PI]:
				draw_arc(p,18+31*a,angle-.83,angle+.83,22,Color(BLUE,(1-a)*.8),5,true)
				draw_arc(p,18+31*a,angle-.83,angle+.83,22,Color(AQUA,1-a),3,true)
		draw_circle(p,24,Color(AQUA,.26*pulse))
	Bell.paint(self,p+Vector2(3*sin(47.*flash[i])*pulse,0),pulse)
	for k in 7:
		var t := fposmod(k*.35+clock*.37,1.)
		var off := Vector2(10*cos(k*49.+t*3.),14.+26*t)
		draw_circle(p+off,1.6,Color(GILT,1.-t),true,-1,true)

func _draw():
	bloom(0)
	bloom(1)
	for i in 34:
		var p := stations[0].lerp(stations[1],i/33.)+Vector2(0,13+sin(i*2.+clock*3.)*1.6)
		var glow := .6+.4*sin(i-clock*3.)
		draw_circle(p,1.9,Color(RED,.35),true,-1,true)
		draw_circle(p,1.1+.4*glow,Color(WARM,.66+.33*glow),true,-1,true)
	var at := shell.position-Vector2(0,6)
	var air := state=="fly"
	var bent := state=="crouch"
	var feeding := state=="eat"
	var flap := sin(clock*37.)
	var settle := clampf(1.-(clock-boarded)/.26,0.,1.)
	var beat := sin(clock*4.)
	var duck := sin(PI*age/CROUCH) if bent else 0.
	var chew := (.72+sin(age*17.)*.24) if feeding else 0.
	var scale_y := 1.+beat*.036-.12*settle-.26*duck
	draw_set_transform(at,0,Vector2(facing,scale_y))
	if air:
		for j in 17:
			var t := fposmod(j*.31+clock*1.5,1.)
			var p := Vector2(-30.-89*t,12+sin(j*3.)*10+18*t*t)
			draw_line(p,p+Vector2(2.+6*(1.-t),0),Color(WARM,.83*(1.-t)),1.+(j%3)*.6,true)
	if air or bent:
		var span := 1. if air else clampf(age*3.,.0,1.)
		for j in 2:
			var root_pt := Vector2(8-14*j,15)
			var tip := root_pt+Vector2(-57-9*j,-16+flap*(26+7*j)-10*j)*span
			if span>.07:
				petal(root_pt,tip,8.*span,Color("#bcfff7bc"))
	# Six bent legs, rear pair with pollen baskets.
	for j in 6:
		var pair := j%3
		var a := Vector2(-27+pair*22,23)
		var knee := a+Vector2(-12+pair*9,7.+3*sin(clock*13.+j))
		var toe := knee+Vector2(-6+pair*6,9)
		if j<3:
			toe.x -= 7
			toe.y -= 5
		if air:
			knee.x -= 3
			toe += Vector2(-10,flap*2.-4)
		if pair==2 and state=="ready":
			toe += Vector2(10,-9+sin(clock*8.+j)*6)
		draw_polyline(PackedVector2Array([a,knee,toe,toe+Vector2(3,0)]),INK,3.,true)
		if j==3:
			oval(knee,6,6,RED,2)
			oval(knee-Vector2(1,1),5,4,AMBER)
			oval(knee-Vector2(2,3),2,1.5,WARM)
	# Cream abdomen and broad, hard turquoise elytra.
	oval(Vector2(-4,16),41,17,RED,2)
	oval(Vector2(-5,17),38,14,GILT)
	for x in [-23,-8,7]:
		draw_arc(Vector2(x+12,21),13,2.32,3.3,7,RED,3,true)
	poly([-49,1,-40,0,36,0,48,2,40,12,29,18,6,23,-16,23,-36,18,-46,11],BLUE,2.)
	poly([-47,2,43,2,37,7,17,11,-22,12,-39,9],TEAL)
	poly([-48,0,47,0,42,5,25,5,20,7,-22,7,-27,5,-44,5],AMBER,1.6)
	draw_line(Vector2(-46,1.5),Vector2(44,1.5),WARM,2,true)
	for i in 3:
		var c := Vector2(-32+19*i,12.+3*minf(1,i))
		oval(c,5,4,INK)
		oval(c,3,2.7,GILT if not bent else AQUA)
		oval(c-Vector2(1,1),1.5,1,WARM)
	# Squat, fold the feelers forward, then tuck them to drink.
	var head := at+Vector2(facing*(36.+4*chew),scale_y*(15.+7*chew+4*duck))
	draw_set_transform(head,0,Vector2(facing,1.))
	for j in 2:
		var up := state=="ready"
		var tip := Vector2(2+7*j,-40+7*j+4*sin(clock*5.+j))
		if not up: tip = Vector2(24+j*8,-10-j*8+flap*1.2)
		if feeding: tip = Vector2(14-8*j,16+3*j-6*chew)
		var root_pt := Vector2(6*j,-4)
		var arc := root_pt.lerp(tip,.58)+Vector2(-6,-4)
		var path := PackedVector2Array([root_pt,arc,tip])
		draw_polyline(path,INK,3.,true)
		draw_polyline(path,AMBER,1.,true)
		oval(tip,3.8,4.3,AQUA if bent else GILT,1.8)
		oval(tip+Vector2(1,-1),1.3,1.5,WARM)
	oval(Vector2.ZERO,15,14,INK)
	oval(Vector2(0,-.5),13,12,BLUE)
	oval(Vector2(2,4),11.8,8,GILT)
	oval(Vector2(4,-1),9,9,INK)
	if feeding or sin(clock*3.)>.99:
		draw_arc(Vector2(4,2),5,PI+.3,TAU-.3,10,WARM,2,true)
	else:
		oval(Vector2(5,-1),6,7,WARM)
		oval(Vector2(7,-1),4.5,6,INK)
		oval(Vector2(6,-3),2.,2.,Color.WHITE)
	oval(Vector2(-3,6),3.3,1.8,RED)
	poly([-11,0,-18,4,-16,-1,-21,-5,-15,-6,-14,-10,-5,-7],AMBER,1.4)
	draw_set_transform(Vector2.ZERO)
	if feeding:
		var mouth := head+Vector2(10*facing,7)
		var source := bells[dest]+Vector2(0,12)
		var stalk := PackedVector2Array([mouth,mouth+Vector2(10*facing,2),source])
		draw_polyline(stalk,INK,3.8,true)
		draw_polyline(stalk,AMBER,1.8,true)
		for j in 5:
			var t := fposmod(age*2.+j*.2,1.)
			var crumb := source.lerp(mouth,t)+Vector2(7*facing,-7)*sin(t*PI)
			oval(crumb,2.,2.,WARM)
	if riding:
		var x := clampf(hero.position.x-at.x,-40,40)
		draw_line(at+Vector2(x-8,2),at+Vector2(x+8,2),AQUA,3.,true)
		if settle>0:
			for j in 7:
				var a := Vector2.from_angle(-.1-2.95*j/6.)
				var q := at+Vector2(x,0)+a*(1.-settle)*29
				draw_line(q,q+a*5,Color(GILT,settle),2.,true)

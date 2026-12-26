extends "paint.gd"
## Grips, the belt clasp and its reflection. An anchor owns both the strike
## and the latch, including any mid-pull cancellation or new grapple.
const MINT := Color("64f4da")
const ENAMEL := Color("117685")
const SADDLES := {
	"ring_1":Vector2(816,1243),
	"ring_2":Vector2(546,1470),
	"ring_3":Vector2(424,578),
	"ring_4":Vector2(826,719),
	"ring_5":Vector2(410,237),
}
var anchors: Array[GrappleAnchor] = []
var acquisition: WorldAcquisition
var handing_off := false

func _ready() -> void:
	super._ready()
	acquisition = mill.session.acquisition
	acquisition.started.connect(_on_acquired)
	acquisition.finished.connect(_on_finished)

# The world pauses as the player starts to raise the accepted item. Follow
# that presentation's clock for the glint; never draw a second belt behind it.
func _on_acquired(_kind: StringName, _id: String) -> void:
	if not mill.rig.claimed or mill.claimed: return
	handing_off = true
	process_mode = PROCESS_MODE_ALWAYS
	queue_redraw()

func _on_finished() -> void:
	if not handing_off: return
	handing_off = false
	process_mode = PROCESS_MODE_INHERIT
	queue_redraw()

func _draw() -> void:
	for anchor in anchors: _grip(anchor)
	if not mill.rig.claimed: _buckle()
	elif handing_off and acquisition.active and acquisition.elapsed<.54:
		_handoff(acquisition.elapsed)
	if mill.hint >= 0 and mill.hint<2.1: _hint()
	if mill.dust < .26: _dust()

func _grip(anchor: GrappleAnchor) -> void:
	var pos := anchor.global_position
	var root: Vector2 = SADDLES[anchor.element_id]
	var stock := pos-Vector2(0,24)
	var v := root.direction_to(stock)
	var response := anchor.struck
	var pulled := not anchor.hook_session.is_empty()
	# A rigid knee under the short overhangs, a much finer wire from
	# higher lintels. Neither has a horizontal edge above the loop.
	if root.distance_to(stock) < 175:
		var strut := root-Vector2(0,19)
		var elbow := stock-v*22
		var point := strut.lerp(elbow,.45)-Vector2(0,4)
		line([strut,point,elbow],IRON,5.2)
		line([strut,point,elbow],Color("a39475"),1.4)
		l(root,strut,IRON,10)
		bolt(strut,2.8)
		l(root,stock,IRON,7)
		l(root,stock,VERDIGRIS,4.1)
		l(root-Vector2.DOWN,stock-Vector2.DOWN,Color("e3a763"),1.2)
		bolt(elbow,2.5)
	else:
		l(root,stock,Color("496169"),3.2)
		l(root,stock,Color("bb946b"),1)
	l(root-v*4,root+v*12,IRON,12)
	l(root-v*2,root+v*9,VERDIGRIS,9)
	bolt(root,3.1)
	l(stock-v*10,stock,IRON,9)
	draw_set_transform(pos)
	plate([-25,-24,-14,-30,0,-26,14,-30,25,-24,20,-13,0,-10,-20,-13],INK)
	plate([-22,-23,-13,-27,0,-23,13,-27,22,-23,19,-16,0,-14,-19,-16],COPPER,IRON)
	stripe([-21,-23,-13,-27,-6,-24],HONEY,1.7)
	stripe([7,-24,13,-27,21,-23],HONEY,1.7)
	for s: int in [-1,1]: bolt(Vector2(s*14,-21),3.6)
	# The pivot stays pinned. Only the bow shivers after verified contact.
	var shiver := sin(response*TAU*2)*response*.078
	draw_set_transform(stock,shiver)
	var bow := PackedVector2Array([Vector2(-14,7)])
	for i in 21: bow.append(Vector2(0,22)+Vector2.LEFT.rotated(-PI*i/20)*14)
	bow.append(Vector2(14,7))
	line(bow,INK,11.4)
	line(bow,ENAMEL,7.8)
	line(bow,CREAM if anchor.attached else MINT,4.3 if pulled else 3.2)
	rim(Vector2(0,22),13.4,.32,1.57,Color("e6fff9"),1.4)
	for s: int in [-1,1]:
		box(s*14-4,9,8,2,HONEY)
		box(s*14-4,11,8,1,INK)
	if pulled:
		glow(Vector2(0,21),35,MINT,.58)
		for s: int in [-1,1]:
			stripe([s*21,18,s*25,22,s*21,27],CREAM,2)
	if response>0:
		for i in 5:
			var dir := Vector2.from_angle(i*TAU/5-.25)
			var tip := Vector2(0,22)+dir*(34-11*response)
			l(tip,tip+dir*response*8,Color(CREAM,response),2)
	reset()

func _buckle() -> void:
	# Match the held acquisition item: a leather belt with two rolled
	# keepers and a square tongue. The receipt alone starts the handoff.
	var bob := sin(4*mill.age)
	var pos := Plan.PRIZE-Vector2(0,6+2*bob)
	var pulse := pow(.5+.5*cos(3.4*mill.age),5.0)
	glow(pos,77,HONEY,.42+pulse*.25)
	glow(pos,48,CREAM,.58)
	oval(Plan.PRIZE+Vector2(0,44),22+2*bob,2.7,Color(INK,.58))

	draw_set_transform(pos,-.1+.04*bob,Vector2.ONE*.9)
	plate([-34,-12,-18,-14,0,-9,18,-14,34,-12,32,9,19,14,0,10,-19,14,-32,9],INK)
	plate([-31,-9,-17,-11,0,-6,17,-11,31,-9,29,7,19,11,0,7,-19,11,-29,7],COPPER,WINE)
	for s: int in [-1,1]:
		draw_set_transform(pos,-.1+.04*bob,Vector2(s,1)*.9)
		plate([15,-15,21,-16,25,-13,25,12,19,16,14,15,13,-8],INK)
		plate([16,-12,21,-13,23,-10,22,10,18,13,16,12],HONEY,OXIDE)
		stripe([16,7,17,-9,21,-11],CREAM,1.6)
		bolt(Vector2(28,-1),1.9)
	plate([-14,-10,-9,-15,10,-15,15,-10,15,10,10,15,-10,15,-14,10],INK)
	plate([-12,-9,-8,-13,9,-13,13,-9,13,9,9,13,-8,13,-12,9],CREAM,COPPER)
	plate([-8,-7,8,-7,8,7,-8,7],INK)
	box(-8,-3,16,7,OXIDE)
	stripe([-9,-1,1,0,6,-1],HONEY,3.4)
	stripe([-8,-2,2,-1],CREAM,1.4)
	stripe([-11,3,-11,-8,-7,-12,7,-12],CREAM,2.1)
	var flare := Vector2(10,-10)
	var span := 4.0+10.0*pulse
	slash(flare-Vector2(0,span),flare+Vector2(0,span),2,CREAM)
	slash(flare-Vector2(span*.72,0),flare+Vector2(span*.72,0),2,Color.WHITE)
	reset()

func _handoff(elapsed: float) -> void:
	var take := smoothstep(0,.195,elapsed)
	if take < 1:
		var pos := Plan.PRIZE-Vector2(0,6+2*sin(4*mill.age))
		var hand := WorldAcquisitionPresentation.HANDS_LOW
		hand.x *= acquisition.presentation.direction
		var end: Vector2 = mill.session.player.global_position+hand
		var spark := pos.lerp(end,take)
		glow(spark,62,CREAM,.82*(1-take))
		slash(spark-Vector2(18,0),spark+Vector2(18,0),3*(1-take),Color(CREAM,1-take))
	var age := clampf((elapsed-.075)/.42,0,1)
	for i in 10:
		var dir := Vector2.from_angle((i+.22)*PI*.2)
		var pt0 := Plan.PRIZE+Vector2(8,10-20*age)+dir*(12+31*age*(2-age))
		var end := pt0+dir*(10 if i%2 else 18)*sin(age*PI)
		if age>0 and age<1:
			slash(pt0,end,2.4,Color(CREAM if i%2 else HONEY,1-age))

func _hint() -> void:
	# The original 2.1 s hint is anchored to the first loop.
	var reveal := clampf(minf(mill.hint,2.1-mill.hint)/.15,.001,1)
	draw_set_transform(Vector2(831,1806),0,Vector2.ONE*reveal)
	plate([-46,-18,-38,-26,34,-26,43,-17,43,16,35,24,-39,24,-46,16,-46,2,-56,-3,-46,-7],INK,IRON)
	stripe([-40,-18,-35,-22,30,-22,37,-16],COPPER,1.7)
	var rope := Vector2(-15,-4)
	rim(rope,12,PI,TAU+.5,CREAM,3.7)
	l(Vector2(-18,11),Vector2(-11,-15),CREAM,3)
	ring(Vector2(-20,14),3,CREAM,2.7)
	plate([-30,1,-31,-9,-22,-4],CREAM)
	plate([-8,8,-9,-2,-1,2],CREAM)
	rim(Vector2(19,-6),8,PI,TAU,HONEY,4)
	for x in [11,27]: box(x-2,-7,4,9,HONEY)
	plate([6,-3,32,-3,32,13,27,17,11,17,6,13],HONEY,COPPER)
	dot(Vector2(19,4),3,IRON)
	box(17.4,5,3.2,7,IRON)
	reset()

func _dust() -> void:
	var t: float = mill.dust/.26
	for i in 6:
		var side := -1 if i < 3 else 1
		var origin: Vector2 = mill.landing+Vector2(side*(12+(18+8*(i%3))*t*(2-t)),-2-(11+6*(i%3))*(1.35-t)*t*2)
		slash(origin,origin+Vector2(side*7,-4)*(1-t),1.6,Color(HONEY if i%2 else CREAM,1-t))

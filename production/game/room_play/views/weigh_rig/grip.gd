extends "paint.gd"
## Keep each anchor's cable and bow on a separate canvas so every viewport
## can cull it independently, including the shared-world room atlas.
const MINT := Color("64f4da")
const ENAMEL := Color("117685")
const SADDLES := {
	"ring_1":Vector2(816,1243),
	"ring_2":Vector2(546,1470),
	"ring_3":Vector2(424,578),
	"ring_4":Vector2(826,719),
	"ring_5":Vector2(410,237),
}
var anchor: GrappleAnchor
var pose := Vector4.INF

func _process(_delta: float) -> void:
	if not is_visible_in_tree(): return
	var point := anchor.global_position
	var latch := int(anchor.attached) + 2*int(not anchor.hook_session.is_empty())
	var next := Vector4(point.x,point.y,anchor.struck,latch)
	if pose != next:
		pose = next
		queue_redraw()

func _draw() -> void:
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

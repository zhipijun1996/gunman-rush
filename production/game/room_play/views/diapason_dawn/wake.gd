extends "../patrol_dawn/enamel.gd"
## The grain already sweeps each seed against the live clipped projectile.
## Paint around those exact tips. A missed wing leaves the heads standing.
const Study := preload("../p18.gd")
const Grain := preload("../p18_reeds.gd")
const Wave := preload("res://game/combat/weapons/presentation/tide_wave_visual.gd")
const Wind := preload("res://rooms/plains/p06/visual/wind.gd")
const Strokes := preload("../causeway_dawn/strokes.gd")
var swath := Strokes.new()
var study: Study
var stems: Array[Grain.Reed] = []
var gallery: Rect2

func bind(source: Study) -> void:
	study = source
	for index in study.session.room.one_way_indices:
		var box: Rect2 = study.session.room.platforms[index]
		if box not in study.boards: gallery = box
	for reed in study.grain.stems:
		if reed.foot.y>gallery.end.y: stems.append(reed)

func _draw() -> void:
	for i in stems.size():
		_seed(stems[i],i)
	swath.finish(self)
	for front: PackedVector2Array in study.grain.previous.values():
		_glass(front)
	if study.claimed: _stairs(study.elapsed)

# Narrow quads let the whole bank share one draw command. The stem tip
# remains at its real contact position while the loose leaves catch the
# same wind as the seeds on the ledge above.
func _seed(reed: Grain.Reed, index: int) -> void:
	var foot := reed.foot
	var tip := reed.top(study.grain.clock)
	var draft := Wind.field(-foot.x,foot.y,study.clock)
	var warm := .5+.5*sin(reed.seed*.57)
	var wake := 1.-smoothstep(.02,.5,reed.age)
	var stalk := tip-foot
	var bend := foot+stalk*Vector2(.29,.56)-Vector2(2.+warm*3.+draft*4.,2)
	var amber := Color("d36364").lerp(Color("ffc378"),warm)
	var ochre := amber.lerp(Wave.FOAM,wake)
	var left := Vector2.LEFT*1.1
	var tint := Color("265962").lerp(Wave.SEA,wake*.82)
	var shoulder := bend.lerp(tip,.28)
	var cross := shoulder.direction_to(tip).orthogonal()*1.1
	var knee := foot.lerp(bend,.74)
	swath.mark([foot+left,foot-left,knee-left*.78,knee+left*.78],tint)
	swath.mark([knee+left*.78,knee-left*.78,shoulder-cross*.66,shoulder+cross*.66],tint)
	swath.mark([shoulder+cross*.66,shoulder-cross*.66,tip-cross*.52,tip+cross*.52],tint.lerp(Color("6fae93"),.37))
	var flip := 1. if index%2 else -1.
	var sweep := .5+.5*cos(reed.seed*.19+index*.81)
	var h := (reed.height*.72+16.)*(.29+sweep*.28)
	var leaf := foot+Vector2(h*(flip*(.45+warm*.41)+draft*.34)+stalk.x*.084,-h)
	var rib := foot.lerp(leaf,.47)-Vector2(flip*h*.17,h*.06)
	var edge := foot.direction_to(leaf).orthogonal()*(2.47+warm*1.82)
	var glaze := Color("206869").lerp(Color("439478"),draft)
	swath.mark([foot,rib-edge,leaf,rib+edge],Color("173e50"))
	swath.mark([foot,rib,leaf,rib+edge],glaze.lerp(Wave.SEA,wake*.42))
	swath.mark([rib,rib+edge*.27,leaf],Color("639987"))
	var dir := (tip-bend).normalized()
	var size := .71+.38*warm
	var axis := dir*size
	var side := axis.orthogonal()
	var low := tip-axis*6.8
	var high := tip+axis*8.
	swath.mark([low,tip-side*2.6,high,tip+side*2.6],Color("aa525c").lerp(Wave.DEEP,wake))
	swath.mark([tip-axis*4.,tip-side*1.8,high,tip+side*2.1],ochre)
	for sign_x: int in [-1,1]:
		var barb := side*sign_x
		var base := tip-axis*(3.+sign_x*.9)
		swath.mark([base,base+barb*3.+axis,tip+barb*5.+axis*3.,tip+barb*1.6],ochre)
	swath.mark([tip-axis*2.,tip+side,high,tip+axis*2.-side*.5],STRAW.lerp(Wave.HOT,wake))
	if wake>.04:
		_halo(tip,Vector2(15,18),Wave.FOAM,.56*wake)
		var mote := tip+Vector2(reed.push*24.*reed.age,-reed.age*37.)
		# Triangulate at full size near zero. Tiny translated tips lose their
		# signed area at the far end of the gallery, before the fade ends.
		draw_set_transform(mote,0.,Vector2.ONE*wake)
		_spark(Vector2.ZERO,Vector2(2.6,4),Wave.HOT)
		draw_set_transform(Vector2.ZERO)

# An oblique flash on the underside of the training rail tracks the actual
# surviving edge of the crest. Never continue it past wall clipping.
func _glass(front: PackedVector2Array) -> void:
	if front.size()<2: return
	var span := front[0].distance_to(front[-1])
	if span<1.: return
	var axis := front[0].direction_to(front[-1])
	var center := front[0].lerp(front[-1],.5)
	draw_set_transform(center,axis.angle())
	_halo(Vector2.ZERO,Vector2(span*.65+7.,23.),Wave.FOAM,.39)
	draw_set_transform(Vector2.ZERO)
	var depth := gallery.end.y
	if center.x<gallery.position.x or center.x>gallery.end.x: return
	var shine := 1.-smoothstep(2.,18.,absf(depth-center.y))
	if shine<=0.: return
	var a := Vector2(maxf(gallery.position.x,center.x-18.),depth-1.)
	var b := Vector2(minf(gallery.end.x,center.x+11.),depth-1.)
	draw_line(a,b,Color(Wave.FOAM,shine),1.95,true)
	_halo(a.lerp(b,.5),Vector2(24.,8.),Wave.SEA,.69*shine)

# A note climbs the existing four steps once the player lowers their hands.
# The seam stays on the boards, independent of whether the bell was tried.
func _stairs(age: float) -> void:
	for k in study.boards.size():
		var t := age-.32-k*.29
		if t<=0: break
		var box := study.boards[k]
		var flash := 1.-smoothstep(.31,.97,t)
		var half := box.size.x*.5*smoothstep(0,.32,t)
		if half<.08: continue
		var rise := Vector2(box.get_center().x,box.position.y+.35)
		var width := Vector2(half,0)
		draw_line(rise-width,rise+width,Color(Wave.SEA,.45+.36*flash),2.95+2.7*flash,true)
		draw_line(rise-width,rise+width,Wave.FOAM,1.35+.62*flash,true)
		if flash<.05: continue
		for side: int in [-1,1]:
			var joint := rise+width*side
			_halo(joint,Vector2(21.,15.),Wave.FOAM,.68*flash)
			draw_set_transform(joint,0.,Vector2.ONE*flash)
			_spark(Vector2.ZERO,Vector2(6.,8.),Wave.HOT)
			draw_set_transform(Vector2.ZERO)

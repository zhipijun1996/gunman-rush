extends "../dawn/air.gd"
## Ears bend from fixed crowns. Chaff only catches as the crest passes
## through a tuft. Low in the return light the draught carries it down.
const Strokes = preload("../causeway_dawn/strokes.gd")
const REED := Color("2d6868")
const FLAX := Color("f4a06e")
const BERRY := Color("ed7171")
const FROTH := Color("fff4af")
const INDIGO := Color("14364b")
var sprays: Array[Vector3]
var marks := Strokes.new()

func build(shore: Node2D) -> void:
	super.build(shore)
	sprays = shore.ears

func _draw() -> void:
	var feet := Vector2.INF if not is_instance_valid(hero) else hero.position+Vector2(0,18)
	var padded := view.grow(100)
	for s in stems:
		var a := Vector2(s.x,s.y)
		if not padded.has_point(a): continue
		var gust := Wind.field(s.x,s.y,clock)
		var h := s.z*lerpf(.23,1.,smoothstep(6.,29.,feet.distance_to(a)))
		var tip := a+Vector2(-.23-.96*gust,-1.18+.47*gust)*h
		var middle := a.lerp(tip,.51)+Vector2(.15*h,-.16*h)
		var side := Vector2(.92,.03)
		marks.mark([a-side,middle-side,middle+side,a+side],INDIGO if cos(s.x)>.13 else REED)
		marks.mark([middle-side,tip+Vector2(.15,-.97),middle+side],REED)
		var peak := tip.lerp(middle,.21)
		var wing := Vector2(-.38,.38+.24*gust)*h*.36
		var shade := FLAX.lerp(BERRY,.5+.5*cos(s.x*.34))
		marks.mark([peak,tip+wing,tip+Vector2(-.47,-.3+gust*.18)*h,tip-wing],shade.lerp(FROTH,1.07*gust*gust))
	for s in sprays:
		var a := Vector2(s.x,s.y)
		if not padded.has_point(a): continue
		var pressure := lerpf(.28,1.,smoothstep(9.,46.,feet.distance_to(a)))
		var power := Wind.field(a.x,a.y,clock)
		_spray(a,s.z*pressure,power)
		_shed(a,s.z,power)
	marks.finish(self)
	_skimmers(padded,feet)
	for slab in edges:
		if not padded.intersects(slab): continue
		var count := ceili(slab.size.x/171.)
		for i in count:
			var shift := .32*sin(.93*clock+slab.end.x+i)
			var a := slab.position+Vector2(slab.size.x*(i+.5+shift)/count,0)
			var f := Wind.field(a.x,a.y,clock)
			draw_texture_rect(halo,Rect2(a-Vector2(82,38),Vector2(164,76)),false,fade(GOLD,f*.27))
			draw_texture_rect(halo,Rect2(a-Vector2(41,5),Vector2(82,10)),false,fade(LIGHT,f*.55))
		if feet.is_finite() and slab.grow(3).has_point(feet) and hero.grounded_contact():
			draw_texture_rect(halo,Rect2(feet-Vector2(24,3),Vector2(48,8)),false,fade(DEEP,.82))

func _spray(a: Vector2,k: float,wind: float) -> void:
	for j in 7:
		var phase := j*1.37+a.y*.12+a.x
		var x := sin(phase)*14
		var u := a+Vector2(x,0)*k
		var high := .5+.5*sin(phase*.71)
		var h := (17.+18.*high)*k
		var push := wind*.85+.14*sin(phase+clock*3.1)
		var bent := .69*push-.19*sin(phase)
		var tip := u+Vector2(-bent-.27,-1.1+.43*push)*h
		var bend := u+Vector2(-.24*bent+.11*sin(phase),-.79+.28*push)*h
		var normal := (tip-u).normalized().orthogonal()
		var leaf := normal*k*(2.35+1.24*sin(j))
		var stem := REED.lerp(INDIGO,(.5+.5*cos(phase)))
		var q := u
		var lo := Vector2(1.6*k,0)
		for n in range(1,6):
			var t := n*.2
			var v := u.lerp(bend,t).lerp(bend.lerp(tip,t),t)
			var hi := -leaf*(1.12-t*t)
			var glint := stem.lerp(Color("79a788"),t*.65)
			marks.face([q-lo,v-hi,v+hi,q+lo],[INDIGO,stem,glint,stem])
			q = v
			lo = hi
		if j%3==1: continue
		var head := tip+Vector2(-.36,-.19+.17*push)*h
		var tint := BERRY.lerp(FLAX,high*.54+.34*push)
		var side := (tip-head).normalized().orthogonal()*k*2.4
		var mid := tip.lerp(head,.46)
		marks.face([tip,mid+side,head,mid-side],[BERRY,tint,FLAX,tint.lerp(FROTH,wind*.91)])
		for n in 3:
			var toe := tip.lerp(head,.19+n*.24)
			marks.mark([toe-side*.35,toe+Vector2(-4,-5.5)*k,toe-side*1.2],tint.lerp(FROTH,n*.4))

func _shed(a: Vector2,k: float,f: float) -> void:
	var phase := (a.x+.36*a.y+152.*clock)*.0108
	var u := fposmod(phase-1.06,TAU)/2.45
	if u>=1: return
	var z := a+Vector2(-23-83*u,-28-25*u+sin(9*u)*8)*k
	var edge := Vector2(-9,cos(u*8)*3)*k
	var n := edge.orthogonal()*.17
	marks.mark([z,z+edge*.44+n,z+edge,z+edge*.44-n],Color(FLAX.lerp(FROTH,f),sin(PI*u)*.86))

func _skimmers(padded: Rect2,feet: Vector2) -> void:
	var shift := (view.get_center()-Vector2(605,1620))*.13
	for i in motes.size():
		var m := motes[i]
		var spin := sin(clock*3.45+i)
		var a := shift+Vector2(m.x-clock*m.z+sin(clock*2+i)*7,m.y+15*sin(clock*1.45+i)-6*cos(clock*.7+i))
		var pitch := Vector2(1070,638)
		var lo := ((padded.position-a)/pitch).ceil()
		var hi := ((padded.end-a)/pitch).floor()
		for x in range(int(lo.x),int(hi.x)+1):
			for y in range(int(lo.y),int(hi.y)+1):
				var q := a+Vector2(x,y)*pitch
				var size := m.w*(1.36 if i%6==1 else .92)
				var end := q+Vector2(-1.95,.93*spin-.22)*size
				var n := (q-end).orthogonal()*(.077+.106*absf(spin))
				var bright := (.53+.4*cos(clock*2.3+i))*smoothstep(21,52,feet.distance_to(q))
				var tint := Color(BERRY if i%4==2 else FROTH,bright)
				marks.mark([q,q.lerp(end,.58)+n,end,q.lerp(end,.41)-n],tint)
				if i%11==0 and bright>.61: glow(q,19,"ffe2a1",(bright-.61)*.72)
	# Loose seeds from the apron drop into the brighter return, then
	# disappear below the lip. They never extend the edges of either ledge.
	if padded.intersects(Rect2(618,2651,390,349)):
		for j in 16:
			var t := fposmod(j*.212+clock*.31,1.)
			var q := Vector2(944+sin(j*2.)*68-151*t+13*cos(12*t+j),2702+314*t-11*sin(15*t))
			var end := q+Vector2(-6+3*sin(18*t+j),7+t*2)
			var n := (q-end).orthogonal()*.165
			var shade := Color(BERRY if j%3 else FROTH,sin(t*PI)*.82)
			marks.mark([q,q.lerp(end,.45)+n,end,q.lerp(end,.36)-n],shade)
	marks.finish(self)

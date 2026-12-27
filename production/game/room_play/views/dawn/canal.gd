extends "vista.gd"
## The high grain road crosses a water garden. The two undersides share the
## reflection, while the west curtain and the true drops remain live details.
func landscape() -> void:
	sky(Vector2(1218,381),Vector2(.63,.51),.89)
	mill(337,592,.25,.46,Vector2(.27,.3))
	mill(1933,612,.14,.57,Vector2(.27,.3))
	field(0,Vector2(-129,434),Vector2(1,.85))
	mill(2287,691,.33,.59,Vector2(.19,.27))
	mill(1543,683,.21,.48,Vector2(.19,.27))
	field(1,Vector2(-112,538),Vector2(1,.92))
	_east_hollow()
	field(3,Vector2(-134,661),Vector2(1.02,.82))
	rays(sun,860,.107)
	wash(Rect2(-30,660,2830,470),Color("62a4af00"),Color("619a9e"))
	wash(Rect2(-30,1130,2830,325),Color("619a9e"),Color("315972"))
	# Reflected fields are broken up by the timber piers below the road.
	field(4,Vector2(-104,900),Vector2(1,1.24),Color("669fa94d"))
	for x in [302,532,1343,1781,1969]:
		var a := Vector2(x,695.7655)
		var b := a+Vector2(0,650)
		l(a,b,"26476730",13)
		l(a+Vector2(5,0),b+Vector2(5,0),"ffdb972f",1.8)
		for y in [128,301,429]:
			var q := a+Vector2(0,y)
			l(q,q+Vector2(49,-58),"33496237",5)
			l(q+Vector2(49,-58),q-Vector2(0,97),"33496237",5)
			l(q-Vector2(10,0),q+Vector2(10,0),"34345340",9)
			l(q-Vector2(10,4),q+Vector2(10,-4),"fff3b533",1.4)
	_spokes(Vector2(889,957),176)
	_spokes(Vector2(2180,992),142)
	_reflections()
	for well in g.wells:
		if well[0] != "d330": continue
		var a := Vector2(well[1]-well[3],well[2]-152)
		wash(Rect2(a,Vector2(2*well[3],152)),Color("63d6d200"),Color("74c8beaa"))
		glow(Vector2(well[1],well[2]),93,"e7ffc8",.36)
	streamers(Vector2(22,257),Vector2(983,25),166,94)
	streamers(Vector2(1469,-8),Vector2(2399,332),123,77)

# A little of the blue valley air gathers against the last rise. Track
# the middle bank so the haze slips behind the closer pink heads.
func _east_hollow() -> void:
	var drift: Vector2 = travel*Dawn.PARALLAX[1]
	if view.end.x<1670+drift.x or view.end.y<593+drift.y or view.position.y>1000+drift.y: return
	var crest := [736.,720.,716.,700.,683.,656.,624.,603.,594.,603.,628.,676.]
	var depths := [0.,42.,104.,247.]
	var tint := [Color("45949e00"),Color("39869756"),Color("397b91ad"),Color("669ba600")]
	for i in range(1,crest.size()):
		var a := drift+Vector2(1570+100*i,crest[i-1])
		var b := drift+Vector2(1670+100*i,crest[i])
		if a.x>view.end.x or b.x<view.position.x: continue
		var near := smoothstep(1670,2480,a.x-drift.x)
		var far := smoothstep(1670,2480,b.x-drift.x)
		for j in range(1,depths.size()):
			var u: Vector2 = Vector2.DOWN*depths[j-1]
			var v: Vector2 = Vector2.DOWN*depths[j]
			var top: Color = tint[j-1]
			var foot: Color = tint[j]
			draw_polygon([a+u,b+u,b+v,a+v],[Color(top,top.a*near),Color(top,top.a*far),
					Color(foot,foot.a*far),Color(foot,foot.a*near)])

func _spokes(at: Vector2,radius: float) -> void:
	at += travel*Vector2(.052,.068)
	if not view.grow(radius+40).has_point(at): return
	place(at.x,at.y,clock*.159+at.x*.03,radius/170.)
	# Paired rims and shallow buckets disappearing into reflected light.
	for d in [126,152]:
		ring(Vector2.ZERO,d,"312c4b60",8)
		ring(Vector2.ZERO,d-4,"fdd18c65",1.5)
	for j in 24:
		var n := Vector2.from_angle(j*TAU/24.)
		var q := n*154
		var v := n.orthogonal()
		l(n*26,q,"3f364e45",4.5)
		l(n*83,n.rotated(PI/12)*127,"41355555",3)
		l(q,q+n*14+v*7,"3b344d82",10)
		l(q+n*14+v*7,q+n*19-v*9,"fce1a279",2.8)
		dot(n*127,2,"ffd59178")
	wheel(Vector2.ZERO,28)
	reset()

func _reflections() -> void:
	# The west and east channels are culled independently. Scrolling past
	# the end of one cannot change the position of ripples in the other.
	var channels := [Rect2(206,819,794,614),Rect2(1263,835,1102,610)]
	for index in channels.size():
		var section: Rect2 = channels[index]
		if not section.grow(52).intersects(view): continue
		rng.seed = 3805+index
		for i in 118:
			var y: float = section.position.y+r(0,section.size.y)
			var x: float = section.position.x+r(0,section.size.x)
			var a := Vector2(x+sin(clock*1.77+i)*7,y)
			var k := smoothstep(840,1140,y)
			var width := 26+18*cos(i*1.38+clock*.95)
			var opacity := (.29+.16*cos(clock*2.1-i))*k
			slash(a,a+Vector2(width,1.3),1.4,fade("ffe7ab" if i%4==1 else "a8e6d4",opacity))

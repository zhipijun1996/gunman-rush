extends "pigment.gd"
## A faint desultory rain under the caps; much lighter spores follow the
## counter-current up the shaft. They are behind both the bank and the cap.
const Cap := preload("profile.gd")
const Touches := preload("contact.gd")
const SEA := Color("8ffff1")
const MILK := Color("ffe9c2")
const FROST := Color("cfffea")
var contact: Touches
var caps: Array[Cap]

func _draw() -> void:
	for cap in caps:
		if not view.intersects(cap.bounds.grow(41.)): continue
		_under(cap)
		for tap in contact.touches:
			if absf(tap.point.y-cap.rim[0].y)<1.5 and tap.point.x>cap.rim[0].x-15. and tap.point.x<cap.rim[1].x+15.:
				_release(cap,tap)
	if view.intersects(Rect2(580,410,530,640)): _draft()
	if is_instance_valid(contact.hero) and contact.hero.is_visible_in_tree():
		var at := to_local(contact.hero.global_position)
		light(at,Vector2(57,53),Color("ffd290",.17+.038*sin(2.5*time)))
	_sunlit_hit()
	marks.finish(self)

func _sunlit_hit() -> void:
	# In direct sunlight the white damage pose otherwise vanishes for its
	# first two frames. Shade only the air behind it, on its own flash clock.
	for tap in contact.touches:
		if tap.point.y>300. or tap.age>EnemyFeedback01.FLASH_SECONDS: continue
		if not is_instance_valid(tap.source) or not is_instance_valid(tap.source.motor): continue
		var body := tap.source.motor.get_node_or_null("Presentation") as UnderworldEnemy
		if not body or not body.feedback_sample or body.feedback_sample.restored_terminal: continue
		var strength := body.feedback_sample.flash_strength()
		if strength>0.:
			var q := to_local(tap.source.motor.global_position)
			light(q,Vector2(64.,51.),Color("271d3f",.54*strength))

func _grain(at: Vector2, axis: Vector2, radius: float, tint: Color) -> void:
	if not view.grow(10).has_point(at) or tint.a<.025: return
	if radius>1.04:
		light(at,Vector2.ONE*radius*7.,Color(tint,.36*tint.a))
	var v := axis*radius
	var n := v.orthogonal()*.7
	marks.face([at+v,at+n,at-v,at-n],[tint,tint,Color(tint,tint.a*.32),tint])

func _under(cap: Cap) -> void:
	var phase := time*1.74+cap.neck.x*.02
	var width := cap.size
	for j in 2:
		var at := cap.lower(.25+.5*j+.07*cos(phase*.59))
		light(at,Vector2(width*.34,width*.24),Color(SEA,.17+.073*sin(phase+j*2.)))
	for i in cap.count:
		var offset := i*7.12+cap.neck.y
		var u := fposmod(i*.377+.074*cos(offset),1.)
		var start := cap.lower(u)
		var t := fposmod(time*(.27+.08*sin(offset))+offset,1.)
		var wave := 11.*sin(offset+3.3*t)+7.*sin(phase*.67+u*8.)
		var run := cap.root.y-12.-start.y
		var point := start+Vector2(t*wave*1.35,run*t)
		var color := SEA.lerp(MILK,.34+.19*sin(phase+i))
		_grain(point,Vector2.from_angle(phase*.23+offset),1.04+.41*cos(offset),
				Color(color,.81*sin(t*PI)*(.74+.26*cos(offset+time*3.3))))

func _release(cap: Cap, tap: Touches.Touch) -> void:
	# The wave reaches the next pleat later, so the spores fall as a fan.
	var x := clampf((tap.point.x-cap.rim[-1].x)/cap.size,.06,.94)
	for j in 16:
		var u := clampf(x+.27*sin(j*5.263),.04,.96)
		var t := (tap.age-.044-absf(x-u)*.59)/(1.+.17*sin(j*2.145))
		if t<0. or t>1.: continue
		var q := cap.lower(u)
		var h := minf(cap.root.y-q.y-14.,(43.+j*2.)*tap.power)
		var drift := (u-x)*134.+tap.drift*13.+11.*sin(j*2.77+5.*t)
		q += Vector2(drift*t,h*(1.-pow(1.-t,1.76)))
		var strength := smoothstep(0,.08,t)*(1.-smoothstep(.24,1.,t))*tap.power
		var tint := MILK if j%4==1 else FROST
		_grain(q,Vector2.from_angle(j*3.+t*4.),1.72+.62*cos(j*2.61),Color(tint,strength))

func _draft() -> void:
	# The updraft turns gently west where it meets the underside of the lip.
	for i in 63:
		var phase := i*15.416
		var t := fposmod(.142*time+.031*time*cos(phase)+i*.391,1.)
		var edge := 911.+98.*sin(phase*.53)
		var x := edge-36.*t*t+14.*sin(phase+time*1.9)+6.*cos(phase*.64+time)
		var at := Vector2(x,1013.-(397.+136.*cos(phase))*t)
		var size := 1.06+.51*sin(phase*.47)
		var ink := SEA if i%3 else Color("ffbee9")
		_grain(at,Vector2.from_angle(-1.41+.46*cos(phase+time*1.7)),size,
			Color(ink,sin(PI*t)*(.62+.17*sin(phase+time*2.))))

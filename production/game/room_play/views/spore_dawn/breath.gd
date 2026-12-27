extends "pigment.gd"
## Wind and light diverge at the lip. Pollen bends around the grass,
## light crosses it in straight lines from the village well.
var shoots: Array[Vector3]
var anchor: Vector2
var view: Rect2
var time := 0.
var hero: Node2D
var insects: Array[Node2D] = []
var actors := PackedVector2Array()
var last_visible := false
const SUN := Rect2(424,-24,1001,420)
const DAWN := Rect2(1410,107,446,452)
const WELL := Rect2(502,422,628,658)

func sample(rect: Rect2, seconds: float) -> void:
	var caught := rect.intersects(SUN) or rect.intersects(DAWN) or rect.intersects(WELL)
	if not caught:
		for tip in shoots:
			if rect.grow(95).has_point(Vector2(tip.x,tip.y)):
				caught = true
				break
	if not caught and not last_visible: return
	last_visible = caught
	view = rect
	time = seconds
	actors.clear()
	if rect.intersects(SUN):
		if is_instance_valid(hero): actors.append(hero.position)
		for actor in insects:
			if is_instance_valid(actor) and actor.is_visible_in_tree() and actor.position.y<283:
				actors.append(actor.position)
	# On reveal the room samples us before visibility reaches the roots.
	# Let CanvasItem queue both layers in tree order as they become visible.
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	_dew()
	if view.intersects(DAWN):
		_slit()
	if view.intersects(WELL):
		_below()
	if view.intersects(SUN):
		_aperture()
		_chaff()
		_ears()
	flush()

func _aperture() -> void:
	light(Vector2(685,32),Vector2(192,163),Color("fff5d5a0"))
	light(Vector2(973,253),Vector2(397,137),Color("ffd58282"))
	var tint := Color("fff6bf")
	var clear := Color(tint,0)
	for i in 20:
		var wave := .5+.5*sin(time*.67+i*1.739)
		var x := 662+66*(.5+.5*sin(i*2.11))
		var slope := 1.07+.41*wave+.12*cos(i)
		var start := Vector2(x,0)
		var hit := start+Vector2(slope,1)*291.
		var width := Vector2(20.+26.*(.5+.5*cos(i*4.73)),0)
		# Both edges stay inside the opening on the way past the lip.
		var mag := .045+.094*wave
		var middle := start.lerp(hit,.56)
		two(start-width*.14,start+width*.14,middle+width*.64,middle-width*.64,
				Color(tint,mag*1.41),Color(tint,mag*.67))
		two(middle-width*.64,middle+width*.64,hit+width,hit-width,Color(tint,mag*.67),Color(tint,mag*.28))
		if i%3==0: two(start,start+width*.17,hit+width*.35,hit,Color(tint,.21),clear)
	var shadow := Color("482e52")
	two(Vector2(450,108),Vector2(726,109),Vector2(903,279),Vector2(474,279),Color(shadow,.21),Color(shadow,0))
	two(Vector2(899,143),Vector2(1690,132),Vector2(1580,264),Vector2(1110,268),Color(shadow,.14),Color(shadow,0))

func _slit() -> void:
	var tint := Color("ffdc9a")
	var dark := Color(tint,0)
	var gain := .73+.17*sin(.57*time)
	light(Vector2(1660,350),Vector2(187,311),Color(tint,gain*.37))
	for i in 10:
		var v := .5+.5*cos(i*4.321)
		var a := Vector2(1540+v*108,127)
		var b := a+Vector2(72.+16*sin(time*.6+i),449)
		var d := a.lerp(b,.65)
		var w := Vector2(17+21*sin(i)*sin(i),0)
		var ink := Color(tint,.064*gain*(.61+v))
		two(a,a+w,d+w*1.44,d-w*.21,dark,ink)
		two(d-w*.21,d+w*1.44,b+w*1.86,b-w*.66,ink,dark)

func _below() -> void:
	var tint := Color("8dfce6")
	var dark := Color(tint,0)
	for i in 14:
		var v := .5+.5*cos(i*7.76+time*.31)
		var a := Vector2(707+8*i,1045)
		var b := a+Vector2(17*(i-5)+22*sin(i+.43*time),-480)
		var w := Vector2(15.+21*v,0)
		two(a-w,a+w,b+2*w,b-w*2.,Color(tint,.053+.052*v),dark)
	var glimmer := .31+.09*cos(time*1.24)
	light(anchor,Vector2(250,124),Color(tint,glimmer*.57))
	light(Vector2(769,1008),Vector2(182,246),Color(tint,glimmer))

func _ears() -> void:
	for i in range(519,1143,5):
		var root := Vector2(i+2*cos(i),271)
		if not view.grow(56).has_point(root): continue
		var wave := sin(3.1*time-i*.034)
		var h := (19.+9*sin(i*.066)+13*cos(i*.033))*(.7+.34*sin(i*1.72))
		h *= 1.-.64*smoothstep(1072,1155,i)
		h *= 1.-.51*smoothstep(923,957,i)*(1.-smoothstep(1013,1039,i))
		for at in actors:
			h *= .23+.77*smoothstep(13,49,root.distance_to(at))
		if h<4.1: continue
		var end := root+Vector2(h*(.71+.34*wave),-h*(.89-.09*wave))
		var center := root.lerp(end,.63)-Vector2(h*.16,h*.041)
		var bent := Color("45786a").lerp(Color("ceab64"),.49+.44*sin(i*.15))
		curl(root,root-Vector2(-1,h*.32),center,end,Vector2(2.9,.43),Color("275665"),bent,4)
		streak(root,center+Vector2(h*.35,h*.1),2.6,bent,1.5)
		if h>13 and i%3!=0:
			var head := Vector2(7+4*cos(i),-4+2*wave)
			streak(end-head*.31,end+head,2.7,Color("b3485e"))
			streak(end-head*.21,end+head*1.11,1.9,Color("ff9c78"))
			streak(end+Vector2(0,-.91),end+head*1.27,1.25,Color("fff3b3"))

func _chaff() -> void:
	for i in 46:
		var age := fposmod(i*.763+time*(.114+.051*cos(i*3.68)),1)
		var at := Vector2(682,17).bezier_interpolate(Vector2(798,243),Vector2(1104,130),Vector2(1256,245),age)
		at += Vector2(14*sin(i*.36),31*cos(i*.84)+7*sin(i*.367+time*2.41))
		if not view.grow(13).has_point(at): continue
		var gain := sin(age*PI)
		var end := at+Vector2(3.6+2.3*cos(i),2.3*sin(i+3.11*time))
		streak(at,end,1.8,Color("fffce0",gain*.94))
		streak(at,end+Vector2(-2.4,1),.9,Color("be776b",gain*.61))

func _dew() -> void:
	for bead in shoots:
		var at := Vector2(bead.x,bead.y)
		if not view.grow(96).has_point(at): continue
		var u := fposmod(at.x*.413+time*(.23+.041*cos(at.y)),1.)
		var s := bead.z*(.36+.64*smoothstep(0,.87,u))
		var glow := Color("ffe6ba") if at.y<313 else Color("96e3da")
		var tip := at+Vector2(.45*sin(u*6.28),s)
		streak(at,tip+Vector2(0,s),s*.92,Color(glow,.82))
		fleck(tip,s*.46,s*.68,Color(glow,.76))
		fleck(tip-Vector2(s*.22,0),s*.13,s*.2,Color("fff9e3"))
		if u>.79 and bead.z>3.1:
			var f := (u-.79)/.21
			var drop := at+Vector2(0,6+f*f*87)
			streak(drop-Vector2(0,2+f*9),drop,1.7,Color(glow,.91*(1.-f)))
			fleck(drop,.84,1.54,Color(glow,.89*(1.-f)))

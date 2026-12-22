extends "res://rooms/plains/p06/visual/paint.gd"
## Surface glints, wakes and windblown seeds. Clocked from the session, including
## while viewing collision geometry. Never overwrite actor tint or launch effects.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
var clock: float
var hero: PlayerMotor
var view: Rect2
var edges: Array[Rect2]
var stems: Array[Vector3]
var motes: Array[Vector4] = []
var vents: Array[Rect2] = []

func build(shore: Node2D) -> void:
	g = shore.g
	halo = shore.halo
	edges = shore.receivers
	stems = shore.grass
	for device in g.get("devices",[]):
		if device.id=="zone.environment":
			vents.append(FixedWorldProvider.rect(device.params.bounds))
	rng.seed = 701
	for i in 76:
		motes.append(Vector4(r(0,1070),r(0,638),r(21,65),r(1.5,4.4)))

func _draw() -> void:
	for s in stems:
		var a := Vector2(s.x,s.y)
		if not view.grow(16).has_point(a): continue
		var f := Wind.field(s.x,s.y,clock)
		var tip := a+Vector2(-s.z*(.24+f*.83),s.z*(-1.03+f*.44))
		var u := a.lerp(tip,.58)+Vector2(1,0)
		line([a,u,tip],"24575c",1.3)
		l(u,tip,mix("ef7d74",EDGE,.55+.45*sin(s.x)),1.85)
	for slab in edges:
		if not view.grow(100).intersects(slab): continue
		var count := ceili(slab.size.x/178.)
		for i in count:
			var a := slab.position+Vector2(slab.size.x*(i+.5+.32*sin(clock+slab.end.x+i))/count,0)
			var f := Wind.field(a.x,a.y,clock)
			draw_texture_rect(halo,Rect2(a-Vector2(82,38),Vector2(164,76)),false,fade(GOLD,f*.29))
			draw_texture_rect(halo,Rect2(a-Vector2(41,5),Vector2(82,10)),false,fade(LIGHT,f*.59))
	for z in vents:
		var y := z.end.y
		for i in 2:
			var w := z.size.x*.5
			var x := z.position.x+(i+.5)*w
			var pos := Vector2(x,y+13)
			place(x,y+13,clock*1.6)
			wheel(Vector2.ZERO,11)
			reset()
			var f := .5+.5*cos(i*2.4+clock*4)
			draw_texture_rect(halo,Rect2(pos-Vector2(w,61),Vector2(w*2,108)),false,fade("87e9e0",.16+.17*f))
	for i in motes.size():
		var m := motes[i]
		var scroll := view.get_center()*.21
		var a := scroll+Vector2(m.x-clock*m.z,m.y+9*sin(clock*1.5+i))
		var lo := ((view.position-a)/Vector2(1070,638)).ceil()
		var hi := ((view.end-a)/Vector2(1070,638)).floor()
		for u in range(int(lo.x),int(hi.x)+1):
			for v in range(int(lo.y),int(hi.y)+1):
				var q := a+Vector2(u*1070,v*638)
				if vents.any(func(z): return z.has_point(q)): continue
				var end := q+Vector2(2.2*m.w,m.w*sin(clock*3+i))
				slash(q,end,m.w*.26,fade(ROSE if i%3==0 else LIGHT,.36+.3*cos(clock*3.4+i)))
	if hero and hero.is_on_floor():
		draw_texture_rect(halo,Rect2(hero.position+Vector2(-23,15),Vector2(46,7)),false,fade(DEEP,.77))

extends "res://rooms/plains/p06/visual/paint.gd"
const Dawn = preload("res://rooms/plains/p06/visual/vista.gd")
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
var view: Rect2
var travel: Vector2
var clock: float
var sun: Vector2
var shadows: Texture2D
var edges: Array[Rect2]

func wash(rect: Rect2,up: Color,down: Color) -> void:
	var a := rect.position
	var b := rect.end
	draw_polygon([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)],[up,up,down,down])

func sky(at: Vector2,drift: Vector2,k: float) -> void:
	sun = at+travel*drift
	box(-900,-700,5000,4300,"efbea2")
	place(sun.x,sun.y,0,k)
	var sx := [0,825,1300,1672]
	var dx := [-3115,-443,507,2580]
	for j in 3:
		draw_texture_rect_region(Dawn.SKY,Rect2(dx[j],-520,dx[j+1]-dx[j],1440),Rect2(sx[j],0,sx[j+1]-sx[j],720))
	# The uppermost cloud brush continues past the plate for full maps.
	draw_set_transform(sun+Vector2(0,-520*k),0,Vector2(k,-k))
	for j in 3:
		draw_texture_rect_region(Dawn.SKY,Rect2(dx[j],0,dx[j+1]-dx[j],205),Rect2(sx[j],0,sx[j+1]-sx[j],80))
	wash(Rect2(-3115,0,5695,205),Color("0e657e00"),Color("0e657e"))
	place(sun.x,sun.y,0,k)
	wash(Rect2(-3115,590,5695,330),Color("efbea200"),Color("efbea2"))
	draw_arc(Vector2.ZERO,109,0,TAU,96,Color("fff2ba52"),.8,true)
	reset()

func mill(x: float,y: float,k: float,opacity: float,drift: Vector2) -> void:
	var pivot := Vector2(x,y-668*k)+travel*drift
	if not view.grow(765*k).has_point(pivot): return
	var tint := Color(.99,.97,.98,opacity)
	place(pivot.x,pivot.y,0,k)
	draw_texture_rect_region(Dawn.MILL,Rect2(-207,-250,352,750),Rect2(96,26,352,750),tint)
	var uv := PackedVector2Array([Vector2(96,776),Vector2(448,776),Vector2(448,1006),Vector2(96,1006)])
	for j in 4: uv[j] /= Dawn.MILL.get_size()
	var fog := Color(tint,.0)
	draw_polygon([Vector2(-207,500),Vector2(145,500),Vector2(145,730),Vector2(-207,730)],
			[tint,tint,fog,fog],uv,Dawn.MILL)
	place(pivot.x,pivot.y,x-.57-clock*(.13+.023/k)-.025*cos(clock+x),k*.867)
	draw_texture_rect_region(Dawn.MILL,Rect2(-488,-488,976,976),Rect2(504,10,976,976),tint)
	reset()

func field(index: int,base: Vector2,scale_factor: Vector2,tint:=Color.WHITE) -> void:
	var tex: Texture2D = Dawn.BANKS[index]
	base += travel*Dawn.PARALLAX[index]
	var h := tex.get_height()*scale_factor.y
	var step := 24.*scale_factor.x
	if base.y>view.end.y+24 or base.y+h<view.position.y-24: return
	var previous: Vector2
	var old: Color
	var start := maxi(0,floori((view.position.x-base.x-48)/step))
	var stop := mini(125,ceili((view.end.x-base.x+48)/step))
	for n in range(start,stop+1):
		var q := base+Vector2(n*step,0)
		var gust := Wind.field(q.x,q.y+160,clock)-.5
		var tip := q+Vector2(-19,11)*gust*(.74+index*.25)
		var c := tint.lerp(tint*Color("d5dcff"),.19-gust*.36)
		if n>start:
			var u := n/125.
			draw_polygon([previous,tip,q+Vector2(0,h),q+Vector2(-step,h)],
				[old,c,tint,tint],[Vector2(u-.008,0),Vector2(u,0),Vector2(u,1),Vector2(u-.008,1)],tex)
		previous = tip
		old = c

func streamers(a: Vector2,b: Vector2,sag: float,spacing: int) -> void:
	if not view.grow(64+sag).intersects(Rect2(a,b-a).abs().grow(1)): return
	var path := PackedVector2Array()
	var count := ceili(a.distance_to(b)/spacing)
	for i in (count*4+1):
		var u := i/(4.*count)
		var q := a.lerp(b,u)+Vector2(0,sag*sin(PI*u))
		path.append(q)
		if i%4 or i==0 or i==4*count: continue
		var f := Wind.field(q.x,q.y,clock)
		var tip := q+Vector2(-8-17*f,22-10*f+3*sin(4*clock+i))
		var mid := q.lerp(tip,.5)+Vector2(sin(i+.1*clock),2)
		var n := (tip-q).normalized().orthogonal()*3.4
		p([q-n,q+n,mid+n*.61,tip,mid-n*.61],fade(["ae5657","427979","fcd276"][i%3],.79))
		line([q+n,mid+n*.6,tip],"ffe4aa93",.8)
	line(path,"4739539d",1.35)

func rays(source: Vector2,length: float,spread: float) -> void:
	for i in range(-12,13):
		var slope := i*spread+.03*sin(clock*.42+i)
		var a := source+Vector2(slope,1)*42
		var b := source+Vector2(slope,1)*length
		var w := Vector2(65+28*sin(i*17.),0)
		var lit := Color(Color("fff4bb"),.081+.046*cos(clock*.67+i*7.))
		var dim := Color(lit,0)
		draw_polygon([a,a+w*.16,b+w,b],[dim,lit,dim,dim])

func _draw() -> void:
	landscape()
	for slab in edges:
		if not view.grow(270).intersects(slab): continue
		var a := slab.position-Vector2(6,-2)
		var b := Vector2(slab.end.x+6,a.y)
		var delta := Vector2(clampf((slab.get_center().x-sun.x)*.00068,-.69,.69),1)*239
		draw_polygon([a,b,b+delta,a+delta],[Color("161c4339")],
			[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN],shadows)
		var radius := Vector2(slab.size.x*.8,22)
		draw_texture_rect(halo,Rect2((a+b)*.5+Vector2(0,12)-radius,radius*2),false,Color("161c4348"))

func landscape() -> void:
	pass

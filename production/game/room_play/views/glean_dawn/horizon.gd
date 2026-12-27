extends "brush.gd"

func _draw() -> void:
	var sun := SUN+travel*SKY_DRIFT
	# The sunrise just clears the first bank at the mouth of the valley.
	draw_rect(view.grow(50),Color("edc0a5"))
	place(sun.x,sun.y)
	var start := [0.,812.,1280.,1672.]
	var screen := [-1523.,-332.,289.,1480.]
	for i in 3:
		var source := Rect2(start[i],0,start[i+1]-start[i],520)
		var target := Rect2(screen[i],-351,screen[i+1]-screen[i],701)
		draw_texture_rect_region(Plains.SKY,target,source)
	wash(Rect2(-1523,-360,3003,313),Color("10496376"),Color("33778c00"))
	wash(Rect2(-1523,133,3003,190),Color("f8c09c00"),Color("edc0a5"))
	glow(Vector2.ZERO,227,"fff098",.25)
	draw_arc(Vector2.ZERO,66.3,0,TAU,100,Color("fffccb92"),.79,true)
	reset()
	_flock(sun)

func _flock(sun: Vector2) -> void:
	for i in 7:
		var x := fposmod(294+time*28+i*30,1230)-212
		var a := Vector2(x,328.-absf(3.-i)*9-32*sin(1.24+.004*x)+3*sin(i*3.2+time))+travel*Vector2(.31,.16)
		if not view.grow(16).has_point(a): continue
		var k := 3.6+2.35*cos(i*3.)
		var h := k*(.36+.76*sin(4.65*time+.16*sin(i*2.8)+i))
		var ink := Color("fff8d4d3").lerp(Color("93665e9f"),1.-smoothstep(37.,182.,a.distance_to(sun)))
		var u := a+Vector2(-1.3*k,-h)
		var v := a+Vector2(.91*k,-h*.86)
		shaft(a,u,k*.16,ink,.82)
		shaft(a,v,k*.13,ink,-.7)
	strokes.finish(self)

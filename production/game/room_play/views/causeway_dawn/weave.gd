extends "res://rooms/plains/p06/visual/paint.gd"
## Sample the actual hem, including partial retracts. The underlying
## clue, open state and rate of retraction all belong to CausewayVeil.
var cloth: Node2D
var clock: float
var pleats := preload("strokes.gd").new()
var on_screen := false
var pull := -1.

# Clear the drawing once on full retraction or on leaving the screen.
# Keep observing the live cloth so a return uses the current state.
func sample(view: Rect2,time: float) -> void:
	var present := false
	if is_instance_valid(cloth) and cloth.opened < 1:
		var cloth_bounds: Rect2 = cloth.shaft
		cloth_bounds.position.y += 12.
		cloth_bounds.size.y -= 12.
		present = view.intersects(cloth_bounds)
	if not present:
		if on_screen:
			on_screen = false
			queue_redraw()
		return
	if on_screen and clock == time and pull == cloth.opened: return
	on_screen = true
	clock = time
	pull = cloth.opened
	queue_redraw()

func p(points,ink):
	pleats.mark(points,co(ink))

func _draw() -> void:
	if not on_screen or not is_instance_valid(cloth) or cloth.opened >= 1: return
	var shaft: Rect2 = cloth.shaft
	var wide := shaft.size.x*.5
	var phase := smoothstep(0,1,cloth.opened)
	var w := wide*(1-phase)
	if w<2: return
	for side in [-1,1]:
		draw_set_transform(Vector2(shaft.get_center().x+side*wide*phase,shaft.position.y),0,Vector2(side,1))
		_panel(w,shaft.size.y,side)
		pleats.finish(self)
	reset()

func _panel(w: float,h: float,side: int) -> void:
	var fold := Color("14223a")
	var tint := Color("59878a")
	var count := 36
	var a := Vector2(0,56)
	var b := Vector2(0,h)
	var threads := PackedVector2Array()
	var prev := Color("294957")
	var prev_base := Color("1b2840")
	for i in range(1,count+1):
		var u := i/float(count)
		var c := Vector2(u*w,lerpf(56,65,u/.51) if u<.51 else lerpf(65,17,(u-.51)/.49))
		var d := Vector2(u*w*(1.32-.32*u),h)
		var flex := sin(clock*1.33+u*9+side*.71)
		var light := .54+.19*sin(17*u+.29*flex)+.08*cos(52*u)+.066*flex
		# Light decays down the pleats. The free ends meet in a soft,
		# cool middle instead of a bright line across the mouth.
		var ink := fold.lerp(tint,light*(1.-.34*u))
		var blue := ink.lerp(Color("466c7a"),1.-smoothstep(0.,.47,u))
		var base := ink.lerp(Color("182c41"),.54+.25*u)
		pleats.face([a,c,d,b],[prev,blue,base,prev_base])
		if i%4==0: threads.append_array([c.lerp(d,.08),d])
		a = c
		b = d
		prev = blue
		prev_base = base
	pleats.finish(self)
	draw_multiline(threads,Color("a3c2a511"),.85,true)
	var join := Vector2(0,56)
	var crease := Vector2(.51*w,65)
	var pin := Vector2(w,17)
	line([join,crease,pin],"446d77",6)
	slash(join+Vector2(0,3),Vector2(.15*w,h),minf(6.,w*.07),"23445a6e")
	beam(crease+Vector2(0,3),Vector2(.79*w,h),minf(7.,w*.07),"11263c4e")
	if w<9: return
	var corner := crease.lerp(pin,.42)
	var edge := Vector2(.96*w,72)
	var tail := Vector2(.87*w,h*.75)
	# Only the two anchored corners are bound with copper thread.
	beam(pin,crease,3.8,"263e4b")
	beam(pin,crease,1.4,"b7ab90")
	beam(pin,tail,3.6,"223649")
	beam(pin,edge,1.8,"d1b083")
	beam(edge,tail,1.6,"729389")
	for j in 6:
		var q := pin.lerp(corner,(j+.8)/6.)
		slash(q+Vector2(0,4),q+Vector2(-.009*w,9),minf(.97,w*.009),"cfa87d")
	for j in 7:
		var q := edge.lerp(tail,j/7.)
		beam(q,q+Vector2(-w*.017,8),minf(1.,w*.009),"739686")

extends "brass.gd"
## The fixed bridge, stays and delivery share a padded world-space drawing
## window. Reject whole strokes only. Never cut or resample an edge.
var frame: Rect2:
	set(value):
		if frame==value: return
		frame = value
		_clip = value
		queue_redraw()
var _clip: Rect2

# The fork tilts in local coordinates. Enclose all four corners of the
# world-space window in that same space before testing its strokes.
func place(x,y,angle=0.0,size=1.0):
	var pose := Transform2D(angle,Vector2.ONE*size,0,Vector2(x,y))
	_clip = pose.affine_inverse()*frame
	super.place(x,y,angle,size)

func reset():
	_clip = frame
	super.reset()

func l(a,b,c,w=1.0):
	if _clip.intersects(Rect2(a,b-a).abs().grow(w+1.)):
		super.l(a,b,c,w)

func dot(a,d,c):
	if _clip.grow(d).has_point(a): super.dot(a,d,c)

func ring(a,d,c,w=1.0):
	if _clip.grow(d+w).has_point(a): super.ring(a,d,c,w)

func arc(a: Vector2,radius: float,start: float,end: float,tint,width: float) -> void:
	if _clip.grow(radius+width).has_point(a): super.arc(a,radius,start,end,tint,width)

func glow(a,d,c,o):
	if _clip.grow(d).has_point(a): super.glow(a,d,c,o)

func box(x,y,w,h,c):
	if _clip.intersects(Rect2(x,y,w,h).abs()): super.box(x,y,w,h,c)

func wash(x: float,y: float,w: float,h: float,top,bottom,across := false) -> void:
	if _clip.intersects(Rect2(x,y,w,h).abs()): super.wash(x,y,w,h,top,bottom,across)

func _bounds(points) -> Rect2:
	var bounds := Rect2(points[0],Vector2.ZERO)
	for q in points: bounds = bounds.expand(q)
	return bounds

func p(points,c):
	if _clip.intersects(_bounds(points)): super.p(points,c)

func line(points,c,w=1.0):
	if _clip.intersects(_bounds(points).grow(w+1.)): super.line(points,c,w)

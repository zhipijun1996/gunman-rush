extends "res://rooms/plains/p06/visual/paint.gd"
## A band of red cloth at each sail head, as on the wind-driven freight
## lift. The sail tracks the same rightward swell as the grain below.
const Wind = preload("res://rooms/plains/p06/visual/wind.gd")
const Tower = preload("tower.gd")
const SPAR := Color("8b5e59")
const CANVAS := Color("fff0bc")
const SEAM := Color("c79166")
var angle := 0.
var clock := 0.
var wind := 0.

func advance(time: float,at: Vector2) -> void:
	clock = time
	wind = Wind.field(-at.x,at.y,time)
	# The delayed phase offset keeps the rotor continuous on re-entry,
	# even after several seconds of culling and on a paused atlas draw.
	angle = .91+.81*time+.12*(Wind.field(-at.x,at.y,time-.79)-.5)
	queue_redraw()

func _draw() -> void:
	for i in 4:
		var a := angle+PI*.5*i
		if sin(a)>0.: _shadow(a)
	for i in 4:
		var a := angle+PI*.5*i
		place(0,0,a)
		_sail(a)
	reset()
	dot(Vector2.ZERO,6.3,Tower.SHADE)
	dot(Vector2.ZERO,5.,Tower.CLAY)
	draw_arc(Vector2.ZERO,4.5,-3.32,-1.13,11,Tower.TRIM,1.33,true)
	dot(Vector2.ZERO,3.,Tower.SHADE)
	dot(Vector2(-.28,-.5),1.86,Tower.MILK)

func _shadow(a: float) -> void:
	# Project only onto the tower. The cast shadow never swings off the
	# lime wall onto the next field or the playable road.
	var plane := PackedVector2Array([Vector2(-15,7),Vector2(15,7),Vector2(23,73),Vector2(-23,73)])
	var transform2 := Transform2D(a,Vector2(6,3.5))
	var cloth := PackedVector2Array([Vector2(8,-1),Vector2(54,-1),Vector2(54,12),Vector2(15,6)])
	for patch in Geometry2D.intersect_polygons(plane, transform2 * cloth):
		if patch.size()>2 and not Geometry2D.triangulate_polygon(patch).is_empty():
			draw_colored_polygon(patch,Color("86546246"))

func _sail(a: float) -> void:
	# The spar and battens stay rigid. Loose cloth lifts most at the seam
	# midway between knots, and falls back against the last binding.
	var billow := .7+wind*.85+sin(a-clock*3.1)*.37
	var edge := Color("e1ad77").lerp(CANVAS,.46+.26*sin(a-1.2))
	var shadow := Color("c88768").lerp(Color("e2b27f"),wind)
	var start := Vector2(11,1)
	var end := Vector2(54,1)
	var head := Vector2(53,12.6)
	var heel := Vector2(14,6.6)
	var middle := heel.lerp(head,.58)+Vector2(0,billow)
	draw_polygon([start,end,head,middle,heel],[edge,CANVAS,edge,CANVAS,shadow])
	line([heel,middle,head],SPAR,1.16)
	l(start,heel,SPAR,1.17)
	l(end,head,SPAR,1.19)
	for x in [19,27,35,43]:
		var y: float = 6.6+(x-14)*.154+sin((x-14)*.0806)*billow
		l(Vector2(x-1,1),Vector2(x,y-.64),Color(SEAM,.74),.83)
		beam(Vector2(x,1),Vector2(x+4,y*.81),.66,Color("fffae48c"))
	draw_polygon([Vector2(42,1),Vector2(51,1),Vector2(50,11.6),Vector2(42,10.6)],
		[Tower.CLAY,Tower.TRIM,Tower.CLAY,Tower.TRIM])
	slash(Vector2(43,3),Vector2(49,8.9),1.46,CANVAS)
	l(Vector2(1,0),Vector2(55,0),SPAR,3.4)
	l(Vector2(6,-.94),Vector2(54,-.94),Tower.TRIM,1.03)
	for knot in [9,35,53]:
		l(Vector2(knot,-2.2),Vector2(knot,1.8),Tower.FRAME,2.8)
		l(Vector2(knot-.25,-2.),Vector2(knot-.25,1.),Tower.MILK,1.36)

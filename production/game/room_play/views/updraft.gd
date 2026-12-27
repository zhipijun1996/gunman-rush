extends Node2D
## The original ribbons stay behind either wind brush.
const Dawn = preload("dawn/room.gd")

class Field extends WorldEnvironmentZone:
	var dawn := false

	func select(scenery: CanvasItem) -> void:
		dawn = scenery.visible
		queue_redraw() # F6 can arrive while the field clock is paused.

	func draw_wind() -> void:
		if not dawn:
			super.draw_wind()
			return
		preload("dawn/eddy.gd").paint(self,bounds,field_time)
		var source := Vector2(bounds.get_center().x,bounds.end.y)
		MechanismRegionArt.stamp(self,"mount",source,Vector2(26,22))
		MechanismRegionArt.stamp(self,"finial",source+Vector2.UP*5,Vector2(18,18))

var zone: WorldEnvironmentZone

func _ready() -> void:
	zone = get_parent()
	show_behind_parent = true
	if zone is Field:
		var scenery := zone.get_parent().get_node_or_null("PlayScenery") as Dawn
		if scenery:
			scenery.visibility_changed.connect(zone.select.bind(scenery))
			zone.select(scenery)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var draught := zone.bounds
	var t := zone.field_time
	if not draught.has_area(): return
	# Pale glass ribbons sit behind the actual wind particles. Soft cutoffs
	# make the airflow gather at the bottom and disperse at the top.
	var count := clampi(roundi(draught.size.x / 14.0),9,24)
	var phase := draught.position.dot(Vector2(.013,.007))
	var rate := clampf(305.0/draught.size.y,.3,.73)
	for i in count:
		var k := (i+.5)/count
		var side := k-.5
		var f := fposmod(phase+i*.382+t*rate*(.88+.089*(i%4)),1.25)
		var pts := PackedVector2Array()
		var inner := PackedColorArray()
		var outer := PackedColorArray()
		var width := 1.0+float(i%3)
		for j in 12:
			var alt := f-.018*j
			var fade := clampf(alt*8,0,1)*clampf((1-alt)*8,0,1)
			var center := draught.get_center().x
			var x := center+side*draught.size.x*(.96-.14*cos(alt*8+t*1.8+phase))+sin(t*2.3-alt*19+i+phase)*7
			x = clampf(x,draught.position.x+2,draught.end.x-2)
			var pos := Vector2(x,draught.end.y-alt*draught.size.y)
			var glow := fade*sin(PI*j/11.0)
			pts.append(pos)
			outer.append(Color(.11,.64,.71,glow*.20))
			inner.append(Color(.89,1,.98,glow*.77))
		draw_polyline_colors(pts,outer,width*3.8,true)
		draw_polyline_colors(pts,inner,width,true)

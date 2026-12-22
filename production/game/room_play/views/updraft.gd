extends Node2D
## Accent the two upward columns without obscuring the native wind particles.
var zone: WorldEnvironmentZone

func _ready() -> void:
	zone = get_parent()
	show_behind_parent = true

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

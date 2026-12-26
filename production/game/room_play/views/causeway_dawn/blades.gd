extends "res://rooms/plains/p06/visual/paint.gd"
## The existing embedded thorn tiles remain the dark row behind these
## broad burnished facets. The tip and heels stay within the same strip.
## Let only the nearest facets recede on contact, never tint the player.
var bed: Rect2
var hero: Node2D
var contact := Vector2.INF
var cuts := preload("strokes.gd").new()
var columns := PackedFloat32Array()

func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(hero): return
	var foot := hero.position+Vector2(0,12)
	var near := foot if bed.grow(32).has_point(foot) else Vector2.INF
	if contact==near: return
	contact = near
	queue_redraw()

func _draw() -> void:
	if columns.is_empty(): _forge()
	var tint := cuts.colors
	if contact.is_finite():
		tint = tint.duplicate()
		var range_y := maxf(0.,bed.position.y-contact.y)
		@warning_ignore("integer_division")
		var stride := tint.size()/columns.size()
		for i in columns.size():
			var dist := maxf(range_y,absf(contact.x-columns[i]))
			if dist>=29: continue
			var opacity := .11+.89*smoothstep(11.,29.,dist)
			for j in range(i*stride,(i+1)*stride):
				tint[j].a *= opacity
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),cuts.indices,cuts.vertices,tint)

# Every tooth has the same number of burnished facets. Keep its shape
# permanently and vary only its alpha as the character passes.
func p(points,ink):
	cuts.mark(points,co(ink))

func _facet(points: PackedVector2Array,tones: PackedColorArray) -> void:
	var n := cuts.vertices.size()
	for index in Geometry2D.triangulate_polygon(points): cuts.indices.append(n+index)
	cuts.vertices.append_array(points)
	cuts.colors.append_array(tones)

func _forge() -> void:
	var count := maxi(3,roundi(bed.size.x/22.))
	var step := bed.size.x/count
	var h := bed.size.y
	rng.seed = int(bed.position.x)
	for j in count:
		var base := Vector2(bed.position.x+(j+.5)*step,bed.end.y)
		columns.append(base.x)
		var bias: float = r(-.12,.13)
		var cut: float = r(.07,.16) if j%3==1 else r(0,.04)
		var tip := base+Vector2(step*bias,-h*(1.-cut)+.35)
		var shoulder := base+Vector2(-step*.34,-h*.31)
		var knee := base+Vector2(step*.31,-h*.27)
		var left := base-Vector2(step*.47,1)
		var right := base+Vector2(step*.47,-1)
		var ridge := base+Vector2(-step*.08,-3.1)
		var glow: Color = mix("dc533a","ff9764",r(.12,.8))
		var bronze := Color("81303c")
		var dark := Color("421d32")
		var cold := Color("283047")
		var warm := glow
		_facet([left,shoulder,tip,ridge],[dark,bronze,warm,bronze])
		_facet([ridge,tip,knee,right],[dark,cold,cold,dark])
		beam(shoulder,tip,1.23,Color("ffb76b"))
		beam(ridge,tip,1.13,warm)
		beam(knee,tip,.91,Color("333045"))
		beam(shoulder.lerp(tip,.54),tip,.81,Color("ffe7ae"))
		slash(left+Vector2(1,-1),ridge,1.65,dark)
		slash(knee+Vector2(-2,-1),tip.lerp(knee,.43),.85,Color("678291",.81))

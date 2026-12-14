extends SceneTree
## Pack the three transparent sprites onto a 2-world-unit pixel grid.
func _initialize() -> void:
	var sheet := Image.load_from_file(get_script().resource_path.get_base_dir()+"/source.png")
	if not sheet or sheet.get_size()!=Vector2i(1219,1290):
		quit(1)
		return
	var atlas := {
		"bellhall": [Rect2i(0,0,1219,810), Vector2i(964,640)],
		"station": [Rect2i(0,868,571,416), Vector2i(406,296)],
		"smith": [Rect2i(580,942,639,342), Vector2i(460,246)],
	}
	for id: String in atlas:
		var piece := sheet.get_region(atlas[id][0])
		var size: Vector2i = atlas[id][1]
		piece.resize(size.x/2,size.y/2,Image.INTERPOLATE_LANCZOS)
		piece.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
		if piece.save_webp("res://assets/scenery/p08_mill/"+id+".webp",false)!=OK:
			quit(1)
			return
	var arches := Image.load_from_file(get_script().resource_path.get_base_dir()+"/arches.png")
	if not arches:
		quit(1)
		return
	arches.resize(756,414,Image.INTERPOLATE_LANCZOS)
	arches.resize(1512,828,Image.INTERPOLATE_NEAREST)
	quit(arches.save_webp("res://assets/scenery/p08_mill/arcade.webp",false))

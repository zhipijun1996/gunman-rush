extends SceneTree
## Run via tools/v46_art/check.py. Sources stay outside exported builds.
const Stage := preload("res://game/presentation/world/scenic_layers.gd")
var stage := Stage.new()
var errors := 0
var layers := {}
var spec: Dictionary
var sources := {}
var sprites := {}
var output := ""

func _initialize() -> void:
	run.call_deferred()

func expect(value: bool, label: String) -> void:
	if not value:
		errors += 1
		printerr("FAIL ", label)

func line(parent: Node, points: PackedVector2Array, color: Color, width: float) -> void:
	var stroke := Line2D.new()
	stroke.points = points
	stroke.default_color = color
	stroke.width = width
	stroke.antialiased = true
	parent.add_child(stroke)

func rig() -> void:
	var frame := Node2D.new()
	frame.z_index = 25
	stage.track(frame, Vector2.ZERO, 1.0)
	var rope := PackedVector2Array()
	for p in spec.cable:
		rope.append(Vector2(p[0],p[1]))
	for i in [0,2]:
		var beam := rope.slice(i,i+2)
		line(frame, beam, Color("362b25"), 7)
		line(frame, beam, Color("946037"), 5)
		line(frame, beam, Color("d1964e"), 1)
		var x: float = beam[0].x
		var side := -1 if i==0 else 1
		var brace := PackedVector2Array([Vector2(x,beam[0 if i==0 else 1].y-23),Vector2(x+side*22,beam[0 if i==0 else 1].y)])
		line(frame,brace,Color("482e23"),5.5)
		line(frame,brace,Color("a46a35"),2.6)
		line(frame,[Vector2(x-4,211),Vector2(x+4,211)],Color("442819"),3)
		for h in [3,8,beam[0].distance_to(beam[1])-4]:
			var p := Vector2(beam[0].x,213+h)
			line(frame,[p-Vector2(4,0),p+Vector2(4,0)],Color("49382b"),2.5)
			line(frame,[p-Vector2(2,0),p+Vector2(2,0)],Color("d4a457"),1)
	var cable := rope.slice(1,3)
	line(frame,cable,Color("322927"),2.5)
	line(frame,cable,Color("fbd487"),0.8)
	for id in ["courier","weevil"]:
		var p: Array = spec.feet[id]
		var shadow := Polygon2D.new()
		var points := PackedVector2Array()
		for i in 32:
			var v := Vector2.from_angle(i * TAU / 32)
			points.append(Vector2(p[0],p[1]) + v * Vector2(15,2))
		shadow.polygon = points
		shadow.color = Color(0.12,0.06,0.08,0.58)
		frame.add_child(shadow)
	layers.rig = frame

func guides() -> void:
	var layer := Node2D.new()
	layer.z_index = 80
	stage.track(layer,Vector2.ZERO,1)
	for span in spec.ledges:
		var points := PackedVector2Array([Vector2(span[0],span[2]), Vector2(span[1],span[2])])
		line(layer,points, Color("062729"),4)
		line(layer,points, Color("49ffb6"),2)
	var shape := (load("res://game/player/player.tscn") as PackedScene).instantiate()
	var size: Vector2 = shape.get_node("CollisionShape2D").shape.size
	shape.free()
	var feet: Array = spec.feet.courier
	var bottom := Vector2(feet[0],feet[1])
	var a := bottom - Vector2(size.x/2,0)
	var b := bottom + Vector2(size.x/2,0)
	line(layer, [a,b,b-Vector2(0,size.y),a-Vector2(0,size.y),a],Color("ff3963"),1.6)
	layers.guides = layer

func alpha_at(id: String, x: float, y: float) -> float:
	var sprite: Sprite2D = sprites[id]
	var source: Image = sources[sprite.texture.resource_name]
	var local := sprite.to_local(stage.to_global(Vector2(x,y)))
	if sprite.region_enabled:
		local += sprite.region_rect.position
	if Rect2(Vector2.ZERO,source.get_size()).has_point(local):
		return source.get_pixel(int(local.x),int(local.y)).a
	return 0.0

func validate() -> void:
	for offset: int in [-int(spec.travel),0,int(spec.travel)]:
		stage.set_displacement(Vector2(offset,0))
		for span in spec.ledges:
			for x in range(int(span[0])+4,int(span[1])-2,4):
				expect(alpha_at(span[3], x-offset, span[2]+2) > .65, "unsupported lip %s at %d" % [span[3],x])
		for id: String in spec.feet:
			var point: Array = spec.feet[id]
			var depth: float = sprites[id].get_meta("depth")
			var x: float = point[0] - offset * depth
			var y: float = point[1]
			expect(alpha_at("shore", x, y+2) > .8, "missing footing " + id)
			if id == "mill":
				for dx in [-55,0,55]:
					expect(alpha_at(id,x+dx,y+2) > .6 and alpha_at("shore",x+dx,y+2) > .6, "foundation gap")
				continue
			var touches := false
			for col in range(-8,9):
				if alpha_at(id,x+col,y-1) > .6:
					touches = true
			expect(touches, "floating object " + id)
		for i in [0,3]:
			var foot: Array = spec.cable[i]
			expect(alpha_at("shore",foot[0]-offset,foot[1]+2) > .8,"unsupported pole")
		for x in [0,799]:
			for y in [0,449]:
				expect(alpha_at("sky", x, y) > .99,"backdrop edge")
	stage.set_displacement(Vector2.ZERO)

func capture(label: String, order: int, shift := 0) -> void:
	for layer: Node2D in layers.values():
		layer.visible = layer.z_index <= order
	stage.set_displacement(Vector2(shift,0))
	await process_frame
	await RenderingServer.frame_post_draw
	var rendered := root.get_texture().get_image()
	expect(rendered.get_size() == Vector2i(1280,720), "capture resolution")
	expect(rendered.save_webp(output.path_join(label+".webp"), true, .94)==OK,"capture "+label)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		quit(1)
		return
	var base := args[0]
	spec = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("study.json")))
	var zoom: float = JSON.parse_string(FileAccess.get_file_as_string("res://config/world_camera.json")).zoom
	stage.scale = Vector2.ONE * zoom
	root.add_child(stage)
	expect(Vector2(spec.view[0],spec.view[1])*zoom==Vector2(1280,720),"production view changed")
	var textures := {}
	for key: String in spec.images:
		var data := Image.load_from_file(base.path_join("sources/"+key+".png"))
		if not data:
			quit(1)
			return
		sources[key] = data
		var dims: Array = spec.images[key]
		expect(data.get_size()==Vector2i(dims[0],dims[1]),"dimensions "+key)
		data.generate_mipmaps()
		var texture := ImageTexture.create_from_image(data)
		texture.resource_name = key
		textures[key] = texture
	for i in spec.layers.size():
		var item: Dictionary = spec.layers[i]
		var sprite := stage.place(item,textures[item.texture],i*10)
		sprite.set_meta("depth",item.depth)
		sprites[item.id] = sprite
		layers[item.id] = sprite
	rig()
	guides()
	validate()
	if args.size() == 2:
		output = args[1]
		await capture("sky",0)
		await capture("mill",10)
		await capture("shore",20)
		await capture("rig",30)
		await capture("cast",50)
		await capture("guides",80)
		await capture("west",50,-int(spec.travel))
		await capture("east",50,int(spec.travel))
	print("V46 ART failures=",errors," layers=",layers.size()," positions=3")
	stage.free()
	quit(1 if errors else 0)

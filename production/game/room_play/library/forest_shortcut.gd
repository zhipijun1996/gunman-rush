extends Node2D
# V45 seam x=0. F08's 90px handle offset and 54px inner face are measured
# from that seam. On the plains the visible jamb is inset by 30px.
signal notice(event: String)
const Dawn = preload("../views/dawn/room.gd")
const Jamb = preload("../views/dawn/western_jamb.gd")
var arch: Node2D
const LATCH := Vector2(-90,942)
const CLEAR := 116
const FLAG := "forest_slope_return_open"
var room: FixedWorldRoom
var session: OrdinaryRoomSession
var catalog: WorldContentCatalog
var path: String
var wall: StaticBody2D
var lift := 0
var travel := 0.0
var failed := false
var actor: PlayerMotor

func block(box: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = box.get_center()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = box.size
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	return body

# Closed world-side jamb. No forest simulation, profile or interactor.
func install_closed(host: OrdinaryRoomSession) -> void:
	session = host
	room = host.room
	actor = host.player
	_jamb()
	_bind_art()

func setup(owner_room: FixedWorldRoom, owner_session: OrdinaryRoomSession, locked: WorldContentCatalog, entry: String, file: String):
	room = owner_room
	session = owner_session
	catalog = locked
	path = file
	session.state.value.room = "F08" if entry=="left" else "P01"
	session.state.value.receipts = {}
	_jamb()
	block(Rect2(-640,960,640,15))

func _jamb() -> void:
	z_index = -3
	room.set_meta("left_open",false)
	block(Rect2(-54,625,84,219))
	wall = block(Rect2(-54,844,84,CLEAR))

func bind_actor():
	actor = session.player
	_bind_art()
	session.controller.interact_requested.connect(interact)
	if not session.state.value.has("flags"): session.state.value.flags=[]
	if room.get_meta("entry")=="wake" or path.is_empty() or not FileAccess.file_exists(path): return
	var from_disk = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not from_disk is Dictionary or from_disk.get("format")!="room-play-d223-v1" or from_disk.get("from")!="F08": return
	var row: Dictionary = catalog.lookup("doors","d223").row
	var receipt = from_disk.get(FLAG)
	if not receipt is Dictionary or receipt.get("source")!=FLAG or receipt.get("source_hash")!=MetaSaveService.canonical_json(row).sha256_text() or receipt.get("revision")!=1: return
	for side in ["F08","P01"]:
		if not catalog.passage_access(side,"d223",[FLAG]).get("matches",false): return
	session.state.value.receipts[FLAG]=receipt
	session.state.value.flags.append(FLAG)
	room.set_meta("left_open",true)
	travel=1
	pose()
	notice.emit("d223_read")

func persist(receipt: Dictionary) -> bool:
	if path.is_empty(): return true
	var file := FileAccess.open(path+".part",FileAccess.WRITE)
	if not file: return false
	var payload := JSON.stringify({"format":"room-play-d223-v1","from":"F08",FLAG:receipt})
	file.store_string(payload)
	file.close()
	if FileAccess.get_file_as_string(path+".part")!=payload: return false
	return DirAccess.rename_absolute(path+".part",path)==OK

func at_latch() -> bool:
	return session.state.value.room=="F08" and actor.position.distance_squared_to(LATCH)<=2500.0

func interact():
	if room.get_meta("left_open") or not at_latch() or not actor.is_on_floor(): return
	if not session.lifetime.active or not session.controller.active or session.controller.has_pending_damage(): return
	var next := catalog.shortcut_candidate(session.state,"F08","d223")
	if next.is_empty(): return
	failed = not persist(next.receipts[FLAG])
	if failed:
		notice.emit("d223_write_failed")
		return
	session.state.value=next
	room.set_meta("left_open",true)
	notice.emit("d223_release")

func pose():
	lift=roundi(CLEAR*smoothstep(.18,1.0,travel))
	wall.position.y=902-lift
	wall.collision_layer=0 if travel>=1 else 1
	if arch: arch.queue_redraw()

func _physics_process(delta: float):
	if catalog == null:
		queue_redraw() # Closed approach caption only.
		return
	if room.get_meta("left_open") and travel<1:
		travel=minf(1,travel+delta/.4)
		pose()
		if travel==1: notice.emit("d223_raised")
	if session.state.value.room=="F08" and actor.position.x>=0:
		session.state.value.room="P01"
		notice.emit("d223_east")
	elif session.state.value.room=="P01" and actor.position.x<0:
		session.state.value.room="F08"
		notice.emit("d223_west")
	queue_redraw()

# In the legacy host the gate precedes PlayScenery, so bind after the
# actor arrives. The world host installs its closed gate at that same stage.
func _bind_art() -> void:
	if room.room_id != "P01": return
	var dawn := room.get_node_or_null("PlayScenery") as Dawn
	if not dawn: return
	arch = Node2D.new()
	arch.show_behind_parent = true
	arch.texture_filter = dawn.texture_filter
	arch.draw.connect(_paint_arch)
	add_child(arch)
	dawn.visibility_changed.connect(_select_art.bind(dawn))
	_select_art(dawn)

func _select_art(dawn: Dawn) -> void:
	arch.visible = dawn.visible
	if arch.visible: arch.queue_redraw()
	queue_redraw()

func _paint_arch() -> void:
	_forest(arch)
	Jamb.paint(arch,lift,travel)

func slab(x:float,y:float,w:float,h:float,c:String, pen:Node2D=self):
	if h>0 and w>0: pen.draw_rect(Rect2(x,y,w,h),Color(c))

func form(v: Array,c: String, pen:Node2D=self):
	var p := PackedVector2Array()
	for i in range(0,v.size(),2): p.append(Vector2(v[i],v[i+1]))
	pen.draw_colored_polygon(p,Color(c))

# Beside the chimes, clear of a jump from the step. As the camera drops
# into the hollow, keep the plate below the two HUD rows. The legacy
# camera crops wide views vertically and only has hearts at the far left.
func _plains_caption() -> Vector2:
	var inset := Vector2(144,12) if catalog else Vector2(0,128)
	var edge := get_global_transform_with_canvas().affine_inverse() * (get_viewport_rect().position + inset)
	return Vector2(maxf(176,edge.x)+8,maxf(714,edge.y)+20)

func caption(x:float, y:float, message:String):
	var font := EquipmentMenu.UI_FONT
	var size := 16
	var width := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	slab(x-8,y-20,width+16,28,"182b36f0")
	slab(x-7,y-19,width+14,1,"6d938c")
	draw_string(font,Vector2(x,y),message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("d0e5d6"))

func _forest(pen: Node2D) -> void:
	# A cool, shaded arrival strip, never a second playable room.
	slab(-640,625,640,335,"799a8e",pen)
	for i in range(9):
		var x: int = -640+i*73
		form([x,625,x+49,625,x+25,802,x+34,941,x+53,960,x-17,960,x+3,926,x+8,785],"668776",pen)
		form([x+18,812,x+72,737,x+59,768,x+13,853],"668776",pen)
	for x in [-563,-374,-262,-115]:
		form([x-26,625,x+24,625,x+19,796,x+30,938,x+60,960,x-28,960,x,919,x-4,749],"455e56",pen)
		form([x,889,x-52,799,x,848],"455e56",pen)
	slab(-640,960,640,15,"344a47",pen)
	slab(-640,960,640,4,"a7b885",pen)
	slab(-85,844,86,116,"213e42",pen)

func _study() -> void:
	# Recess close to the player stays walkable up to the jamb.
	slab(0,625,138,335-lift,"324b55")
	form([138,625,175,625,175,960-lift,138,960-lift],"49636b")
	for ix in range(0,175,32):
		slab(ix,625,3,335-lift,"293e4c68")
	for iy in [688,771,855,925]:
		slab(0,iy,175,mini(2,960-lift-iy),"22384060")
	if lift>0:
		slab(-85,960-lift,86,lift,"76988a")
		# Continue the valley under the raised lintel, all the way to the seam.
		# Only the forest-side shadows remain behind the handle.
		for ix in [-49,-11]:
			slab(ix,960-lift,5,lift,"4667613a")
	# The grille itself occupies the whole seam. Its bottom always follows
	# the collider, including during the first few frames of a moving lift.
	var bottom := 960-lift
	slab(-54,844,84,bottom-844,"172735")
	for x in [-51,-30,-9,12]:
		slab(x,844,17,bottom-844,"584b46")
		slab(x,844,4,bottom-844,"887059")
		slab(x+13,844,2,bottom-844,"3d3a38")
	for band in [15,65,103]:
		var y: int = bottom-band
		slab(-55,y,85,14,"1b2832")
		slab(-55,y,85,3,"637778")
		for x in [-48,-19,18]:
			slab(x,y+5,5,5,"807e66")
	if lift<CLEAR:
		slab(28,844,2,bottom-844,"b69f71")
		var bolt := smoothstep(0,.2,travel)
		slab(-59-88*bolt,882,86,22,"13252f")
		slab(-57-88*bolt,884,82,14,"917859")
		slab(-57-88*bolt,884,82,3,"c4af88")
		slab(7,878-lift,11,30,"2b3b44")
		slab(8,879-lift,3,28,"758281")
	# Distinct arch of mossy roots, with three unequal green chimes.
	slab(-54,625,84,219,"1a2f38")
	form([-105,625,75,625,35,721,81,773,91,804,35,778,29,822,-56,822,-70,766,-152,725,-71,736],"403e3b")
	form([-35,625,57,625,21,704,25,751,65,775,17,765,-15,818,2,757,-7,701],"665446")
	form([69,625,153,625,65,683,23,734,26,683],"775f4b")
	form([-47,698,-31,760,-21,768,-25,816,-33,776,-59,754],"81684e")
	form([-105,625,145,625,129,643,87,650,78,665,53,654,19,664,-18,653,-38,672,-43,649,-105,660],"4d664f")
	form([17,627,156,627,113,638,72,637,43,648],"889657")
	slab(-72,816,120,28,"172b39")
	slab(-68,819,112,14,"695747")
	slab(-68,820,112,3,"97856a")
	slab(-60,815,10,28,"334954")
	slab(18,815,10,28,"334954")
	for i in 3:
		var x := 112+i*15
		var y := 711+(i%2)*24+i*4
		draw_line(Vector2(x,625),Vector2(x,y),Color("283b3a"),2)
		form([x-3,y,x+3,y,x+7,y+19,x-7,y+19],"7ca69b")
		slab(x-7,y+16,14,4,"b7c7a1")
		slab(x-1,y+20,2,9,"b7c7a1")

func _draw():
	if arch and arch.visible:
		Jamb.chimes(self,room.get_meta("tick",0))
	else:
		_forest(self)
		_study()
	# Only the forest face has a working lever.
	slab(-99,878,37,82,"223537")
	slab(-96,880,30,76,"735a46")
	var hand := Vector2(-88,895)+Vector2(-29,-31).rotated(-1.3*smoothstep(0,.24,travel))
	draw_line(Vector2(-88,895),hand,Color("18272d"),12,true)
	draw_line(Vector2(-88,895),hand,Color("c5a36d"),6,true)
	slab(hand.x-9,hand.y-6,18,12,"ecd69a")
	if not room.get_meta("left_open"):
		if at_latch():
			caption(-188,822,"上划重试" if failed else "上划开闩")
		elif session.state.value.room=="P01" and actor.position.x<360:
			var anchor := _plains_caption()
			caption(anchor.x,anchor.y,"从森林侧开闩")

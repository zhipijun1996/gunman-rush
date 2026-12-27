extends Node2D
## Millworks read the same wheel, feed and gate as the colour study.
const Light = preload("res://rooms/plains/p06/visual/light.gd")
const Brass = preload("brass.gd")
const Deck = preload("deck.gd")
static var lamp: Texture2D
var drive: WorldOrbitDrive
var decks: Array[Deck] = []
var rotor := Node2D.new()
var base := preload("footing.gd").new()
var brace := preload("cradle.gd").new()
var crop := preload("harvest.gd").new()
var cargo := preload("bale.gd").new()
var release := preload("delivery.gd").new()
var wicket := preload("wicket.gd").new()

func bind_approach(s: OrdinaryRoomSession, study: Node2D) -> void:
	if not lamp:
		var light := Light.new()
		lamp = light._map(1)
		light.free()
	texture_filter = TEXTURE_FILTER_LINEAR
	drive = study.drive
	rotor.position = drive.position+Brass.HINGE
	base.center = rotor.position
	_mount(base,-46)
	crop.drive = drive
	_mount(crop,-39)
	crop.mount()
	_wheel()
	brace.center = rotor.position
	_mount(brace,-36)
	# The bundle passes behind the east bridge and the lip of the chute.
	cargo.feed = study.feed
	_mount(cargo,-31)
	release.study = study
	release.feed = study.feed
	_mount(release,-15)
	wicket.bind_latch(study.latch)
	_mount(wicket,-15)
	for board in drive.carriers:
		var deck := Deck.new()
		deck.size = board.platform_size
		decks.append(deck)
		_mount(deck,-14)
	var scenery := s.room.get_node("PlayScenery")
	scenery.view_changed.connect(_frame)
	# All parts remain available until the first camera or atlas update.
	_frame(FixedWorldProvider.rect(s.active_document.bounds))
	visibility_changed.connect(_refresh)
	_refresh()

# Use the exact view for moving parts. Only rebuild the bridge and stays
# as the view crosses a grid line. The extra margin covers antialiasing.
func _frame(rect: Rect2) -> void:
	crop.frame = rect
	var lo := (rect.position/64.).floor()*64.
	var hi := (rect.end/64.).ceil()*64.
	var window := Rect2(lo,hi-lo).grow(8.)
	base.frame = window
	brace.frame = window
	release.frame = window

func _mount(part: Brass, depth: int) -> void:
	part.halo = lamp
	part.z_index = depth
	add_child(part)

func _wheel() -> void:
	rotor.z_index = -40
	add_child(rotor)
	var sails := preload("vane.gd").new()
	sails.radius = drive.radius
	sails.count = drive.carriers.size()
	# Paint all eight pieces of linen once. The supersampled sheet keeps
	# their fine warp from sparkling as it crosses the sky at a shallow angle.
	var radius := drive.radius+12.
	var page := SubViewport.new()
	page.disable_3d = true
	page.transparent_bg = true
	page.size = Vector2i.ONE*roundi(radius*4.)
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(page)
	sails.position = Vector2(page.size)*.5
	sails.scale = 2.*Vector2.ONE
	page.add_child(sails)
	var rim := Sprite2D.new()
	rim.texture = page.get_texture()
	rim.scale = Vector2.ONE*.5
	var ink := CanvasItemMaterial.new()
	ink.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	rim.material = ink
	rotor.add_child(rim)

func _notification(what: int) -> void:
	if what==NOTIFICATION_PAUSED and drive:
		_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	if not is_visible_in_tree(): return
	rotor.rotation = (drive.carriers[0].position-drive.position).angle()
	for j in decks.size():
		decks[j].follow(drive.carriers[j],drive.position)
	crop.refresh()
	cargo.refresh()
	release.refresh()
	wicket.refresh()

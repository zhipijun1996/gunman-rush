extends Node2D
## Paint and contact observers live under PlayScenery so the study never
## inherits a lamp, spore or second set of footsteps from the formal view.
const Cap := preload("profile.gd")
const Crown := preload("crown.gd")
const Stipe := preload("stipe.gd")
var caps: Array[Cap] = []
var glow: Texture2D
var contact := preload("contact.gd").new()
var drift := preload("drift.gd").new()
var sheen := preload("sheen.gd").new()
var lamps := preload("lamps.gd").new()

func setup(data: Dictionary, options: Dictionary) -> void:
	glow = options.halo
	var solids: Dictionary = data.entities
	_grow(solids.wide_cap,Vector2(1446,559),62.,1.,34)
	_grow(solids.east_cap,Vector2(1779,560),-15.,.52,23)
	_grow(solids.west_cap,Vector2(307,719),-30.,.09,26)
	_grow(solids.small_cap,Vector2(545,750),18.,.32,17)
	drift.contact = contact
	drift.caps = caps
	sheen.contact = contact
	sheen.caps = caps
	_place(drift,4)
	lamps.contact = contact
	_place(lamps,4)
	_place(sheen,8)
	_place(contact,9)

func _grow(shelf: Dictionary, root: Vector2, bend: float, heat: float, folds: int) -> void:
	var cap := Cap.new(shelf.properties.points,root,bend,heat,folds)
	caps.append(cap)
	var stalk := Stipe.new()
	stalk.cap = cap
	_place(stalk,3)
	var crown := Crown.new()
	crown.cap = cap
	_place(crown,8)

func _place(layer: Node2D, depth: int) -> void:
	layer.halo = glow
	layer.z_index = depth
	add_child(layer)

func observe(room,player,controller,data) -> void:
	contact.watch(room,player,controller,data)

func sample(rect: Rect2, time: float) -> void:
	drift.sample(rect,time)
	lamps.sample(rect,time)
	sheen.sample(rect,time)
	contact.sample(rect,time)

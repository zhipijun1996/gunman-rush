extends Node2D
## Local presentation only. Every change of street or interior gets a fresh view.
const People = preload("town/people.gd")
const Street = preload("town/street.gd")
const Walks = preload("town/walks.gd")
const Hoist = preload("town/hoist.gd")
const Breeze = preload("town/breeze.gd")
var setting := preload("town/finished/room.gd").new()
var study := Node2D.new()

func attach(s: OrdinaryRoomSession) -> void:
	study.name = "Study"
	study.hide()
	add_child(study)
	setting.name = "Finished"
	add_child(setting)
	setting.attach(s)
	if s.interior_id.is_empty():
		var street := Street.new()
		var walks := Walks.new()
		street.z_index = -10
		walks.z_index = -4
		for layer in [street,walks]:
			layer.session = s
			study.add_child(layer)
			s.state.committed.connect(func(_revision: int): layer.queue_redraw())
		var car := Hoist.new()
		var air := Breeze.new()
		car.z_index = -3
		air.z_index = -6
		for layer in [car,air]:
			layer.session = s
			study.add_child(layer)
	# Generic merchant icons and posts are superseded by this view. Their
	# parent marker remains the live proximity and service gate.
	if s.content_sites:
		var menu := s.content_sites.menu
		if menu:
			# The indoor counter can switch from choices to dialogue without
			# hiding the panel. Keep watching its label while play is paused.
			menu.panel.visibility_changed.connect(_directions.bind(menu))
			get_tree().process_frame.connect(_directions.bind(menu))
		for marker: Node2D in s.content_sites.markers.values():
			for icon in marker.get_children():
				if icon is CanvasItem: icon.hide()
	var people := People.new()
	people.z_index = -2
	study.add_child(people)
	people.attach(s)

func select(geometry: bool) -> void:
	setting.visible = not geometry
	study.visible = geometry

# Change only the displayed directions. The original event row also signs
# the receipt, and the same sign can be read again from the locked catalog.
func _directions(menu: WorldContentMenu) -> void:
	if not menu.visible_panel(): return
	var label := menu.message
	if not "外阶" in label.text: return
	label.text = label.text.replace("沿北边外阶上去","坐北边那只红篷吊篮上去") \
		.replace("沿北侧外阶上观景台","坐北侧的红篷吊篮上观景台")

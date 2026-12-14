
func _review_start() -> void:
	_review_callback = JavaScriptBridge.create_callback(_review_jump)
	JavaScriptBridge.get_interface("window").jumpReview = _review_callback
	_review_jump([JavaScriptBridge.eval("new URLSearchParams(location.search).get('room')",true)])

var _review_callback: JavaScriptObject

func _review_jump(args: Array) -> void:
	var id := str(args[0])
	if not id in ["P01","P02","P03","P08","P09","F08"]: return
	if world != null: _release_world()
	storage = FreshSlot.new()
	_start(true)
	if world == null: return
	var edge := str({"P01":"d223","F08":"d223","P08":"d008","P09":"d008"}.get(id,""))
	world.active.state.value.flags.append("gun")
	if id == "P01": world.enter_room("P02","")
	world.enter_room(id,edge)
	if not world.last_error.is_empty():
		push_error(world.last_error)
		return
	var s := world.active
	if not edge.is_empty():
		s.player.reset_at(FixedWorldProvider.point(world.active_doc.exits[edge].spawn))
	else:
		var target: EnemyActor = s.room.enemies["grass_verge_grub" if id=="P02" else "ridge_watch_sentry"]
		s.player.reset_at(target.motor.position + Vector2(-68,-6))
		var meter := JavaScriptBridge.get_interface("window")
		meter.showHealth(int(target.health.current))
		target.damageable.damaged.connect(func(_event): meter.showHealth(int(target.health.current)))
	s.camera.reset_view()
	print("REVIEW ",s.room.room_id," ",world.last_error," ",s.player.position," ATK ",s.player.tuning.projectile_damage)

extends "res://tests/plains_roof_driver.gd"
## Connect real finger input to two adjoining room candidates.
static func project_folder() -> String:
	return ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()

static func candidates() -> String:
	return project_folder().path_join("docs/project/worklines/room_rebuild/rooms/drafts")

class CandidateHost extends WorldGameHost:
	func read_destination(id: String) -> Dictionary:
		if id in ["P13", "P15"]:
			var folder := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
			return WorldRoomDocument.read(folder.path_join("docs/project/worklines/room_rebuild/rooms/drafts/"+id+"-candidate.json"))
		return super.read_destination(id)

var tracer: Node
var mode: String
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	pass

func begin(id:String, neighbor:String, edge:String, exit_edge:String) -> bool:
	mode=OS.get_cmdline_user_args()[0]
	working_room=id
	configure_capture()
	var store:=PlayableWorldSave.new()
	store.configure_world(slot,false)
	host=CandidateHost.new()
	host.storage=store
	host.room_changed.connect(rebind)
	root.add_child(host)
	await ticks(8)
	await preload("res://tests/plains_start_input.gd").take_ground_gun(host)
	if not gain("W"): return proof(false,"restore previous wall-climb unlock")
	host.enter_room(neighbor,edge)
	await ticks(10)
	tracer=load(project_folder().path_join("tools/room_review/candidate_route_trace.gd")).new()
	host.add_child(tracer)
	var output:=OS.get_environment("QUARRY_TRACE")
	if output.is_empty(): return proof(false,"set QUARRY_TRACE to an unused JSON file")
	var armed:int=tracer.arm(host,id,edge,candidates().path_join(id+"-candidate.json"),output,exit_edge)
	if not proof(armed==OK,"arm trace before crossing "+neighbor+"/"+edge):return false
	record("whole")
	match neighbor:
		"P03": touch.move(1)
		"P14": touch.move(-1)
		"P15","M01": touch.jump(true)
		"P13":
			if not await walk(842): return proof(false,"approach P13 hatch")
	if not proof(await cross(id,edge),"enter "+id+" through physical "+edge):return false
	return true

func land(x:float,y:float,label:String) -> bool:
	return proof(await walk(x) and await stand(y),label+" "+str(Vector2(x,y)))

func leap(x:float,y:float,shot:Vector2,label:String,delay:=14) -> bool:
	return proof(await jump(x,y,shot,delay),label+" "+str(Vector2(x,y)))

func fire_at(id:String) -> bool:
	var actor=host.active.room.enemies[id]
	var p=host.active.player
	for i in 15:
		if actor.health.terminal: break
		var target:Vector2=actor.motor.position
		var visual=p.get_node("CourierVisual")
		var aim:Vector2=visual.muzzle_position(p.position.direction_to(target)).direction_to(target)
		touch.move(signf(target.x-p.position.x))
		touch.fire(aim)
		await ticks(18)
		touch.move(0)
		await ticks(5)
	return proof(actor.health.terminal,"clear "+id+"; position "+str(p.position))

func leave(id:String,edge:String,direction:int) -> bool:
	var ok:=await side(id,edge,direction) if direction!=0 else await cross(id,edge)
	return proof(ok and tracer.status=="complete","normal exit to "+id+"/"+edge+" with uninterrupted trace")

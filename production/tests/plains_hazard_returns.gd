extends "res://tests/world_terrain_return.gd"
## Exercise the entry fallback in the plains before a local refuge
## has been touched. Use the shipped damage policy, pause and checkpoint.
func run() -> void:
	for id: String in ["P03","P05","P06","P10","P12","P19"]:
		var doc := WorldRoomDocument.read("res://rooms/world/"+id+".json")
		for edge: String in doc.exits:
			host = Host.new()
			slot = Store.new()
			host.storage = slot
			root.add_child(host)
			host.enter_room(id,edge)
			await ticks(16)
			var s := host.active
			var label := id+" "+edge
			check(s.room.room_id==id and host.last_error.is_empty(),label+" load "+host.last_error)
			if s.room.room_id==id:
				var hp := s.controller.actor_resources.health.current
				var danger := Vector2.ZERO
				for row: Dictionary in doc.entities.values():
					if row.definition_id.begins_with("hazard."):
						danger = FixedWorldProvider.rect(row.properties.bounds).get_center()
						break
				if id=="P06":
					# The beetle is a stepping stone now. Check the real shell
					# collision first, then inject only the return request.
					check(danger==Vector2.ZERO,label+" no residual spike strip")
					s.player.reset_at(Vector2(2100,1318))
					await ticks(12)
					check(s.player.is_on_floor() and absf(s.player.position.y-1320)<1 and s.controller.actor_resources.health.current==hp,label+" safe beetle perch")
				else:
					s.player.reset_at(danger)
				s.recovery.selected = {}
				if id in ["P03","P06"]:
					# The retracting grate cycles independently of arrival.
					check(hit_again(label),label+" accept damage")
				else:
					await ticks(5)
					check(host.terrain_return!=null,label+" actual spike contact")
				await ticks(95)
				check(host.terrain_return==null and not paused and s.controller.active and s.player.is_on_floor() and s.controller.actor_resources.health.current==hp-1,label+" return "+host.last_error+" at "+str(s.player.position)+" entry "+str(s.recovery.entry_point))
			if host.terrain_return!=null: host.terrain_return.cancel()
			await s.audio_service.shutdown()
			host.free()
			await ticks(2)
	print("PLAINS HAZARD RETURNS failures=",failures," checks=",checks)
	quit(1 if failures else 0)

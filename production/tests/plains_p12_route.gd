extends "res://tests/plains_roof_driver.gd"
## Shared touch route for P12 and the town/inspection story regression.

func p12_south_to_shore() -> bool:
	if not await stand(2226) or not await walk(1092) or not await jump(966, 2117): return false
	await ticks(22)
	return await jump(790, 1872, Vector2(.24, .971), 22)

func p12_ring_bridge(index: int) -> bool:
	var session := host.active
	var bell := session.room.element_runtime.nodes["bridge/bell"] as WorldElementSwitch
	var name := "bridge/bridge_a" if index == 0 else "bridge/bridge_b"
	var bridge := session.room.element_runtime.nodes[name] as WorldRotatingBeam
	var aim := bell.position
	if session.player.position.x > 1390: aim = bell.access_points[-1]
	for trial in [Vector2.ZERO, Vector2(-8, 0), Vector2(8, 0)]:
		if bridge.pose == 0: return true
		touch.fire(aim - session.player.position + trial)
		await ticks(49)
	print("P12 switch pose=",bridge.pose," target=",index," player=",session.player.position," rings=",bell.open_count)
	return bridge.pose == 0

func p12_shore_to_bridge() -> bool:
	if not await jump(937, 1812) or not await jump(1015, 1826): return false
	if not await p12_ring_bridge(1) or not await walk(1016): return false
	if not await jump(1082,1722): return false
	await ticks(4)
	return await jump(1163, 1709) and await walk(1256)

func p12_bridge_to_door() -> bool:
	return await jump(1450, 1722, Vector2.LEFT, 7) and await walk(1908) and await stand(1722)

func p12_enter_tower() -> bool:
	if not await stand(1722): return false
	await use_chest()
	return await cross("Z01","d246") and await stand(2250)

func p12_leave_tower() -> bool:
	if not await walk(170) or not await stand(2250): return false
	await use_chest()
	var crossed := await cross("P12","d246")
	print("P12 return landed ",host.active.player.position," settled=",crossed," floor=",host.active.player.is_on_floor())
	return crossed and await stand(1722)

func p12_door_to_shore() -> bool:
	await ticks(5)
	if not await walk(1510): return false
	var bridge := host.active.room.element_runtime.nodes["bridge/bridge_b"] as WorldRotatingBeam
	if bridge.pose != 0 and not await p12_ring_bridge(1): return false
	if not await walk(1469) or not await stand(1722): return false
	var cleared := await jump(1217, 1709, Vector2(.94,.34), 10)
	print("P12 return lip landing ",host.active.player.position," cleared=",cleared," hp=",host.active.controller.actor_resources.health.current)
	if not cleared or not await jump(1060, 1722) or not await walk(1016) or not await stand(1826): return false
	if not await p12_ring_bridge(0): return false
	return await jump(944,1812) and await jump(796,1872)

func p12_return_south() -> bool:
	return await walk(912) and await stand(2117) and await walk(1126) and await stand(2226)

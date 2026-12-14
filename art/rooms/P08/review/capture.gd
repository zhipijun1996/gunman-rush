extends "res://tests/plains_p08.gd"
## Join the two town elevations in normal gameplay. Pass --frames=/absolute/path
## and --clip=street or --clip=well when running with a display.

func at(x: float, y: float, label: String) -> bool:
	var grounded := await walk(x) and await stand(y)
	return proof(grounded, label + " " + str(host.active.player.position))

func market() -> void:
	working_room = "P08"
	configure_capture()
	if not proof(await side("P08", "d007", 1) and await stand(850), "arrive from P07"):
		return
	record("street")
	await ticks(18)
	if not await at(570, 850, "west station threshold"): return
	await ticks(12)
	if not await at(1250, 850, "wooden stair opening"): return
	if not await at(1830, 850, "Mira's shop threshold"): return
	await ticks(12)
	if not await at(2380, 850, "east workshop"): return
	await ticks(12)
	if not await at(1720, 850, "gallery grate"): return
	await descend()
	if not proof(await stand(1042), "land in the supper court"): return
	await ticks(18)
	record("well")
	await ticks(10)
	if not await at(925, 1042, "leave the supper court"): return
	await descend()
	for landing: Vector2 in [Vector2(898,1089), Vector2(1105,1267), Vector2(920,1448), Vector2(1084,1659)]:
		if not await at(landing.x, landing.y, "descend the garden"): return
	await ticks(24)
	# Release the stick at the mouth so a rollback does not start another fall.
	if not proof(await walk(host.active_doc.exits.d400.point[0]), "step off the shoulder into d400"): return
	await ticks(50)
	if not proof(host.active.room.room_id == "P08" and "米拉" in host.notice.text and await stand(1659), "locked d400 names Mira and returns to the shaft landing"):
		return
	await ticks(68)
	record("")
	if not proof(await climb_cellar(), "climb back to the courtyard"): return
	proof(await enter_stair(1010) and await walk(1328) and await stand(850), "return to the street")

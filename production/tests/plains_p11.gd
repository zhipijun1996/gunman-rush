extends "res://tests/plains_roof_driver.gd"
func _initialize() -> void:
	run.call_deferred()

func route() -> void:
	if not await prepare("P11","d013"):return
	if not proof(await side("P12","d013",1) and await stand(1550) and await side("P11","d013",-1),"walk both directions across the clock lookout seam"):return
	if not proof(await stand(750) and await walk(2410),"walk west from the watchtower along the occupied eaves"):return
	if not proof(await jump(2270,695) and await walk(2183) and await jump(2070,650),"hop the two low roof joints"):return
	if not proof(await walk(1915) and await jump(1830,627),"reach the windward end of the ridge"):return
	record("shelter")
	if not proof(await walk(1618) and await stand(827),"leave the crosswind by walking down into the sheltered trough"):return
	var room:=host.active
	var gold:=int(room.services.ledger().gold)
	await use_chest()
	if not proof(room.state.value.receipts.has("income:scatter22_P11"),"the five-coin cache is opened by hand"):return
	if not proof(await walk(1670) and await walk(1574) and await walk(1640),"gather the physical coins from the lee stone"):return
	await ticks(14)
	if not proof(room.services.ledger().gold==gold+5,"the shelter pays the exact map award"):return
	await use_chest()
	if not proof(room.services.ledger().gold==gold+5,"the open cache cannot pay twice"):return
	if not proof(await walk(1555) and await jump(1490,717) and await jump(1421,634),"climb the west wall of the shelter using the short lintel"):return
	record("")
	if not proof(await walk(1185) and await jump(1080,585) and await walk(786) and await jump(697,526),"cross the mill ward after sheltering"):return
	if not proof(await jump(561,500) and await walk(64) and await stand(500),"complete the quiet west approach"):return

	if not proof(await side("P10","d012",-1) and await stand(2000) and await side("P11","d012",1) and await stand(500),"both sides of the mill-road seam stay on contiguous roof feet"):return
	if not proof(await walk(903) and await jump(1045,585) and await walk(1439) and await stand(634),"return through the west reach above the leeside by the sheltered roof"):return
	touch.move(1)
	touch.jump(true)
	await ticks(17)
	touch.fire(Vector2(-1,.45))
	var moved:=await walk(1805)
	touch.jump(false)
	proof(moved and await stand(627),"the reverse direction can recoil across the exposed gap without re-entering the shelter")

func run() -> void:
	await route()
	await finish()

extends WorldServices
## One isolated session. Keep the real services ledger and receipts across room
## instances, without a WorldSaveService or any calls to FixedWorldState.commit.
const SOURCE := "p11:herd"
var unit: Dictionary
var claimed: bool:
	get: return not ledger().drops.has(unit.id)
var gold: int:
	get: return int(ledger().gold)

func prepare(rack: Vector2) -> bool:
	state = FixedWorldState.new()
	state.value = {"services": WorldServices.empty_ledger(), "receipts": {}}
	var units := WorldCoinDrops.create_units(SOURCE,PlainsLootMotion.HIGH_COIN,rack,rack,"p11")
	if units.size() != 1 or units[0].kind != "coin" or units[0].amount != PlainsLootMotion.HIGH_COIN:
		return false
	unit = units[0]
	state.value = drop_candidate(state.candidate(),SOURCE,units)
	state.revision += 1
	return WorldServices.valid_ledger(ledger())

func collect() -> bool:
	var next := collect_coin_candidate(state.candidate(),unit.id)
	if next.is_empty() or not WorldServices.valid_ledger(next.services): return false
	state.value = next
	state.revision += 1
	return true

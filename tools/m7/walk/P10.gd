func m7_p10() -> bool:
	if not await stand(2000) or not await walk(922): return false
	if not await jump(795,1894) or not await jump(678,1870): return false
	await use_chest()
	if host.active.acquisition.active: await host.active.acquisition.finished
	if not host.active.state.value.receipts.has("wr_P12_primary"): return false
	cue("CAP01")
	if not await walk(895) or not await stand(2000): return false
	await descend()
	if not await stand(2927): return false
	return await walk(843) and await cross("P06","d014") and await stand(82)

func m7_p10_back() -> bool:
	if not await stand(2000) or not await walk(922): return false
	return await side("P11","d012",1)

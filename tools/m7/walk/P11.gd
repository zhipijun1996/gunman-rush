func m7_p11() -> bool:
	if not await stand(750) or not await walk(2410): return false
	if not await jump(2270,695) or not await walk(2183) or not await jump(2070,650): return false
	if not await walk(1915) or not await jump(1830,627): return false
	if not await walk(1618) or not await stand(827): return false
	if not await walk(1555) or not await jump(1490,717) or not await jump(1421,634): return false
	if not await walk(1185) or not await jump(1080,585) or not await walk(786) or not await jump(697,526): return false
	if not await jump(561,500) or not await walk(64) or not await stand(500): return false
	return await side("P10","d012",-1)

func m7_p11_back() -> bool:
	if not await walk(903) or not await jump(1045,585) or not await walk(1439) or not await stand(634): return false
	if not await jump(1805,627,Vector2(-1,.45),17): return false
	if not await walk(2620): return false
	return await side("P12","d013",1)

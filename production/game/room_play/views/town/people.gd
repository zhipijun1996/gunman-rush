extends "folk_figures.gd"
## Read-only staging. A resident can be at home while their service is unavailable.
const DULAN := "npc.freight_worker"
const NORA := "npc37_town_apprentice"
const LEON := "npc37_town_trader"
const ADA := "npc37_town_archivist"
var session: OrdinaryRoomSession
var home := {}
var south_open := false
var returning := false
var age := 0.0
var welcome := 0.0
var greeting := 0.0

func attach(s: OrdinaryRoomSession) -> void:
	session = s
	returning = bool(s.get_meta(&"town_return", false))
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not s.interior_id.is_empty():
		set_process(s.interior_id == "mira_shop")
		return
	s.state.committed.connect(_refresh)
	_refresh(s.state.revision)

func _refresh(_revision: int) -> void:
	var value := session.state.value
	for id in [DULAN, NORA, LEON, ADA]:
		if is_instance_valid(session.content_sites) and session.content_sites.rows.has(id):
			var row: Dictionary = session.content_sites.rows[id].data
			var condition := session.content_catalog.condition_match(
					row.presence, value.flags, value.services.equipped)
			home[id] = condition.ok and condition.matches
	var gate := session.content_catalog.passage_access("P08", "d400", value.flags, value.services.equipped)
	south_open = gate.ok and gate.matches
	queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(session) or not session.lifetime.active:
		return
	var rest := session.rest_sequence
	var sitting := is_instance_valid(rest) and rest.active
	if get_tree().paused and not sitting:
		return
	age += delta
	var counter := Vector2(550, 366) if session.interior_id == "mira_shop" else Vector2(815, 850)
	var nearby := session.player.position.distance_to(counter) < 179
	welcome = move_toward(welcome, 1.0 if nearby else 0.0, delta * 3)
	var charging := sitting and rest.phase == "charge"
	greeting = move_toward(greeting, 1.0 if charging else 0.0, delta * 3)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(session):
		return
	if session.interior_id == "mira_shop":
		_mira(550, 384, true)
		return
	if not session.interior_id.is_empty():
		return
	var frame := get_canvas_transform().affine_inverse() * get_viewport_rect()
	if frame.intersects(Rect2(430, 755, 440, 300)):
		_bakery()
		_mira(815, 868, false)
	if frame.intersects(Rect2(895, 402, 64, 42)):
		_nest()
	if frame.intersects(Rect2(1040, 1070, 720, 108)):
		_court()
	if frame.intersects(Rect2(1420, 790, 1430, 90)):
		_street()

func _mira(x: float, y: float, inside: bool) -> void:
	var smile := greeting > .35 or welcome > .7
	var sway := Vector2(-3 * welcome + greeting * 3, sin(age * 3) - 5 * welcome + greeting * 3)
	var wave := Vector2(21 + 5 * sin(9 * age), -48 - 3 * cos(9 * age))
	var hand := Vector2(15, -23).lerp(wave, maxf(greeting, welcome))
	if returning:
		hand = Vector2(19, -27).lerp(wave, greeting)
	place(x, y, -1)
	sleeve(Vector2(-6, -26) + sway, Vector2(-22, -38), RED)
	person(Style.MIRA, RED, sway, age * 3, smile)
	sleeve(Vector2(5, -25) + sway, hand, RED)
	stroke([Vector2(-22, -39), Vector2(-24, -58)], 2, GOLD, 1)
	bell(x + 23, y - 48, 1.2, .11 * sin(age * 4))
	if returning:
		bread(x - hand.x, y + hand.y - 5, .68, -.36)
		if not inside:
			bread(653, 1008, 1.25)

func _bakery() -> void:
	var t := fposmod(age, 11)
	# Three tugs, the first one slipping. The sister catches the belt and leans back.
	var assist := smoothstep(1.6, 2.1, t) - smoothstep(4, 4.8, t)
	var effort := sin(PI * clampf((t - .7) / 1.3, 0, 1))
	var pull := .18 * effort + .52 * smoothstep(1.88, 2.86, t) + .48 * smoothstep(3, 3.9, t)
	pull -= smoothstep(8.25, 10.35, t)
	var load := Vector2(580 + 3 * sin(t * 4) * pull, 997 - 151 * pull)
	place(0, 0)
	stroke([Vector2(608, 867), Vector2(608, 771), Vector2(563, 771)], 6, OCHRE, 2)
	stroke([Vector2(608, 792), Vector2(588, 772)], 4, GOLD, 1)
	spot(Vector2(580, 779), 8, GOLD, 2)
	spot(Vector2(580, 779), 3, JAM)
	var grip := Vector2(555 - assist * 6, 837 + effort * 8 + sin(t * 6) * assist * 6)
	stroke([grip + Vector2(-7, 19), grip, Vector2(572, 779)], 2.4, GOLD, 1.3)
	stroke([Vector2(588, 779), load - Vector2(0, 25)], 2.3, GOLD, 1.2)
	var cook := Vector2(547, 1040)
	place(cook.x, cook.y)
	var lean := smoothstep(9.8, 10.9, t) + 1 - smoothstep(.6, 1.3, t)
	var refill := smoothstep(9, 9.8, t)
	person(Style.COOK, PLUM, Vector2(4 * lean, sin(age * 3)), age * 2)
	sleeve(Vector2(-6, -24), Vector2(6, -20), PLUM)
	sleeve(Vector2(5, -26), Vector2(14 + 6 * lean, -24 - 19 * lean), PLUM)
	var brace := Vector2(assist * -3 + effort * 3, effort * 4)
	place(535, 868, 1, .72)
	person(Style.KID, TEAL, brace, age * 3, t > 4 and t < 7)
	sleeve(Vector2(4, -25), (grip - Vector2(535, 868)) / .72, TEAL, -2)
	place(496, 868)
	var belt := Vector2(527, 855) - Vector2(496, 868)
	stroke([Vector2(13, -18), belt], 4, RED, 1.3)
	person(Style.KERCHIEF, PLUM, Vector2(6 - assist * 10, 5 * assist), age * 2)
	sleeve(Vector2(7 - assist * 7, -25), Vector2(21, -15), PLUM)
	place(load.x, load.y)
	stroke([Vector2(-18, 0), Vector2(0, -25), Vector2(18, 0)], 2, PAPER, 1)
	patch([Vector2(-19, -1), Vector2(19, -1), Vector2(13, 14), Vector2(-13, 14)], OCHRE, 2)
	stroke([Vector2(-17, 6), Vector2(17, 6)], 2, GOLD)
	var reach := smoothstep(4, 4.6, t) - smoothstep(6.6, 7.4, t)
	var take := smoothstep(5.9, 6.7, t)
	var share := smoothstep(4.65, 5.35, t)
	var eat := smoothstep(7, 7.8, t)
	place(623, 868, -1)
	person(Style.CAP, BLUE, Vector2(5 * reach, -reach), age * 3, eat > .3 and t < 9)
	stroke([Vector2(-5, -20), Vector2(-17, -15), Vector2(-23, -25)], 2, PAPER, 1)
	sleeve(Vector2(-4, -25), Vector2(-18, -24), BLUE)
	sleeve(Vector2(6, -24), Vector2(18 + 10 * reach, -20 - 6 * reach - 9 * eat), BLUE)
	bell(645, 849, .86, -.22)
	bread(load.x - 7, load.y - 4, .78, -.25)
	var loaf := (load + Vector2(8, -5)).lerp(Vector2(593, 836), share)
	loaf = loaf.lerp(Vector2(606, 839), take)
	if t < 8.2:
		bread(loaf.x, loaf.y, 1.0 - take * .36 - .45 * eat, .18)
	elif refill > 0:
		var added := Vector2(560, 1012).lerp(load + Vector2(8, -5), lean * lean)
		bread(added.x, added.y, refill, .18)
	place(load.x, load.y)
	stroke([Vector2(-20, 0), Vector2(20, 0)], 3, GOLD, 1.5)

func _nest() -> void:
	place(922, 439)
	for i in 2:
		var head := Vector2(-12 + i * 12, -12 + 4 * sin(age * 4 + i * 3))
		spot(head, 5, GOLD, 1.5)
		spot(head + Vector2(1, -1), 1.4, INK)
		stroke([head + Vector2(4, 1), head + Vector2(7, -2)], 3, RED)
	spot(Vector2(16, -12), 9, TEAL, 2)
	var beak := Vector2(11, -22 + 5 * sin(age * 3))
	spot(beak, 6, TEAL, 2)
	spot(beak + Vector2(-2, -1), 1.7, PAPER)
	spot(beak + Vector2(-7, 1), 2.5, GOLD, 1)
	stroke([Vector2(18, -9), Vector2(32, -17)], 5, BLUE, 1.6)
	patch([Vector2(-24, -10), Vector2(27, -9), Vector2(14, 1), Vector2(-9, 2)], OCHRE, 2)
	stroke([Vector2(-17, -5), Vector2(13, -2), Vector2(20, -6)], 2, GOLD)

func _attending(id: String) -> bool:
	var sites := session.content_sites
	return is_instance_valid(sites) and sites.markers.has(id) and sites.near(id)

func _court() -> void:
	var lower := .5 + .5 * sin(age * 2)
	place(1094, 1146, -1)
	if south_open:
		var drop := Vector2(25 + 3 * lower, -28 + 61 * lower)
		person(Style.HOOD, TEAL, Vector2(10 * lower, 8 * lower), age * 2, lower < .4)
		sleeve(Vector2(4 + 9 * lower, -25), Vector2(20, -33 + 26 * lower), TEAL)
		stroke([Vector2(20, -33 + 26 * lower), drop], 2, PAPER, .9)
		spot(drop, 21, Color("ffd6784a"))
		spot(drop, 9, GOLD, 2)
		spot(drop, 5, WHITE)
		stroke([drop + Vector2(-7, -8), drop + Vector2(7, -8)], 4, INK)
		stroke([drop + Vector2(-6, 8), drop + Vector2(6, 8)], 4, INK)
	else:
		person(Style.HOOD, TEAL, Vector2(2, 3 * lower), age * 2)
		sleeve(Vector2(-6, -22), Vector2(6, -17), TEAL)
		sleeve(Vector2(5, -25), Vector2(18, -20), TEAL)
		bell(1081, 1124, 1.1, -.2)
	place(1360, 1146)
	for i in range(-3, 4):
		var rail := i * 10
		var bent := Vector2(rail, -20)
		if i == 2 and not home.get(DULAN, false):
			bent.x -= 8
		stroke([Vector2(rail, -39), bent, Vector2(rail, -2)], 2, BLUE, 1)
	for level in [-40, -5]:
		stroke([Vector2(-34, level), Vector2(34, level)], 4, OCHRE, 2)
	if home.get(DULAN, false):
		var tap := pow(absf(sin(age * 2.4)), 6)
		var looks := _attending(DULAN)
		place(1417, 1146, -1)
		person(Style.CAP, OCHRE, Vector2(5, 2 * tap), age * 2.1, looks)
		var tool := Vector2(17, -32 + 10 * tap)
		stroke([tool - Vector2(7, 0), tool + Vector2(11, 0)], 3, GOLD, 1)
		stroke([tool + Vector2(10, -6), tool + Vector2(10, 6)], 6, BLUE, 1)
		sleeve(Vector2(7, -23), tool, BLUE)
	place(1696, 1120)
	if home.get(ADA, false):
		patch([Vector2(-52, -7), Vector2(10, -7), Vector2(8, 14), Vector2(-48, 11)], PAPER, 2)
		for row in 3:
			stroke([Vector2(-42, row * 5 - 2), Vector2(-8, row * 5 - 2)], 2, JAM)
		place(1727, 1146, -1)
		var write := Vector2(22 + 4 * sin(age * 4), -32 + lower * 4)
		person(Style.BRAID, PLUM, Vector2(4, 1 + 2 * lower), age * 2.5, _attending(ADA))
		stroke([write + Vector2(-1, -10), write + Vector2(10, 7)], 2, INK)
		sleeve(Vector2(5, -24), write, PLUM)
	else:
		stroke([Vector2(-29, -6), Vector2(1, -6)], 9, PAPER, 1.5)
		stroke([Vector2(-13, -12), Vector2(-13, -1)], 4, RED, 1)

func _street() -> void:
	var air := sin(age * 3)
	_sheet(1480, 1596, false)
	_sheet(2772, 2835, true)
	_sheep(1978, 1, age * 2)
	_sheep(2062, -1, age * 1.5 + PI)
	if home.get(LEON, false):
		place(1740, 868)
		var wave := _attending(LEON)
		patch([Vector2(-20, -35), Vector2(-8, -35), Vector2(-8, -11), Vector2(-19, -11)], OCHRE, 2)
		person(Style.HOOD, BLUE, Vector2(2, air), age * 2.5, wave)
		sleeve(Vector2(-5, -25), Vector2(4, -19), BLUE)
		sleeve(Vector2(7, -26), Vector2(18, -41 + 3 * air if wave else -23), BLUE)
		bell(1730, 844, .69, air * .2)
	if home.get(NORA, false):
		var work := pow(absf(sin(age * 2)), 4)
		place(2380, 868, -1)
		person(Style.SMITH, TEAL, Vector2(4, work * 3), age * 1.8, _attending(NORA))
		var grip := Vector2(20, -39 + work * 10)
		var head := grip + Vector2(11, -8 + work * 6)
		stroke([grip - Vector2(7, -3), head], 3, OCHRE, 1)
		stroke([head - Vector2(0, 5), head + Vector2(0, 5)], 8, BLUE, 1.5)
		sleeve(Vector2(6, -25), grip, TEAL)

func _sheet(left: float, right: float, east: bool) -> void:
	var motion := sin(age * 2 + (1 if east else 0))
	var lift := 3 * motion if east else 8 * motion
	var a := Vector2(left + 17, 842 + lift)
	var b := Vector2(right - 17, 842 - lift)
	for side in [1, -1]:
		var from_left: bool = side == 1
		var root := Vector2(left if from_left else right, 868)
		var coat := PLUM if from_left else TEAL
		var hand := a if from_left else b
		place(root.x, root.y, side)
		person(Style.KERCHIEF if from_left else Style.CAP, coat,
				Vector2(2 + side * motion, 2 * side * motion), age * 2 + side, motion > .5)
		sleeve(Vector2(4, -25), (hand - root) * Vector2(side, 1), coat)
	var middle := (a + b) * .5 + Vector2(0, 4 + 5 * motion)
	var fold := Vector2(0, 13 if east else 19)
	place(0, 0)
	patch([a, middle, b, b + fold, middle + fold, a + fold], PAPER, 2)
	stroke([a + fold * .72, middle + fold * .72, b + fold * .72], 3, RED if east else TEAL)

func _sheep(x: float, side: float, beat: float) -> void:
	place(x, 868, side)
	for i in [-9, 9]:
		stroke([Vector2(i, -9), Vector2(i, 0)], 4, INK)
	spot(Vector2(0, -16), 14, PAPER, 2)
	spot(Vector2(-11, -16), 9, PAPER, 1.6)
	spot(Vector2(8, -19), 9, PAPER, 1.6)
	spot(Vector2(0, -16), 12, PAPER)
	var nose := Vector2(14, -14 + 6 * sin(beat))
	spot(nose, 8, INK)
	spot(nose + Vector2(2, -2), 1.6, WHITE)
	spot(nose + Vector2(-2, -8), 4.6, PAPER, 1.6)
	stroke([Vector2(-15, -18), Vector2(-20, -20 + 3 * cos(beat * 2))], 4, PAPER, 1)

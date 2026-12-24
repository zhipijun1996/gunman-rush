extends "../dawn/vista.gd"

func landscape() -> void:
	sky(Vector2(231,279),Vector2(.37,.26),.64)
	mill(111,439,.135,.43,Vector2(.22,.23))
	mill(973,438,.174,.39,Vector2(.22,.23))
	field(0,Vector2(-540,334),Vector2(.69,.67))
	field(2,Vector2(-680,355),Vector2(.72,.78))
	wash(Rect2(-55,285,1240,420),Color("4a789a00"),Color("3967828d"))
	field(4,Vector2(-440,426),Vector2(.91,1.06),Color("d8e4ed"))
	wash(Rect2(-60,418,1240,315),Color("739da200"),Color("3e8295bd"))
	var a := Vector2(450,-12)
	var b := Vector2(1150,-12)
	var d := Vector2(0,725)
	draw_polygon([a,b,b+d,a+d],[Color("307e9000"),Color("324f78ac"),Color("205978a6"),Color("426d8c00")])
	_trestle()
	rays(sun,506,.078)
	rays(Vector2(663,-73),574,.065)
	glow(Vector2(642,34),204,"fff8b0",.42)
	glow(Vector2(303,275),138,"ffdf8b",.62)

# A narrow timber spine carries both landings. Paint these members in
# the fog behind the ropes, and keep every cross-brace oblique.
func _trestle() -> void:
	var head := Vector2(766,281)
	var foot := Vector2(745,644)
	var crown := Vector2(793,281)
	var root := Vector2(817,644)
	for i in 6:
		var u := i/6.
		var a := head.lerp(foot,u)
		var b := crown.lerp(root,u)
		var c := head.lerp(foot,u+1./6)
		var d := crown.lerp(root,u+1./6)
		var wood := fade("393250",.32-u*.21) as Color
		l(a,d,wood,2.4)
		l(c,b,wood,2.4)
		for post in [[a,c],[b,d]]:
			var q: Vector2 = post[0]
			var e: Vector2 = post[1]
			l(q,e,wood,7.2)
			l(q-Vector2(2,0),e-Vector2(2,0),fade("ffd098",wood.a*.98),1.45)
			l(q-Vector2(6,0),q+Vector2(6,-1),wood,6)
			dot(q,1.6,fade("ffd58b",wood.a))
	for row in [[Vector2(850,285),crown.lerp(root,.15)],[Vector2(651,399),head.lerp(foot,.56)]]:
		var q: Vector2 = row[0]
		var e: Vector2 = row[1]
		l(q,e,"372b485e",6.6)
		l(q+Vector2(0,2),e+Vector2(0,2),"fbc78e51",1.6)
		dot(e,6,"31254742")
		dot(e,2.4,"eab77d69")

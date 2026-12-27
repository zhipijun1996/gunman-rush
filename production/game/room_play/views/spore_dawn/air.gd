extends "pigment.gd"
## The far bank and low clouds carry the reflected colours of the well.
## They stay in the distance when the camera drops behind the ridge.
func _draw() -> void:
	rng.seed = 5515
	var levels := [-170,0,145,302,486,649,806,975,1150]
	var hues := ["9585a5","c9adab","9c929f","718ea3","63758e","4c6486","425782","384978","354375"]
	for j in levels.size()-1:
		var y: float = levels[j]
		var z: float = levels[j+1]
		two(Vector2(-220,y),Vector2(2170,y),Vector2(2170,z),Vector2(-220,z),Color(hues[j]),Color(hues[j+1]))
	light(Vector2(555,112),Vector2(590,333),Color("ecb3a8cd"))
	light(Vector2(840,95),Vector2(720,507),Color("ffe1a4ea"))
	light(Vector2(1100,192),Vector2(570,413),Color("e8e2b5ba"))
	light(Vector2(1339,293),Vector2(577,284),Color("79bcbfd2"))
	light(Vector2(1672,333),Vector2(343,320),Color("d8c3b2ca"))
	light(Vector2(1703,520),Vector2(408,337),Color("b2b7d3bf"))
	light(Vector2(752,517),Vector2(691,394),Color("7dbbbcc1"))
	light(Vector2(1060,488),Vector2(331,457),Color("c1cdc5b4"))
	light(Vector2(345,572),Vector2(347,300),Color("ac91ba90"))
	light(Vector2(839,872),Vector2(472,358),Color("918ccaac"))
	light(Vector2(807,1044),Vector2(412,433),Color("7af4e9d8"))
	_far()
	flush()

func _far() -> void:
	for row in 3:
		var floor_y := 450.+row*100
		var pigment := Color("4a618c26") if row else Color("53688530")
		var last := Vector2(-200,floor_y)
		for i in range(-9,90):
			var a := Vector2(i*25,floor_y+48*sin(i*.25+row)+33*sin(i*.14+row*3.))
			two(last,a,a+Vector2(-40,380),last+Vector2(-40,380),pigment,Color(pigment,0))
			last = a
	for panel: Vector2 in [Vector2(428,132),Vector2(685,234),Vector2(1015,206),Vector2(1334,347),
			Vector2(1601,360),Vector2(320,574),Vector2(716,555),Vector2(1037,528),Vector2(860,902)]:
		for i in 132:
			var pos := panel+Vector2(r(-253,245),r(-158,166))
			var wind := Vector2(1.,-.08+.21*cos(pos.x*.008)+.15*sin(pos.y*.031))
			var pigment := Color("ffefd9") if chance(.58) else Color("435886")
			streak(pos,pos+wind*r(7,160),r(.35,4.8),Color(pigment,r(.012,.066)),r(-5,8))

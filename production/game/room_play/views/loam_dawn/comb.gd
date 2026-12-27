extends "ink.gd"
## Bell flowers no longer survive on the lower walls. Fan-shaped colonies
## grow in their place on damp seams, on edge rather than like step tops.
const GROUPS := [Vector3(272,1215,.62),Vector3(1139,1355,-.72),
	Vector3(365,1510,.49),Vector3(537,1502,.36),Vector3(887,1535,-.57),
	Vector3(1131,1733,-1.09),Vector3(646,1745,.94),Vector3(646,1827,.53),
	Vector3(767,1929,.66),Vector3(1155,1891,-.64),Vector3(1155,1982,-1.12),
	Vector3(646,2039,.8),Vector3(684,2095,.49),Vector3(1061,2084,.69)]

func _draw() -> void:
	rng.seed = 565
	for group: Vector3 in GROUPS:
		var at := Vector2(group.x,group.y)
		var k := absf(group.z)
		var side := signf(group.z)
		var depth := smoothstep(1200.,2050.,group.y)
		flare(at,Vector2(91,88)*k,Color("ae86f827"))
		oval(at,8.*k,6.*k,"242540")
		var count := rng.randi_range(4,7)
		for j in count:
			var spin := -1.52+2.17*j/(count-1.)+rng.randf_range(-.23,.23)
			var reach := Vector2(side*cos(spin),sin(spin))
			var size := rng.randf_range(.51,1.21)*k*(1.33-.19*absf(j-count*.44))
			var q := at+reach*size*27.+Vector2(-side*4.,-6.)*k
			tendril(at,q,side,reach,size,depth)
			if j%3:
				marks.finish(self)
				flare(q,size*Vector2(22.,17.),Color("ffb6d84a"))
		marks.finish(self)

func tendril(at: Vector2,q: Vector2,side: float,axis: Vector2,k: float,t: float) -> void:
	var deep := Color("172540")
	var stalk := Color("285361").lerp(Color("64518a"),t)
	var wing := Color("538179").lerp(Color("988bcf"),t)
	var peach := Color("fc9678").lerp(Color("e591b6"),t)
	var lip := Color("ffe1aa").lerp(Color("ffe2c9"),t)
	var tip := q+Vector2(side*2.,-9.)*k
	var turn := Vector2(side*14.,rng.randf_range(-6.,6.))*k
	ribbon([at,at+turn,q+Vector2(0,16)*k,tip],4.2*k,1.6*k,stalk,deep,9)
	var old := tip
	var base := tip
	for j in 11:
		var phi := (j-5)*.263
		var fan := (axis+Vector2(.06*side,-1.16)).normalized().rotated(phi*side)
		var rim := tip+fan*(12.-4.*pow(absf(phi),2.))*k
		var low := tip+fan*5.*k
		if j>0:
			var warm := .5+.42*cos(phi*2.)
			var stain := wing.lerp(peach,warm)
			marks.face([base,old,rim,low],[stalk,stain,stain,wing])
			marks.mark([tip,base,low],stalk)
			flick(tip,rim,.36*k,Color(lip,.57))
			flick(old,rim,k*.91,lip)
		old = rim
		base = low

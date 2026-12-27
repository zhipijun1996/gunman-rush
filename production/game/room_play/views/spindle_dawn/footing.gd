extends "framed.gd"
## Splayed feet behind the mill. The dark ground and its grass cover their ends.
var center: Vector2

func _draw() -> void:
	rng.seed = 4481
	for side in [-1,1]:
		var head := center+Vector2(side*18,16)
		var foot := Vector2(892+side*299,1200)
		var inner := Vector2(892+side*54,1200)
		var edge := Vector2(27*side,0)
		for i in 3:
			var f := .46+i*.17
			var a := head.lerp(foot,f)
			var b := head.lerp(inner,f+.17)
			l(a,b,"798787",9)
			l(a,b,"b4a286",5)
			l(a,b+Vector2(2,-2),"f9db95",1.)
		for end: Vector2 in [foot,inner]:
			var w := 1. if end==foot else .57
			var flank := edge*w
			p([head-flank*.27,head+flank*.27,end+flank,end-flank],"646d78")
			draw_polygon([head-flank*.18,head+flank*.23,end+flank*.8,end-flank*.89],
				[Color("807373"),Color("798183"),Color("82918d"),Color("918680")])
			p([head-flank*.2,head+flank*.06,end-flank*.25,end-flank*.77],"aca184")
			l(head-flank*.19,end-flank*.9,"ffe0a2",1.6)
			for i in 16:
				var k: float = r(.09,.91)
				var tip := head.lerp(end,k)
				var offset: Vector2 = flank*r(-.48,.48)*k
				beam(tip+offset,head.lerp(end,k+.086)+offset,1.2,pick(["fff2b645","29496424"]))
			for k: float in [.37,.74,.92]:
				var at := head.lerp(end,k)
				var size := flank*(.4+k*.8)
				l(at-size,at+size,"535d70",15.)
				l(at-size,at+size,"9b897b",9.)
				l(at-size-Vector2(0,4),at+size-Vector2(0,4),"dcbd86",2.)
				dot(at,3.7,"5e686d")
				dot(at-Vector2(0,1),2.2,"e6bf85")
			wash(end.x-34*w,1172,68*w,28,"536375","29475b")
			box(end.x-34*w,1172,68*w,3,"af8b68")
	_city_stays()

func _city_stays() -> void:
	# Flanged couplers from the intake bearing back to the roof bolts.
	var centers := preload("harvest.gd").AXLES
	for i in 4:
		var a: Vector2 = centers[i]
		var b := Vector2(1735,568) if i<2 else Vector2(1811 if i==2 else 1886,568)
		for next: Vector2 in ([b,centers[i+1]] if i<3 else [b]):
			l(a,next,"5c5a66",12.)
			l(a,next,"a48974",7.)
			l(a-Vector2(1,2),next-Vector2(1,2),"ddae7a",1.3)

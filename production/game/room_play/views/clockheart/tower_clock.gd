extends "tower_paint.gd"


## Twelve cast petals laid over a translucent glass drum.
func _draw() -> void:
	rng.seed = 996
	var radius := rects[8].position.y-dial.y-19
	roundel(dial,radius,Color("dec49b"),Color("476277"))
	roundel(dial,radius-29,Color("73596a"),Color("394763"))
	roundel(dial,radius-56,Color("64929a"),Color("536e83"))
	roundel(dial,605,Color("9bc9bd"),Color("557e91"))
	roundel(dial,500,Color("b4d8ca"),Color("699aa3"))
	roundel(dial,373,Color("ffdeaf"),Color("a4c6bc"))
	wash(dial+Vector2(-248,12),467,523,Color("fff1ac86"))
	# Long, broken reflections across the glazing.
	for i in 630:
		var p := dial+Vector2.from_angle(rng.randf_range(0,PI))*sqrt(rng.randf())*584
		var v := Vector2(1,-.42)*minf(rng.randf_range(4,195),595-p.distance_to(dial))
		face([p-v,p+v,p+Vector2(0,rng.randf_range(.9,8))],Color("fbe9c716") if i%3 else Color("52798815"))
	for r in [64,111,210,217,367,375,453,500,509,557,592,600,611,655,668,687,709,722,747]:
		arc(dial,r,Color("45667b97"),4)
		arc(dial,r-2,Color("ffdfaaad"),1.8)
	for i in 60:
		var a := TAU*i/60
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		var p := dial+d*637
		draw_circle(p,8.5 if i%5==0 else 4.5,Color("475565"))
		draw_circle(p-Vector2.ONE*1.4,7.3 if i%5==0 else 3.2,Color("e2b585"))
		stroke(dial+d*668,dial+d*747,Color("6346509c"),2)
		stroke(dial+d*668+n*2,dial+d*747+n*2,Color("ffe4a27c"))
		if i%5:
			stroke(dial+d*554,dial+d*585,Color("4c717e"),5)
			stroke(dial+d*554+n,dial+d*585+n,Color("efcc9b"),3)
		else:
			var q := dial+d*520
			face([q-n*12,q+d*65-n*7,q+d*65+n*7,q+n*12,q-d*10],Color("6a6665"))
			tint([q-n*8,q+d*64-n*3,q+d*64+n*3,q+n*8,q-d*6],[GLINT,BRASS,Color("ba815f"),Color("f8c284"),SUN])
			stroke(q,q+d*54,Color("ffebbc"),1.2)
			draw_circle(q+d*9,3,Color("86635c"))
			_petal(d)
			roundel(dial+d*691,12,Color("f1c894"),Color("785965"))
			arc(dial+d*691,7,Color("ecb77c"),2)
	for i in 390:
		var a := rng.randf_range(0,PI)
		var r := rng.randf_range(663,radius)
		arc(dial,r,Color("ffefb437") if i%2 else Color("58364621"),rng.randf_range(.7,3),a,a+rng.randf_range(.006,.12))
	arc(dial,radius-4,Color("ffe7a7"),6,2.45,3.34)
	arc(dial,719,Color("fff4caa6"),4,1.98,3.14)
	arc(dial,661,Color("fff2bd86"),3,2.12,3.14)
	wash(dial+Vector2(-639,248),365,425,Color("ffc97875"))
	_hand(1.16,538)
	_hand(2.82,535)
	for p in [[116,"476778","39536b"],[112,"eac287","805563"],[99,"f7d8a0","8d6a65"],[92,"4f7781","445668"],[76,"b57955","66465a"],[71,"ffdc91","d08d56"],[62,"734954","463552"],[55,"334960","1b2f49"]]:
		roundel(dial,p[0],Color(p[1]),Color(p[2]))
	for i in 16:
		var p := dial+Vector2.from_angle(TAU*i/16)*84
		roundel(p,4,GLINT,COPPER)
	arc(dial,111,GLINT,2,2.7,4.4)
	arc(dial,70,GLINT,3,1.92,4.6)
	wash(dial+Vector2(-60,56),103,76,Color("ffd99662"))

func _petal(d: Vector2) -> void:
	var n := d.orthogonal()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var mid := PackedVector2Array()
	for j in 26:
		var f := j/25.0
		var w := 4+9*(1-f)+67*pow(sin(PI*pow(f,1.83)),.76)
		var p := dial+d*(72+406*f)
		mid.append(p)
		left.append(p+n*w)
		right.append(p-n*w)
	var shape := left.duplicate()
	var rev := right.duplicate()
	rev.reverse()
	shape.append_array(rev)
	face(Transform2D(0,Vector2(9,15))*shape,Color("2953684c"))
	face(shape,Color("866470"))
	for side in [left,right]:
		for j in 25:
			var a: Vector2 = side[j]
			var b: Vector2 = side[j+1]
			var gilded: bool = side == left
			var gold := Color("db9a62") if gilded else Color("945e52")
			var reflected := sin(j*.36+.4)*.21+sin(j*.24-.9)*.13
			var c := gold.lerp(Color("ffedbb"),.44+reflected)
			var rim := gold.lerp(Color("ffdd95"),.15+reflected*.48)
			tint([mid[j],a,b,mid[j+1]],[c,rim,rim,c])
		draw_polyline(side,Color("f1d29c") if side==left else Color("937065"),4,true)
		draw_polyline(side.slice(13,19),Color("fff3bdcc"),1.4,true)
		var vein := PackedVector2Array()
		for j in range(8,25):
			vein.append(mid[j].lerp(side[j],.79))
		draw_polyline(vein,Color("57365178"),2,true)
		draw_polyline(Transform2D(0,Vector2(-1,-1))*vein,Color("ffe19281"),1,true)
	var end := mid[-1]
	var tip := dial+d*350
	var base := dial+d*161
	face([end,tip+n*39,base,tip-n*39],Color("734e51bc"))
	tint([end-d*12,tip+n*34,base+d*9,tip-n*34],[Color("daa468"),GLINT,Color("aa6b53"),Color("cf8758")])
	tint([end-d*19,tip+n*30,base+d*17,tip-n*30],[Color("537988"),Color("86b3b3"),Color("709499"),Color("a8ccbd")])
	stroke(dial+d*89,base+d*106,Color("ffedbba9"),2)
	stroke(tip-d*82,tip+d*99,Color("ecdaa361"),2.5)
	roundel(tip+Vector2(2,3),18,Color("795865"),Color("745c5f"))
	roundel(tip,16,Color("f2dba5"),Color("986765"))
	arc(tip,11,Color("a47968"),2)
	roundel(tip,7,Color("ffcb7d"),Color("a96b50"))
	arc(tip,14,GLINT,1.7,3.15,4.33)
	wash(tip-Vector2(16,29),122,108,Color("ffd18d4a"))

func _hand(a: float, length: float) -> void:
	var d := Vector2.from_angle(a)
	var n := d.orthogonal()
	var q := dial+d*(length-126)
	var tip := dial+d*length
	var shape := PackedVector2Array([dial+n*19,q+n*11,q+n*32,tip,q-n*32,q-n*11,dial-n*19])
	face(Transform2D(0,Vector2(9,13))*shape,Color("344b6668"))
	face(shape,Color("735666"))
	face([dial+n*14,q+n*7,q+n*23,tip-d*11,q-n*23,q-n*7,dial-n*14],Color("d69866"))
	face([dial+n*13,q+n*7,q+n*22,tip-d*12,q,dial],Color("f3cc8e"))
	stroke(dial+n*9,q+n*4,Color("fff4bbd9"),2)
	stroke(dial-n*7,q-n*3,Color("7145588c"),2)
	stroke(q+n*20,tip-d*13,Color("fff4bbba"),1.5)
	roundel(q,27,Color("f6d59c"),Color("855566"))
	draw_circle(q,19,Color("526777"))
	arc(q,13,Color("deb489"),3)


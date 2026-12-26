extends "faces.gd"
## Until it seats in the receiver, loose straw breaks the silhouette
## on every edge. The receiver's straight brass sill is a separate part.
var feed: Feed

func refresh() -> void:
	position = feed.center
	var t := feed.elapsed
	var phase := Feed.TIMES
	rotation = .39*smoothstep(.0,.15,t)*(1.-smoothstep(.61,phase[2],t))
	if t>phase[2] and not feed.arrived:
		rotation += sin((t-phase[2])*17.)*.14*(1.-smoothstep(.93,phase[-1],t))

func _draw() -> void:
	rng.seed = 35842
	glow(Vector2(0,-4),79,"ffb040",.24)
	begin_faces()
	shape([-76,-21,-50,-18,-11,-24,22,-23,49,-16,75,-23,72,-6,76,10,70,24,43,20,-6,23,-40,21,-69,25,-75,16,-70,0],"673448")
	shape([-71,-17,-48,-14,4,-22,43,-15,74,-19,68,-6,72,15,52,18,22,16,-13,19,-57,15,-72,18],"c46736")
	shape([-68,-16,-47,-15,8,-23,43,-15,74,-21,67,-9,30,-3,18,-5,-9,-3,-47,-5,-70,-1],"ffbf4c")
	end_faces()
	# Bands force the upper fibres into a pair of narrow collars.
	for j in 17:
		var y := (j-8)*2.28
		var a := Vector2(r(-76,-67),y*1.17+r(-2,2))
		var b := Vector2(-41,y*.92)
		var h := Vector2(r(-24,23),y*1.18)
		var c := Vector2(41,y*.92)
		var d := Vector2(r(66,79),y*1.17+r(-2,2))
		var warm := j<8
		var bright: Color = co(pick(["fff1a1","ffd060","ffe796"]) if warm else pick(["ce713f","f9a445","f8b549"]))
		line([a,b,h,c,d],"9e4a39" if warm else "833c39",3.)
		line([a,b,h,c,d],bright,r(1.15,2.45))
		begin_faces()
		for pair in [[a,b],[b,h],[h,c],[c,d]]:
			var u: Vector2 = pair[0]
			var v: Vector2 = pair[1]
			var cut := u.lerp(v,r(.34,.93))
			slash(u,cut+Vector2(0,r(-4,.5)),.92,"fff0a778")
		for end: Vector2 in [a,d]:
			var tip := end+Vector2(signf(end.x)*r(2,9),r(-4,2))
			beam(end,tip,1.2,bright)
			if j%4==0:
				slash(end-Vector2(signf(end.x)*6,0),tip,2.4,"f3a13d")
				beam(end-Vector2(1,1),tip,1.2,"fff1ae")
		end_faces()
	for x: int in [-42,42]:
		box(x-7,-21,14,42,INK)
		wash(x-5,-20,10,40,BRONZE,STEEL)
		for j in 10:
			var y := -19+4*j
			l(Vector2(x-5,y),Vector2(x+5,y+3),COPPER,2.75)
			l(Vector2(x-4,y-.7),Vector2(x+3,y+1.6),"ffc06b",1.12)
		box(x-6,-3,12,12,STEEL)
		pin(Vector2(x,3),7.5)
		begin_faces()
		beam(Vector2(x-2,6),Vector2(x-8,15),2.2,JADE)
		beam(Vector2(x+2,6),Vector2(x+6,16),1.6,JADE)
		end_faces()

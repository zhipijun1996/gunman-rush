extends "brush.gd"
## Light threading the ironwork changes as the spokes pass. Deeper down,
## the warmth lifts the dark metal clear of the runner's mask and scarf.
func _draw() -> void:
	var sun := SUN+travel*SKY_DRIFT
	var gate := Vector2(1280,501)+travel*Vector2(.09,.03)
	var mist := Vector2(436,261)
	if view.intersects(Rect2(gate-mist,mist*2)):
		haze(gate,mist,Color("ffd394a6"))
		haze(gate+Vector2(164,-18),Vector2(260,197),Color("c8e3e475"))
	for i in 18:
		var k := i-8.8+.14*sin(.62*time+i*7)
		var direction := Vector2(.34*k,1).normalized()
		var tip := sun+direction*49.
		var edge := sun+direction*1130.
		var mid := tip.lerp(edge,.34+.082*sin(3*i-.52*time))
		var w := -direction.orthogonal()*(27+32*sin(2.1*i))
		var lit := Color("ffe89e",.044+.037*sin(.93*time+2.4*i))
		var pale := Color(lit,0)
		strokes.face([tip,tip+w*.2,mid+w,mid],[pale,pale,pale,lit])
		strokes.face([mid,mid+w,edge+w*2,edge],[lit,pale,pale,pale])
	strokes.finish(self)
	haze(Vector2(377,446)+travel*VILLAGE_DRIFT,Vector2(225,180),Color("ffe6b039"))

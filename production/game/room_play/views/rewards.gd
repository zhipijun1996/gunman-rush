extends Node2D
## World-space pickup cues shared by room replay and the campaign camera.
var coin := Vector2.ZERO
var coin_amount := 0
var gear := Vector2.ZERO
var gear_taken := -1
var arrived := -1
var tick := -1

func setup_rewards(data: Dictionary) -> void:
	z_index = 500
	if get_parent().get_meta("coins") == 0 and data.has("coins"):
		coin = FixedWorldProvider.point(data.coins)
		coin_amount = data.coin_amount
	if get_parent().get_meta("gear") == 0 and data.has("gear"): gear = FixedWorldProvider.point(data.gear)

# WorldParts has published the receipt before acquisition pauses the scene.
# Remove just the gear. The standalone camera still animates its own pickup.
func refresh_gear(_revision: int) -> void:
	if gear == Vector2.ZERO or not get_parent().get_meta("gear"): return
	gear_taken = int(get_parent().get_meta("tick"))
	gear = Vector2.ZERO
	queue_redraw()

func _process(_delta: float) -> void:
	tick = int(get_parent().get_meta("tick"))
	if get_parent().get_meta("gear") > 0 and gear_taken < 0: gear_taken = tick
	if get_parent().get_meta("coins") > 0 and arrived < 0: arrived = tick
	queue_redraw()

func _draw():
	if tick<0: return
	if gear!=Vector2.ZERO: draw_gear()
	if coin==Vector2.ZERO: return
	var age=float(tick-arrived)
	if arrived<0:
		draw_circle(coin+Vector2(0,-14),32,Color(1,0.78,0.22,0.10))
		var i=0
		for n in ([3,2,1] if coin_amount == 6 else [3,2]):
			for j in range(n):
				var c=coin+Vector2((j-(n-1)*0.5)*15,-9-(3-n)*14)
				c.y+=1.1*sin(tick*0.09+i)
				draw_circle(c,8.6,Color("#763720"))
				draw_circle(c,6.9,Color("#ff9f1c"))
				draw_arc(c,5.0,0,TAU,16,Color("#ffed83"),2.0,true)
				draw_circle(c+Vector2(-2.5,-3),1.8,Color.WHITE)
				i+=1
		var q=coin+Vector2(-21,-33)
		var r=6+cos(tick*0.14)*3
		draw_line(q-Vector2(0,r),q+Vector2(0,r),Color.WHITE,2)
		draw_line(q-Vector2(r,0),q+Vector2(r,0),Color.WHITE,2)
	elif age<31:
		for i in range(13):
			var v=Vector2.from_angle(i*TAU/13.0)
			var dist=(age+1)*(1.3+float(i%4)*0.26)
			draw_line(coin+Vector2(0,-22)+v*dist,coin+Vector2(0,-22)+v*(dist+9),Color(1,0.79,0.15,1-age/31),3,true)

func draw_gear():
	var p:=gear+Vector2(0,-23)
	if gear_taken>=0:
		var age:=float(tick-gear_taken)
		if age>=37: return
		for i in 12:
			var u:=Vector2.from_angle(i*TAU/12.0)
			draw_line(p+u*age*1.8,p+u*(age*1.8+9),Color(.96,1,.8,1-age/37.0),3,true)
		return
	if not get_parent().get_meta("gear_available"):
		var teeth:=PackedVector2Array()
		for i in 32:
			teeth.append(p+Vector2.from_angle(i*TAU/32)*(13.5 if i%4<2 else 10.0))
		draw_colored_polygon(teeth,Color("b79252"))
		teeth.append(teeth[0])
		draw_polyline(teeth,Color("674e35"),1.8,true)
		draw_arc(p,7,0,TAU,24,Color("d7b475"),1.5,true)
		draw_circle(p,5,Color("485656"))
		return
	p.y+=2.3*sin(tick*.063)
	var pulse:=pow(.5+.5*cos(tick*.088),4)
	for i in 5:
		draw_circle(p,(i+1)*7.0,Color(1,.89,.5,.056+.024*pulse))
	var rim:=PackedVector2Array()
	for i in range(32):
		rim.append(p+Vector2.from_angle(i*TAU/32+tick*.009)*(18 if i%4<2 else 13))
	draw_colored_polygon(rim,Color("f1ad44"))
	rim.append(rim[0])
	draw_polyline(rim,Color("653b29"),2.2,true)
	draw_arc(p,10.5,0,TAU,32,Color("fff49a"),3,true)
	draw_circle(p,7,Color("284d5a"))
	draw_circle(p,4,Color("aef9e9"))
	p+=Vector2(10,-10)
	var l:=9.0+pulse*13
	var gleam:=PackedVector2Array()
	for i in 8:
		gleam.append(p+Vector2.from_angle(i*TAU/8)*(l if i%2==0 else 3.0)*Vector2(.69,1))
	draw_colored_polygon(gleam,Color("ffffec"))

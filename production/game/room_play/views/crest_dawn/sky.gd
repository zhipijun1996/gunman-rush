extends "../dawn/vista.gd"
## From the top of the headrace only the higher vanes are clear of
## the cloud banks. The far horizon is painted on the P06 sky plate.
const Weather = preload("weather.gd")
var air: Weather

func landscape() -> void:
	var sky_light := Color.WHITE.lerp(Color("94c4e3"),air.wind*.78)
	sky_light = sky_light.lerp(Color("ffafc8"),air.last*.52)
	var size := .867
	var origin := air.SUN-Vector2(1064,260)*size
	draw_texture_rect(Dawn.SKY,Rect2(origin,Dawn.SKY.get_size()*size),false,sky_light)
	var cloud := Color("185472").lerp(Color("2c2c51"),air.last*.84)
	wash(Rect2(-90,-60,1020,232),Color(cloud,.45+.34*air.wind),Color(cloud,0.))
	var blush := Color(Color("fdac8e"),air.last*.57)
	wash(Rect2(-90,124,1020,185),Color("fff3c100"),blush)
	wash(Rect2(-90,309,1020,117),blush,Color(blush,0.))
	# Backlight flares around the turning cloth. Leave the lower third
	# relatively quiet even when the upper sky deepens.
	glow(air.SUN,243,"fff3af",.28+.34*air.clear)
	glow(air.SUN,119,"ffeba2",.42)
	glow(air.SUN,68,"fff6bc",.66)
	draw_arc(air.SUN,52,-1.94,.38,44,Color("fff7c499"),.79,true)
	draw_arc(air.SUN,53,1.4,2.53,21,Color("ffda936c"),1.3,true)
	wash(Rect2(-90,193,1020,305),Color("f5c6b000"),Color("60919b"))
	view = Rect2(-50,-50,900,550)
	clock = air.gust_clock*.75
	mill(647,285,.078,.39,Vector2.ZERO)
	mill(601,284,.044,.25,Vector2.ZERO)
	mill(782,262,.123,.45,Vector2.ZERO)
	_birds()
	for i in 17:
		var pose := air.clock*.53+i*1.64
		var a := air.SUN+Vector2(5,8)
		var direction := Vector2(-1.8+.187*i+.054*cos(pose),1)
		var b := a+direction*298.
		var w := Vector2(9.+7.*sin(i*5.4),0)
		var light := Color(Color("ffe6a4"),.049+.039*sin(pose)+.04*air.clear)
		var end := Color(light,0.)
		draw_polygon([a,a+w*.1,b+w*3.,b],[light,end,end,end])
		var c := a+direction*30.
		draw_polygon([c,c+w*.4,b+w,b],[end,light,end,end])

func _birds() -> void:
	# The vanguard turns first. The flock recedes into the bright cloud
	# before crossing the painted horizon again.
	for i in 8:
		var age := fposmod(.31+air.clock*.037-i*.004,1.)
		var a := Vector2(878.-990.*age,77+43.*sin(4.*age+i*.19)+26*cos(i*8.12))
		if not view.has_point(a): continue
		var rise := sin(air.clock*6.49+i*.81)
		var span := 3.2+1.43*cos(i)+2.55*age
		var tint := Color(Color("496579").lerp(Color("ffeeae"),.49+.39*cos(i*4.)),.64)
		var n := Vector2(0,-.74*span*rise)
		var wing := Vector2(span,.22*span)
		slash(a,a+wing+n,.91,tint,-.78)
		slash(a,a-wing+n,.74,tint,.72)

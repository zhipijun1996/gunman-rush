extends "../dawn/vista.gd"
## Colour collects in the troughs of the high fields. The valley and the
## revolving wheel lose their hard edges in the airborne chaff.
const Weather = preload("weather.gd")
var air: Weather

func landscape() -> void:
	view = Rect2(-30,-30,860,510)
	clock = air.gust_clock
	var fog := Color("9ed2bd").lerp(Color("86acbc"),air.wind).lerp(Color("bb90a3"),air.last*.49)
	wash(Rect2(-40,144,880,253),Color(fog,0.),Color(fog,.61))
	field(1,Vector2(-385,250),Vector2(.513,.377),Color("ffead4ce"))
	wash(Rect2(-40,234,880,219),Color(fog,0.),Color(fog,.67))
	field(3,Vector2(-106,277),Vector2(.479,.588),Color("fdebe5da"))
	field(4,Vector2(-488,313),Vector2(.524,.762),Color("fcf0eedd"))
	var veil := Color("66939c").lerp(Color("566f8f"),air.wind).lerp(Color("625076"),air.last)
	wash(Rect2(-40,272,880,212),Color(veil,0.),Color(veil,.62))
	glow(air.SUN+Vector2(-47,119),298,"ffe3af",.36+.14*air.clear)
	glow(air.SUN+Vector2(-127,221),234,"ffe5b9",.16)
	glow(air.AXLE+Vector2(115,-56),174,"ffcda3",.21)
	for i in 7:
		var a := air.SUN+Vector2(-26+9*i,7*cos(i))
		var axis := Vector2(-1.2+.19*i+.071*cos(.56*air.clock+i),1.)
		var b := a+axis*(355.+28.*sin(i))
		var lit := Color(Color("fff4cb"),.075+.042*sin(i+air.clock*.72))
		var dark := Color(lit,0.)
		var w := Vector2(19.+13.*sin(i*11),0)
		var mid := a.lerp(b,.58)
		draw_polygon([a-w*.15,a+w*.15,mid+w,mid-w],[dark,dark,lit,dark])
		draw_polygon([mid-w,mid+w,b+w*1.6,b-w*1.6],[dark,lit,dark,dark])

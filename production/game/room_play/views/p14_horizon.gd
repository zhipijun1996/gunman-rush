extends "p14_ink.gd"
## Far ridges and sunlight scroll together behind the mill and foundry.

func _draw() -> void:
	draw_rect(Rect2(-640,-640,2800,2300),Color("182a3a"))
	wash(Rect2(-256,-130,2112,555),Color("4496b2"),Color("fff4ce"))
	wash(Rect2(-256,425,2112,360),Color("fff4ce"),Color("d98f61"))
	var sun := Vector2(615,313)
	for i in range(20,0,-1):
		draw_circle(sun,54+9*i,Color("fff1a211"))
	draw_circle(sun,51,MILK,true,-1,true)
	for cloud: Vector3 in [Vector3(155,155,1.7),Vector3(603,205,.96),Vector3(415,278,.63),Vector3(735,351,.58),Vector3(876,235,1.2)]:
		draw_set_transform(Vector2(cloud.x,cloud.y),-.055,Vector2.ONE*cloud.z)
		patch([-138,0,-44,-9,-30,-14,-8,-14,7,-22,37,-25,76,-16,92,-16,121,-4,149,0,227,-5,159,5,90,6,25,2],Color("fff8daae"))
		patch([17,14,139,12,58,17],Color("fff8dac5"))
	draw_set_transform(Vector2.ZERO)
	_ridge(407,25,119,0,Color("dfd5a4"))
	_ridge(420,17,94,.4,Color("bed0a8"))
	_ridge(447,25,137,2.8,Color("8fb699"))

func _ridge(y: float, height: float, period: float, shift: float, color: Color) -> void:
	var points := PackedVector2Array([Vector2(-256,650)])
	for x in range(-256,1857,16):
		points.append(Vector2(x,y+height*sin(x/period+shift)+6*cos(x*.026)))
	points.append(Vector2(1856,650))
	draw_colored_polygon(points,color)

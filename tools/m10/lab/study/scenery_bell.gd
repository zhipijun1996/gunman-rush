extends RefCounted
# Large seed-head shared by dew and insect study. Pure drawing, no clock.
static func shape(canvas:Node2D, xy:Array, colors:Array):
	var p:=PackedVector2Array()
	var c:=PackedColorArray()
	for i in range(0,xy.size(),2):
		p.append(Vector2(xy[i],xy[i+1]))
		c.append(colors[(i>>1)%colors.size()])
	canvas.draw_polygon(p,c)

static func paint(canvas:Node2D, at:Vector2, flash:float=0.0, size:Vector2=Vector2(30,34)):
	var level:=clampf(flash,0,1)
	var ink:=Color("19162b")
	var copper:=Color("cd6439").lerp(Color("319485"),level)
	var gold:=Color("ffba55").lerp(Color("61ffdb"),level)
	var shine:=Color("fff4ad").lerp(Color("e8fff1"),level)
	var dark:=Color("763341").lerp(Color("1e5e6c"),level)
	var enamel:=Color("24535d").lerp(Color("1ebba2"),level)
	var edge:=Color("4a9383").lerp(Color("94ffdf"),level)
	canvas.draw_set_transform(at,0,size/Vector2(30,34))
	shape(canvas,[0,-17,4,-15,5,-12,9,-10,11,-3,15,3,15,6,10,8,4,8,0,9,-6,8,-11,8,-15,6,-15,3,-11,-3,-9,-10,-5,-12,-4,-15],[ink])
	shape(canvas,[0,1,6,9,0,17,-6,9],[ink])
	shape(canvas,[0,5,4,9,0,14,-4,9],[shine,gold,copper,shine])
	shape(canvas,[0,5,0,13,-3,9],[gold,shine,shine])
	shape(canvas,[-13,4,-9,-2,-8,-8,-4,-11,0,-12,6,-10,9,-5,10,-1,13,4],[gold,copper,gold,shine,gold,copper,dark,copper,gold])
	shape(canvas,[-11,1,-8,-5,-4,-7,0,-8,6,-6,9,-3,11,2,2,0,-4,0],[ink,edge,edge,enamel,enamel,ink,ink,enamel,enamel])
	shape(canvas,[-13,4,-8,1,0,0,8,1,13,4,13,6,7,4,0,3,-8,4,-13,6],[gold,shine,shine,gold,copper,dark,copper,gold,copper,gold])
	for s in [-1,1]:
		shape(canvas,[s*1,-11,s*5,-13,s*10,-14,s*7,-9,s*3,-8],[ink])
		shape(canvas,[s*2,-10,s*8,-13,s*6,-10,s*4,-9],[edge,shine,edge,enamel])
		shape(canvas,[s*6,-5,s*7,-3,s*6,-2,s*5,-3],[shine,gold,copper,gold])
	shape(canvas,[0,-6,2,-4,0,-1,-2,-4],[shine,gold,copper,shine])
	canvas.draw_circle(Vector2(0,-13),2,gold,true,-1,true)
	canvas.draw_circle(Vector2(-.5,-14),1,shine,true,-1,true)
	canvas.draw_set_transform(Vector2.ZERO)

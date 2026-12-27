extends "../dawn/vista.gd"
## Through the open loft the mill is still at work. The far pink
## banks climb faster than the organ case as the carriage rises.
const Strokes = preload("../causeway_dawn/strokes.gd")
var marks := Strokes.new()

func landscape() -> void:
	sky(Vector2(318,145),Vector2(.34,.38),.57)
	mill(615,339,.133,.53,Vector2(.27,.27))
	mill(355,302,.08,.41,Vector2(.27,.27))
	_grain(0,212,Vector2(.49,.39))
	_grain(2,294,Vector2(.71,.45))
	_grain(4,344,Vector2(.66,.70))
	wash(Rect2(-25,105,1125,270),Color("4d829700"),Color("4e849732"))
	wash(Rect2(-25,375,1125,243),Color("4e849732"),Color("487684"))
	wash(Rect2(-25,618,1125,329),Color("487684"),Color("171b39"))
	rays(sun,780,.066)

func _grain(index: int, y: float, scale_factor: Vector2) -> void:
	var tex: Texture2D = Dawn.BANKS[index]
	var base: Vector2 = Vector2(540-1500*scale_factor.x,y)+travel*Dawn.PARALLAX[index]
	var height := Vector2.DOWN*tex.get_height()*scale_factor.y
	var step := 24.*scale_factor.x
	if base.y>view.end.y+22 or base.y+height.y<view.position.y-20: return
	var start := maxi(0,floori((view.position.x-base.x-36)/step))
	var stop := mini(125,ceili((view.end.x-base.x+36)/step))
	var previous: Vector2
	var old: Color
	var uv := PackedVector2Array()
	for n in range(start,stop+1):
		var q := base+Vector2(n*step,0)
		var wind := Wind.field(-q.x,q.y+82,clock)-.5
		var tip := q+Vector2(9,5)*wind*(.71+index*.21)
		var col := Color.WHITE.lerp(Color("cbd2fc"),.18-wind*.29)
		if n>start:
			var u := n/125.
			marks.face([previous,tip,q+height,q-Vector2(step,0)+height],[old,col,Color.WHITE,Color.WHITE])
			uv.append_array([Vector2(u-.008,0),Vector2(u,0),Vector2(u,1),Vector2(u-.008,1)])
		previous = tip
		old = col
	marks.finish(self,uv,tex.get_rid())

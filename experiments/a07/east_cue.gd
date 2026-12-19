extends Node2D
## Project the pennant behind the player. The header stays free for door notices.
const FONT := DemoClockworkTheme.FONT
const INK := Color("#18273a")
const TEAL := Color("#22575a")
const BRASS := Color("#eda862")
const JADE := Color("#90ffde")
const IVORY := Color("#fff4c8")

var site: WorldRoomEncounter
var time := 0.0

func present(encounter: WorldRoomEncounter, t: float) -> void:
	site = encounter
	time = t
	queue_redraw()

func _draw() -> void:
	var frame := get_global_transform_with_canvas()
	var viewport := get_viewport_rect().size
	var foot := (site.get_global_transform_with_canvas() * Vector2(0,18)).round()
	var player := site.session.player
	var ready := site.hint.visible and player.is_on_floor()
	var back := player.global_position.x > site.global_position.x and not ready
	var pulse := .5 + .5*sin(time*4.2)
	# Screen pixels keep the lettering sharp at the ordinary 1.6x follow zoom.
	draw_set_transform_matrix(frame.affine_inverse())
	var sign := Vector2(clampf(foot.x,180,viewport.x-180),clampf(foot.y-159,115,viewport.y-70))
	var rider := player.get_global_transform_with_canvas().origin
	var clearance := 1.0-smoothstep(172,286,absf(rider.x-sign.x))
	sign.y = lerpf(sign.y,maxf(115,minf(sign.y,rider.y-116)),clearance)
	sign = sign.round()
	var offscreen := foot.x > viewport.x-20
	var title := "东台"
	var instruction := site.session.controller.router.interact_prompt("确认胜利")
	if offscreen:
		title = "清场"
		instruction = "前往东台  →"
	elif back:
		title = "← 回东台"
	elif ready:
		instruction = site.hint.text
	if not offscreen:
		_landing(foot,frame.x.length(),ready,pulse)
		_pendant(sign,foot,pulse)
	_plate(sign,title,instruction,ready)

func _landing(foot: Vector2, zoom: float, ready: bool, pulse: float) -> void:
	var span := zoom*60
	for side in [-1,1]:
		var tip := foot + Vector2(side*span,-2)
		var end := tip - Vector2(side*span,0)
		draw_line(tip,end,INK,6)
		draw_line(tip,end,JADE if ready else IVORY,3)
		for i in 4:
			var p := tip - Vector2(side*(8+i*12),6)
			draw_line(p+Vector2(side*4,-4),p,INK,5,true)
			draw_line(p+Vector2(side*4,-4),p,JADE,2,true)
		for i in 5:
			draw_circle(tip,6+i*(2+pulse),Color(JADE,.11))
		draw_circle(tip,7,INK)
		draw_circle(tip,5,BRASS)
		draw_circle(tip,3,JADE if ready else IVORY)

func _pendant(sign: Vector2, foot: Vector2, pulse: float) -> void:
	var p := Vector2(foot.x,sign.y+47+6*pulse)
	var top := Vector2(clampf(foot.x,sign.x-72,sign.x+72),sign.y+18)
	draw_line(top,p,INK,4,true)
	draw_line(top,p,BRASS,2,true)
	draw_circle(p,11,INK)
	draw_circle(p,8,BRASS)
	draw_circle(p,6,TEAL)
	draw_circle(p,3,IVORY)
	var v := PackedVector2Array([p+Vector2(-12,11),p+Vector2(0,19),p+Vector2(12,11)])
	draw_polyline(v,INK,8,true)
	draw_polyline(v,JADE,4,true)

func _plate(c: Vector2, title: String, action: String, ready: bool) -> void:
	var a := ceilf(FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x)
	var b := ceilf(FONT.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x)
	var w := ceilf((a+b)*.5)+36
	var plate := PackedVector2Array()
	for pt in [Vector2(-w,0),Vector2(-w+15,-23),Vector2(w-15,-23),Vector2(w,0),Vector2(w-15,23),Vector2(-w+15,23),Vector2(-w,0)]:
		plate.append(c+pt)
	draw_colored_polygon(plate,TEAL if ready else INK)
	draw_polyline(plate,INK,6,true)
	draw_polyline(plate,JADE if ready else BRASS,2,true)
	var start := c+Vector2(-w+23,8)
	draw_string(FONT,start,title,HORIZONTAL_ALIGNMENT_LEFT,-1,22,IVORY)
	var seam := c + Vector2(-w+36+a,0)
	draw_line(seam-Vector2(0,12),seam+Vector2(0,12),BRASS,2)
	draw_string(FONT,start+Vector2(a+26,0),action,HORIZONTAL_ALIGNMENT_LEFT,-1,22,JADE)

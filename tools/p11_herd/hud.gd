extends Node2D
# A narrow brass buckle with five enamel hearts and the current wallet balance.
const INK := Color("172e3a")
const BRASS := Color("dfaa59")
const GOLD := Color("ffec60")
const HEART := ["  xx  xx "," xxxxxxxx"," xxxxxxxx","  xxxxxx ","   xxxx  ","    xx   "]
var room
var pulse := -100

func _process(_dt):
	for e in room.events:
		if e.kind in ["coin","hurt"]: pulse = room.tick
	queue_redraw()

func _draw():
	var shine := clampf(1 - (room.tick-pulse)/18.0,0,1)
	draw_rect(Rect2(15,15,132,23),INK)
	draw_rect(Rect2(16,16,130,21),BRASS)
	draw_rect(Rect2(17,17,128,19),INK)
	for i in 5:
		var base := Vector2(19+16*i,20)
		var full: bool = room.hp > i
		var enamel := Color("ff7860") if full else Color("47565a")
		if i == room.hp: enamel = enamel.lerp(Color.WHITE,shine)
		for y in HEART.size():
			for x in HEART[y].length():
				if HEART[y][x] == "x":
					draw_rect(Rect2(base+Vector2(floorf(x*1.5),y*2),Vector2(2,2)),enamel)
		if full: draw_rect(Rect2(base+Vector2(3,2),Vector2(3,2)),Color("ffe8b4"))
	var face := Vector2(110,26)
	draw_circle(face,15,INK)
	draw_circle(face,13,BRASS)
	draw_circle(face,11,INK)
	var frames: SpriteFrames = PixelVfx.CLIPS[&"coin-turn"]
	draw_texture(frames.get_frame_texture(&"default",0),face-Vector2(12,12))
	draw_string(ThemeDB.fallback_font,Vector2(126,32),str(room.wallet.gold),
		HORIZONTAL_ALIGNMENT_CENTER,18,16,GOLD.lerp(Color.WHITE,shine))

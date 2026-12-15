extends Node2D
const FONT=preload("res://bell/story.otf")
const INK=Color("081123")
const MILK=Color("fff7df")
const GOLD=Color("ffdb86")
const ICE=Color("9aeaff")
var g
func p(x,y):return Vector2(x,y)
func a(c,b):return Color(c,b)
func line(v,w,c,b=2):draw_line(v,w,c,b,true)
func label(x,y,txt,size,c=MILK,width=650):
	var pos=p(x-width/2.0,y)
	draw_string_outline(FONT,pos,txt,HORIZONTAL_ALIGNMENT_CENTER,width,size,6,a(INK,.9))
	draw_string(FONT,pos,txt,HORIZONTAL_ALIGNMENT_CENTER,width,size,c)
func panel(rect,fill,rim,r=15):
	var style=StyleBoxFlat.new()
	style.set_corner_radius_all(r)
	style.set_border_width_all(1)
	style.bg_color=fill
	style.border_color=rim
	draw_style_box(style,rect)
func dia(v,h,c):draw_colored_polygon([v-p(0,h),v+p(h*.72,0),v+p(0,h),v-p(h*.72,0)],c)
func tip():
	var x=g.player.position.x
	var y=g.player.position.y
	if g.has(8):return ""
	if g.now=="drive" and abs(x-3130)<70 and not g.has(1):
		return "左杆上推  ·  松开棘轮" if g.input.enabled else "按 W  ·  松开棘轮"
	if g.room==0:
		if x<440 and not g.has(4):return "沿麦渠走下路，或借风登上翼架"
		if g.has(4) and y< -240:return "向左落下，找回失落的钟舌"
		if g.has(4):return "借吊台回到上层"
	if g.room==1:
		if not g.has(1):return "沿下层向右  ·  找到金钟"
		if y> -120:return "站在有翅膀的吊台上，等左侧配重下沉"
		if not g.has(2) and x>2440:return "击开左边发光的铜扣，或反冲飞越"
	if g.room==2 and g.has(4) and x>933:return "向右下方瞄准，松手借反冲向左飞"
	return ""
func _draw():
	if g.menu:
		card()
		return
	if not g.tour:
		panel(Rect2(22,19,242,49),a(INK,.77),a(GOLD,.52),22)
		for i in 5:
			var q=p(44+22*i,44)
			dia(q,11,Color("955548"))
			dia(q,8,Color("ff8357") if i<g.hp.current else INK)
		for i in 4:dia(p(170+i*23,44),9,ICE if g.seeds&(1<<i) else Color("576580"))
		if not g.input.enabled:label(1118,54,"M 地图   P 暂停",19)
	if g.fade>0:
		var alpha=clampf(g.fade*3,0,1)
		if alpha>.15:
			panel(Rect2(380,18,520,90),a(INK,.72*alpha),a(GOLD,.39*alpha),12)
			label(640,56,g.message,29,a(GOLD,alpha),510)
			label(640,90,g.sub,21,a(MILK,alpha),514)
	elif not g.tour:
		var text=tip()
		if text!="":
			panel(Rect2(357,619,566,51),a(INK,.78),a(GOLD,.46),25)
			label(640,652,text,22,MILK,556)
	if g.actor.air_focus_ability.active:
		var pos=(g.player.position-g.view)*g.cam.zoom+p(640,360)
		draw_arc(pos,51,-PI/2,-PI/2+TAU*g.actor.air_focus_ability.stamina/100.0,48,ICE,3)
func card():
	draw_rect(Rect2(0,0,1280,720),a(INK,.92))
	label(640,103,"风歇之时" if g.menu==1 else "风铃平原",40,GOLD)
	if g.menu==2:
		for d in g.decks.values():
			var q=p(120+d.x*.31,436+d.y*.353)
			line(q,q+p(d.w*.31,0),GOLD if d.kind=="lift" else MILK,5)
		for i in 4:
			if not g.seeds&(1<<i):
				var seed=g.L.SEEDS[i]
				dia(p(120+seed.x*.31,436+seed.y*.353),7,ICE)
		dia(p(120+g.player.position.x*.31,436+g.player.position.y*.353),12,Color("ff735b"))
		label(413,155,"风止钟庭",21)
		label(378,553,"逆风收割场",21)
		label(970,155,"倒悬磨坊",21)
		label(640,611,"朱红  ·  你的位置        湖蓝  ·  风羽        金色  ·  吊台",20,GOLD)
	else:
		label(640,195,"沿谷底向东，穿过磨坊，循着高处的钟声回来。",24)
		label(640,261,"左杆移动、上推互动   ·   右杆瞄准，松手反冲",22)
		label(640,314,"键盘 A D 移动，空格跳跃，W 互动，鼠标瞄准松开",21)
		panel(Rect2(369,407,245,91),a(GOLD,.14),GOLD)
		panel(Rect2(666,407,245,91),a(ICE,.14),ICE)
		label(491,463,"回到落脚点",26)
		label(788,463,"打开声音" if AudioServer.is_bus_mute(0) else "关闭声音",26)
	label(640,665,"轻触空白处继续",23)

extends Node2D
var trial

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),Color(c))

func line(x1,y1,x2,y2,c,w=1):
	draw_line(Vector2(x1,y1),Vector2(x2,y2),Color(c),w,true)

func wheel(x,y,r,v):
	draw_circle(Vector2(x,y),r,Color("3c4b56"))
	draw_arc(Vector2(x,y),r-2,0,TAU,44,Color("bba17a"),2,true)
	for i in 6:
		var a = v+i*TAU/6
		line(x,y,x+(r-4)*cos(a),y+(r-4)*sin(a),"94856c",1.6)
	draw_circle(Vector2(x,y),3,Color("ffd791"))

func terrain(r):
	var x = r[0]
	var y = r[1]
	var w = r[2]
	var h = r[3]
	box(x,y,w,h,"202d39")
	box(x+3,y+4,w-6,h-8,"293946")
	for i in range(1,int(w/62)):
		line(x+i*62,y+9,x+i*62,y+h-5,"23303c")
	for i in range(1,int(h/61)):
		line(x+4,y+i*61,x+w-4,y+i*61,"23303c")
	box(x,y,w,11,"465d65")
	box(x,y,w,3,"bbdbcf")
	for i in range(18,int(w-4),28):
		box(x+i,y+6,3,2,"779791")

func plank(x,y,w,lift):
	var c = "ffca70" if lift else "d3eade"
	if not trial.baseline:
		c="ddfff2"
	box(x,y,w,13,"202d39")
	box(x,y,w,3,c)
	box(x+3,y+4,w-6,5,"946744" if lift and trial.baseline else "657e7e")
	for i in range(8,int(w-4),15):
		line(x+i,y+4,x+i-4,y+9,"3d4145",2)
	for t in [x+5,x+w-8]:
		box(t,y+4,4,9,"ffca70" if lift else "a6b8ad")

func _draw():
	var t = trial.tick/60.0
	box(-300,-300,3600,2400,"596d78")
	for y in range(0,1800,50):
		line(0,y,2950,y,"60747f",.6)
	for x in range(0,3000,50):
		line(x,0,x,1700,"60747f",.6)
	if not trial.baseline:
		backdrop(t)
	for i in 430:
		var x = fmod(i*289.33+t*(18+i%8*5),3000)
		var y = fmod(i*761.61,1800)+sin(i+t*1.8)*6
		line(x,y,x+i%6+1,y-1,"c8dbcc67",1.2)
	for r in trial.plan.ground:
		terrain(r)
	for r in trial.plan.ledges:
		plank(r[0],r[1],r[2],false)
	if not trial.baseline:
		hoist(t)
		exit_mark()
		return
	for i in trial.lifts.size():
		var r = trial.plan.lifts[i]
		var p = trial.lifts[i].position
		var a = Vector2(r[0],r[1])
		var b = Vector2(r[3],r[4])
		var center = Vector2(r[2]*.5,6)
		var v = (p-a).length()/13
		draw_line(a+center,b+center,Color("30404e"),5,true)
		draw_line(a+center,b+center,Color("c4ab82"),1.5,true)
		wheel(a.x+center.x,a.y+6,13,v)
		wheel(b.x+center.x,b.y+6,13,v)
		plank(p.x,p.y,r[2],true)
	var pan = trial.lifts[0].position
	for col in [pan.x+4,pan.x+222]:
		box(col,989,3,pan.y-989,"715b48")
		wheel(col+1,988,10,pan.y/12)
	for i in 24:
		box(pan.x+14+(i*37)%200,pan.y-6-(i*19)%7,4,3,"f4c26d")
	var spill = clampf((trial.cycle-175)/36.0,0,1)
	for i in 100:
		var k = fmod(i*0.389+t*0.73,1)
		var x = 1510+690*k
		var y = 1025-70*sin(k*PI)-fmod(i*7.1,42)+7*sin(i+t*6)
		if k<=spill or k>.54:
			line(x,y,x+4,y+.5,"ffdd8c",1.3)
	for x in [1100,1230,1580,1970,2160,2285,2415,2545]:
		for r in trial.plan.ground:
			if x==r[0]:
				box(x,r[1],11,10,"fad388")
				box(x+4,r[1]+16,3,15,"957d5d")
	exit_mark()

func exit_mark():
	for y in range(756,836,22):
		line(2900,y,2908,y+6,"e4daa8",2)
		line(2908,y+6,2900,y+12,"e4daa8",2)

func backdrop(t):
	# Soft backlighting above the inlet and across the weighing floor.
	for i in 21:
		line(1450+i*20,1030,700+i*20,1710,"cbecdf0a",123)
	box(1425,715,155,815,"2b374670")
	var spill = smoothstep(134,208,trial.cycle)
	if spill>0:
		for i in 12:
			var c = Color("f4e6bc")
			c.a=0.022*spill
			draw_line(Vector2(1480,941+i*5),Vector2(1520+spill*505,720+i*23),c,74,true)
	# Falling grain marks depth without tracing a second walkable silhouette.
	for i in 25:
		var k = fmod(t*.68+i*.158,1)
		var x = 2265+22*sin(i*37.48)+31*k
		var y = 743+148*k
		line(x,y,x+1,y+3,"dec899",1.5)

func hoist(t):
	var p = trial.lifts[0].position
	box(1425,715,155,12,"283946")
	for x in [1433,1570]:
		box(x,727,3,p.y-727,"3b4651")
		wheel(x+1,728,11,p.y/12)
	for i in 26:
		var k = fmod(t*.48+i*.137,1)
		var y = 1500-490*k
		var x = 1412+6*sin(7*k+i*37)
		if abs(y-p.y)>56:
			line(x,y,x+2,y-5,"e6d098",1.4)
	if trial.cycle>166:
		for i in 16:
			var k = fmod(i*.337+t*.63,1)
			if k>clampf((trial.cycle-170)/72.0,0,1):
				continue
			var x = 1415-239*k
			var y = 949-112*k-17*sin(5*k+i*11)
			line(x,y,x-4,y-2,"e5d6ad",1.5)
	# The cargo is visible beneath the safe landing strip.
	box(p.x+7,p.y+11,141,24,"344451")
	for i in 28:
		box(p.x+12+(i*37)%126,p.y+16+(i*5)%13,5,3,"d9b877")
	box(p.x+7,p.y+32,141,4,"826c54")
	plank(p.x,p.y,155,true)
	for x in [p.x+22,p.x+118]:
		line(x,p.y+25,x+7,p.y+19,"cedfd6",1.6)
		line(x+7,p.y+19,x+14,p.y+25,"cedfd6",1.6)

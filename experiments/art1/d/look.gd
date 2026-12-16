extends Node2D
# 飞絮邮航
const U = 1.25
const INK = 0x39264c
const DARK = 0x241b3c
const LIGHT = 0xfff7c5
const MILK = 0xffffef
const PINK = 0xf44883
const LIME = 0xdafa71
var g
var s
var t = 0.0
var rng = RandomNumberGenerator.new()
var canvas
var sky
var field
var stage
var color_cache = {}
var flowers = []
var mills = []
func present(layout: Dictionary, state: Dictionary) -> void:
	g = layout
	s = state
	t = floorf(s.time * 15.0) / 15.0
	if sky == null:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rng.seed = 454629
		canvas = Image.create(2520,1520,false,Image.FORMAT_RGBA8)
		backdrop()
		sky = ImageTexture.create_from_image(canvas)
		canvas.fill(Color.TRANSPARENT)
		hills()
		field = ImageTexture.create_from_image(canvas)
		canvas.fill(Color.TRANSPARENT)
		islands()
		stage = ImageTexture.create_from_image(canvas)
		canvas = null
	queue_redraw()

func col(v) -> Color:
	if v is Color: return v
	if not color_cache.has(v): color_cache[v] = Color.hex((int(v)<<8)|255)
	return color_cache[v]

func mix(a,b,f):
	return col(a).lerp(col(b),clampf(f,0,1))
func r(i,j): return rng.randi_range(i,j)
func pick(a): return a[r(0,a.size()-1)]
func rect(x,y,w,h,c):
	if w <= 0 or h <= 0: return
	var ix = roundi(x/U)
	var iy = roundi(y/U)
	var iw = maxi(1,roundi((x+w)/U)-ix)
	var ih = maxi(1,roundi((y+h)/U)-iy)
	if canvas:
		canvas.fill_rect(Rect2i(ix,iy,iw,ih),col(c))
	else:
		draw_rect(Rect2(ix*U,iy*U,iw*U,ih*U),col(c))

func oval(x,y,w,h,c):
	if w<=0 or h<=0:return
	var hh = roundi(h/U)
	for i in range(-hh,hh+1):
		var u = maxf(U,w*sqrt(1-pow(i/(hh+0.4),2)))
		rect(x-u,y+i*U,2*u,U,c)

func line(x,y,a,b,c,w=U):
	var n = maxi(1,ceili(max(abs(a-x),abs(b-y))/U))
	for i in n+1:
		var f = i*1.0/n
		rect(x+(a-x)*f,y+(b-y)*f,w,w,c)

func poly(q,c):
	var low = 3000.0
	var high = -3000.0
	var n = q.size()
	for i in range(1,n,2):
		low = minf(low,q[i])
		high = maxf(high,q[i])
	for j in range(roundi(low/U),roundi(high/U)):
		var y = (j+0.5)*U
		var crossx = []
		for i in range(0,n,2):
			if (q[i-1]>y)!=(q[i+1]>y):
				crossx.append(q[i]+(q[i-2]-q[i])*(y-q[i+1])/(q[i-1]-q[i+1]))
		crossx.sort()
		for i in range(0,crossx.size()-1,2):
			rect(crossx[i],j*U,crossx[i+1]-crossx[i],U,c)

func cloud(x,y,size):
	var lobes = []
	for i in 18:
		var v = i/17.0
		lobes.append([x+(v*2-1)*size,y-size*0.24*sin(PI*v),size*r(11,22)*0.01*(0.42+sin(PI*v))])
	for j in 4:
		for b in lobes:
			oval(b[0]-j*b[2]*0.12,b[1]+j*b[2]*0.22,b[2]*1.35,b[2],[0xfffeca,0xfff5ca,0xffdebe,0xf1cccf][j])
	for i in 55:
		var a = x+r(-size*1.1,size*1.1)
		var z = y+r(-size*0.15,size*0.36)
		if i%4==0:oval(a,z,r(12,39),r(2,10),0xffdfc3)
		rect(a,z,r(10,size*0.42),r(1,4),pick([0xffedc8,0xffe0c4,0xfff6d0]))
	for b in lobes:
		for i in 3:
			var u = b[0]+r(-b[2],b[2])
			var v = b[1]-r(0,b[2]*0.65)
			var w = r(6,21)
			oval(u,v,w*1.48,w*0.82,0xffe2c3)
			oval(u-w*0.21,v+4,w*1.32,w*0.84,0xf1cccf)

func backdrop():
	for y in 950:
		var c = mix(0x51afda,0x8fe5ed,y/395.0) if y<395 else mix(0x8fe5ed,0xfff2c3,(y-395)/510.0)
		rect(0,y*U,3150,U,c)
	rect(0,1187.5,3150,715,0xfff2c3)
	for i in 70:
		oval(r(20,3150),r(0,690),r(15,160),r(1,4),0xc2eef2)
	# Several translucent glazes, blended over the sky.
	var base = canvas
	canvas = Image.create(2520,1520,false,Image.FORMAT_RGBA8)
	for i in range(32,0,-1):
		var radius = 60+0.31*i*i
		var q = Rect2i(300,20,650,650)
		canvas.fill_rect(q,Color.TRANSPARENT)
		oval(787,438,radius,radius,Color(1,0.99,0.78,0.073))
		base.blend_rect(canvas,q,q.position)
	canvas = base
	oval(787,438,64,64,MILK)
	for b in [[100,430,330],[414,550,175],[1215,431,240],[1633,576,335],[2410,374,397],[2860,277,237]]:
		cloud(b[0],b[1],b[2])
	for i in 14:cloud(r(-100,3140),r(810,890),r(180,380))
	for i in 2:
		for x in range(0,3150,2):
			var y = 907+i*140+sin(x*0.007+2*i)*61+sin(x*0.015)*42+sin(x*0.025+i)*24+r(-3,3)
			rect(x,y,2,1900-y,[0xc3c9d9,0x95c0d6][i])
			if r(0,18)==0:
				oval(x,y-12,r(3,8),r(12,34),[0xc3c9d9,0x95c0d6][i])
	mills = [[391,912,110],[1169,948,72],[1830,678,216],[2570,795,122],[2790,886,60]]
	for m in mills:
		var x = m[0]
		var y = m[1]
		var k = m[2]/120.0
		var h = y+275*k
		poly([x-21*k,y,x+21*k,y,x+55*k,h,x-51*k,h],0x9b95bf)
		poly([x-20*k,y,x+5*k,y,x+10*k,h,x-51*k,h],0xf8c6ad)
		poly([x-31*k,y+6*k,x,y-51*k,x+31*k,y+6*k],0xaa7799)
		poly([x-31*k,y+6*k,x,y-51*k,x-9*k,y+6*k],0xe89c9b)
		rect(x-2*k,y-74*k,4*k,31*k,0x9788b5)
		poly([x,y-74*k,x+32*k,y-69*k,x,y-64*k],0xda89a0)
		for j in 3:
			var yy = y+(45+j*69)*k
			rect(x-12*k,yy,8*k,17*k,0x9d80a1)
			oval(x-8*k,yy,4*k,5*k,0x9d80a1)
			rect(x-37*k,yy+29*k,74*k,5*k,0xa280a6)
			for l in 8:
				rect(x+(-35+10*l)*k,yy+17*k,2*k,13*k,0xa280a6)
			rect(x-35*k,yy+16*k,71*k,2*k,0xa280a6)
	for i in 147:
		var x = r(0,3150)
		var y = r(1036,1137)
		var h = r(13,88)
		oval(x,y,r(4,18),h,0x78aec1)

func blades(m):
	var x = m[0]
	var y = m[1]
	var k = m[2]
	for j in 4:
		var v = Vector2.RIGHT.rotated(j*PI*0.5+t*0.21+1.21+m[0])*k
		var w = v.orthogonal()
		var p = Vector2(x,y)
		for b in [[0.22,1.0,0,0.185,0xb37f9d],[0.23,0.98,0.03,0.17,0xffe2b4],[0.79,0.855,0.03,0.17,0xe9a492],[0.92,0.98,0.03,0.17,0xe9a492]]:
			var a = p+v*b[0]+w*b[2]
			var z = p+v*b[1]+w*b[2]
			var f = w*(b[3]-b[2])
			poly([a.x,a.y,z.x,z.y,z.x+f.x,z.y+f.y,a.x+f.x,a.y+f.y],b[4])
		line(x,y,x+v.x,y+v.y,0x9d7c9e,3.5)
	oval(x,y,k*0.085,k*0.085,0x9d7c9e)
	oval(x,y-2,k*0.061,k*0.061,0xeaa8a0)


func hills():
	for i in 4:
		var shadow = [0x65a4ba,0x549ca6,0x41889a,0x306078][i]
		var mid = [0x77c0bd,0x72bfa5,0x45a593,0x388080][i]
		var sun = [0x9ed8b1,0x9ad9a1,0x89d391,0x60b58f][i]
		for x in range(0,3150,2):
			var y = 1085+i*205+sin(0.006*x+1.7*i)*78+sin(0.012*x+1.3)*24
			rect(x,y,2,1900-y,shadow)
			var h = 60+38*sin(0.01*x-0.9*i)+r(-3,3)
			rect(x,y-3,2,h+4,mid)
			rect(x,y-4,2,h*0.37+r(0,6),sun)
			if r(0,9)==0:
				line(x,y,x+r(3,11),y-r(7,17),sun,3)
			if r(0,5)==0:
				rect(x,y+r(0,79),r(4,22),r(2,4),pick([mid,sun]))
			if r(0,54)==0 and i<3:
				var u = r(20,112)
				var w = u*0.21
				oval(x,y-u*0.61,w,u*0.71,shadow)
				oval(x-w*0.24,y-u*0.79,w*0.76,u*0.5,mid)
				oval(x-w*0.43,y-u*1.0,w*0.45,u*0.29,sun)
				for j in 25:
					var z = r(5,u*1.03)
					rect(x+r(-w*0.64,w*0.6),y-z,r(1,4),r(2,6),mid if j%2 else shadow)
				line(x,y,x,y-u*0.66,shadow,2)
				line(x,y-10,x-w*0.55,y-u*0.37,shadow,2)
		for j in 158:
			var x = r(7,3130)
			var y = 1085+i*205+sin(0.006*x+1.7*i)*78+sin(0.012*x+1.3)*24
			for k in 17:
				var a = x+r(-31,31)
				var u = y+r(-4,99)
				rect(a,u,r(4,31),r(1,4),mix(mid,shadow,r(0,5)*0.15))
				if k%3==0:rect(a,u,r(2,5),r(1,3),mix(sun,LIGHT,0.24))
		for j in 32:
			var x = r(5,3140)
			var y = 1085+i*205+sin(0.006*x+1.7*i)*78+sin(0.012*x+1.3)*24
			var h = r(30,114)
			line(x,y,x+h*0.2,y-h,sun,2.5)
			oval(x+h*0.2,y-h,h*0.09,h*0.11,mix(sun,LIGHT,0.45))
			oval(x+h*0.18,y-h*1.05,h*0.06,h*0.08,mix(sun,LIGHT,0.68))

	# Lighter islands of greenery, their edges picked out in blossom.
	for b in [[561,1667,146],[1251,1712,154],[1540,1435,102],[1966,1752,129],[2356,1268,75],[99,1211,122],[696,1543,73],[2602,1472,157]]:
		var x = b[0]+100
		var y = b[1]+100
		var w = b[2]
		for i in [-1,1]:
			line(x,y,x+i*w*0.15,y+w*1.8,0x355476,10)
			line(x+i*w*0.05,y+w*0.81,x+i*w*0.73,y+w*0.23,0x355476,7)
		var leaves = []
		for j in 57:
			var v = Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*w
			leaves.append([x+v.x,y+v.y*0.62,r(17,40)])
		for j in 3:
			for leaf in leaves:
				oval(leaf[0]-4*j,leaf[1]-15*j,leaf[2]*(1-j*0.08),leaf[2]*0.69,[0x28607d,0x327884,0x3b9791][j])
		for j in 150:
			var l = pick(leaves)
			var a = l[0]+r(-12,12)
			var v = l[1]+r(-42,-28)
			var c = pick([0x49afa0,0x55b191,0x408d87,0x60bb91])
			for k in 6:
				rect(a+r(-13,13),v+r(-6,6),r(2,10),r(2,4),c)
			if j%4==0:
				rect(a,v,5,5,0xffac9c)
				rect(a+4,v-2,4,4,0xffdbb5)

func turf(x,y,w):
	rect(x,y,w,20,0x163c51)
	for i in range(x,x+w-4,5):
		var h = r(10,26)
		rect(i,y+5,5,h,0x274b5e)
		rect(i,y+5,5,h-4,0x1a6761)
		oval(i+2,y+8,6,h*0.38,0x3ca35d)
		for j in 4:
			var z = r(-6,5)
			line(i+2,y+5,i+z,y+r(7,14),pick([0x69c950,0x258556,0x479146]),2.5)
		if r(0,4)==0:
			var z = r(20,88)
			for j in range(11,z,6):
				var a = i+3*sin(j*0.1)
				rect(a,y+j,1.5,8,0x295760)
				var f = pick([-1,1])
				oval(a+f*3,y+j,4,4,0x17394d)
				oval(a+f*3,y+j-2,3,3,pick([0x428461,0x318261,0x30935d]))
				rect(a+f*4,y+j-4,2,2,0x85bf50)
		line(i,y+2,i+r(0,6),y-r(2,8),pick([0x87cd44,0x6dc44d,0x4eac57]),2.5)
		if r(0,9)==0 and i<x+w-22:
			flowers.append([i,y,r(12,37),r(0,10)])
	rect(x,y,w,4,0x97e351)
	rect(x,y,w,2,LIME)
	for j in range(x,x+w-8,4):
		rect(j,y+4,r(3,11),r(1,4),pick([0x8ddc4b,0xbce843,0x63c74b]))
		if r(0,3)==0: rect(j,y,r(2,8),U,LIGHT)

func brickwork(points):
	var p = PackedVector2Array()
	var bounds = Rect2(points[0][0],points[0][1],0,0)
	var box = []
	for b in points:
		p.append(Vector2(b[0],b[1]))
		bounds = bounds.expand(p[-1])
		box.append_array(b)
	poly(box,DARK)
	for j in range(bounds.position.y+3,bounds.end.y,31):
		for x in range(bounds.position.x+3-r(0,2)*12,bounds.end.x,48):
			var w = 46
			var h = 29
			if not inside(x,j,w,h,p):
				if not inside(x,j,22,h,p):continue
				w = 22
			var c = pick([0x40375f,0x363054,0x322d57,0x4e4167,0x392f52])
			rect(x,j+2,w,h-4,c)
			rect(x+2,j,w-4,h,c)
			rect(x+2,j,w-4,2.5,mix(c,0xd99194,0.22))
			rect(x,j+2,2.5,h-4,mix(c,0xb986b8,0.20))
			rect(x+w-3,j+2,3,h-5,0x2e2246)
			for l in 4:
				rect(x+r(4,w-9),j+r(4,h-5),r(2,6),r(1,3),pick([0x2e294f,0x4e4167]))
			if r(0,4)==0 and w==46:
				gem(x+22,j+14,11,0x2e2449,0x514367,0x2a2140)
	for j in points.size():
		var a = points[j-1]
		var z = points[j]
		if a[1]==z[1] and a[0]<z[0]:turf(a[0],a[1],z[0]-a[0])
		elif a[0]==z[0]:
			var yy = minf(a[1],z[1])
			var h = absf(z[1]-a[1])
			var xx = a[0] if a[1]>z[1] else a[0]-6
			rect(xx,yy,6,h,0x4e3e6d)
			for k in range(yy,yy+h-11,14):
				rect(xx, k,6,r(2,11),pick([0x806084,0x655277,INK]))

func inside(x,y,w,h,p):
	for v in [Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)]:
		if not Geometry2D.is_point_in_polygon(v,p):return false
	return true

func gem(x,y,w,a,b,c):
	for i in 3:
		var d = w*(1-i*0.29)
		poly([x,y-d,x+d,y,x,y+d,x-d,y],[a,b,c][i])

func girder(x,y,w,vertical=false):
	rect(x,y,43 if vertical else w,w if vertical else 30,INK)
	for i in range(0,w-18,24):
		var a = x+i if not vertical else x
		var b = y+i if vertical else y
		rect(a,b,42 if vertical else 24,24 if vertical else 30,INK)
		rect(a+2,b+1,38 if vertical else 20,21 if vertical else 26,0x976056)
		rect(a+2,b+3,38 if vertical else 20,17 if vertical else 20,0x704353)
		if vertical:
			line(a+3,b+20,a+36,b+2,0x432449,5)
			line(a+3,b+18,a+36,b,0xe59a5a,3)
			line(a+3,b+2,a+36,b+19,0x432449,5)
			line(a+3,b,a+36,b+17,0xb26253,3)
		else:
			gem(a+12,b+13,10,INK,0xca8050,0x834455)
	for i in [0,1]:
		var a = x+32*i if vertical else x
		var b = y if vertical else y+21*i
		rect(a,b,11 if vertical else w, w if vertical else 9,INK)
		rect(a+2,b+1,7 if vertical else w-4,w-3 if vertical else 5,0x92505a)
		rect(a+2,b+1,2.5 if vertical else w-4,w-3 if vertical else 2.5,0xed965d)
		for j in range(0,w-12,48):
			var u = a if vertical else a+j
			var v = b+j if vertical else b
			rect(u,v,11,9,INK)
			rect(u+2,v+1,7,6,0xbe7744)
			rect(u+2,v+1,4,3,0xffd385)
	if not vertical:rect(x+1,y,w-2,2.5,0xffe186)
	else:
		for v in [y,y+w-11]:
			rect(x,v,43,11,INK)
			rect(x+1,v+2,41,7,0xb5604d)
			rect(x+1,v+2,41,2,0xffbc54)
			for u in [x+3,x+34]:
				rect(u,v+3,5,5,INK)
				rect(u,v+3,4,3,LIGHT)

func islands():
	for i in g.poly.size():
		var p = g.poly[i]
		match i:
			0:girder(1027,100,276,true)
			1:girder(1425,0,446,true)
			6:
				girder(1048,1308,640)
				girder(1606,1004,122)
				girder(1606,1034,287,true)
				girder(1646,1034,287,true)
			7:
				girder(2132,716,340)
				turf(2132,716,340)
			10:girder(1425,526,534,true)
			11:girder(1944,1004,188)
			_: brickwork(p)
	for a in g.oneway:plank(a[0],a[1],a[2])
	for b in [[68,768,110],[495,810,99],[614,1074,77],[810,1308,59],[2440,716,94],[2181,716,54],[250,1224,98],[585,1545,168],[329,1545,87],[1406,1656,129],[2270,1250,81],[2669,1250,167],[2884,852,120],[1120,572,58]]:
		flowers.append([b[0],b[1],b[2],12])

func plank(x,y,w):
	rect(x,y+2,w,10,INK)
	rect(x+3,y,w-6,14,INK)
	rect(x+3,y+1,w-6,8,0xce7051)
	rect(x+3,y+2,w-6,4,0xffbe60)
	rect(x+2,y,w-4,2.5,LIGHT)
	rect(x+10,y+11,w-20,1.5,0x85404f)
	for j in range(20,w-12,16):
		rect(x+j,y+4,2,6,0x8c4350)
	for a in [x+6,x+w-16]:
		rect(a,y-1,10,16,INK)
		rect(a+2,y,6,12,0x4a9788)
		rect(a+2,y,6,4,0x9ef6bd)
		rect(a+3,y+7,3,3,LIGHT)


const BUN = [
".......########......",
".....##oooOHHHO#....",
"....#oOOO######O#...",
"...#oOOO#YUU#YUU##..",
"...#oOOO#Ubb#Ubb##..",
"...#ooOO#baB#baB##..",
"...#OOOoo###o###O#..",
"...#ooowwwwwwwwww#..",
"...#oowWWWWWWWWWW#..",
"...#oowWWW##WWW#W#..",
"...#ooWWWW##WWW#WW#.",
"....#owppWWWWWWWW#..",
".....##wwwwWWWW##...",
"....#PP#########....",
"....#pPPPBabbba#....",
"...#o#PPPKBBBB#.....",
"..#HOo##PPP#ww#.....",
"..#OHoo#PP#WWW#.....",
"..#oooO#PKK#ww#.....",
"...###o#KKPP##......",
"......#######......."]
const PAL = {"#":0x261c3d,"o":0x874257,"O":0xd47341,"H":0xffbf42,"Y":0xffe072,"U":0xfffcd2,"b":0x64f7eb,"a":0x23b9dc,"B":0x326997,"w":0xf6caaa,"W":MILK,"p":0xff93aa,"P":0xf52b6b,"K":0x97285a}
func pixelmap(table,x,y,face):
	for j in table.size():
		for i in table[j].length():
			var key = table[j][i]
			if key!=".":rect(x+(i-10)*U*face,y+j*U,U,U,PAL[key])

func bunny():
	var x = s.hero.x
	var y = s.hero.y
	var f = s.face
	var running = abs(s.velocity.x)>20
	var beat = sin(t*19) if running else sin(t*5)
	var h = y-13+round(beat)
	var flap = 0.34+beat*0.29 if running else beat*0.21
	if not s.floor:
		flap = 0.88 if s.velocity.y<0 else 0.18
		beat = sign(s.velocity.y)
		h = y-13
	elif s.floor:
		oval(x,y+17,12,2,Color(0.15,0.05,0.17,0.34))
	for i in [1,-1]:
		var a = x+(i*4-2)*f
		var z = a-f*(flap*11+3-i*3)
		var b = h-10+i+flap*4
		line(a-3,h+1,z-3,b,DARK,6.25)
		line(a-1.75,h+1,z-1.75,b+U,MILK,3.75)
		line(a-1,h+1,z-1,b+2*U,0xff8a98,1.25)
		var step = i*beat*(4 if running else 0)
		var foot = x+(3.7*i+step)*f
		var leg = y+13-maxf(0,i*beat*3) if running else y+13
		if not s.floor:leg-=3+2*i
		line(x-2+i*2,h+20,foot-3,leg+1,DARK,5)
		rect(foot-4,leg,8,5,DARK)
		rect(foot-2.5,leg+U,5,2.5,0xffba4a)
	for i in range(21,0,-1):
		var a = x-f*(6+i)
		var b = h+19+3*sin(t*11+i*0.27)-i*0.17
		rect(a,b-1,2,5,INK)
		rect(a,b,2,3,0x2cded9)
	# small post horn
	var tx = x+14*f
	var ty = h+20
	line(x+3*f,ty,tx,ty,INK,5)
	line(x+3*f,ty+1,tx,ty+1,0xf4a239,2.5)
	rect(tx-3,ty-2,6,9,INK)
	rect(tx-1.8,ty-1,3.6,6.5,0xffc543)
	rect(tx-1.8,ty-1,3.6,2,LIGHT)
	pixelmap(BUN,x,h,f)

func petal(x,y,w,c):
	oval(x,y,w,w*0.82,c)
	oval(x-w*0.3,y-w*0.35,w*0.46,w*0.35,mix(c,LIGHT,0.54))

func plant(b):
	var x = b[0]
	var y = b[1]
	var h = b[2]
	var big = b[3]==12
	var z = x+h*(0.2+0.12*sin(t*2+x*0.04))
	var w = 3.75 if big else 1.25
	var k = h*0.24
	line(x,y,z,y-h,0x27605b,w)
	if big:
		line(x+2,y,z+2,y-h,0x90c950,1.25)
		for i in [-1,1]:
			poly([x,y,x+i*h*0.14,y-h*0.3,x+i*h*0.34,y-h*0.47,x+i*h*0.22,y-h*0.15],0x379858)
			line(x,y,x+i*h*0.3,y-h*0.42,0x9bd651,2.5)
		oval(z,y-h,k*0.89,k*0.96,0xda668a)
		for i in range(22):
			var v = Vector2.from_angle(i*2.4)*k*sqrt(i/22.0)
			var a = z+v.x
			var u = y-h+v.y
			var c = [0xff94a4,0xffbbad,0xffe0bf,0xfff6d2][clampi(1-floori((v.x+v.y)/k*1.8),0,3)]
			petal(a,u,k*0.33,c)
			rect(a-2,u-2,U*2,U*2,MILK)
		for i in 8:
			var v = Vector2.from_angle(i*2.4+t*0.08)*k*1.34
			rect(z+v.x,y-h+v.y,2.5,2.5,LIGHT)
	else:
		line(x,y-4,x+8,y-10,0x82ca39,2.5)
		if b[3]<6:
			petal(z,y-h,4,[MILK,0xffed68,0xff9980][b[3]%3])
			rect(z-1,y-h,2.5,2.5,0xf77f51)

func beetle():
	var x = s.bug.x
	var y = s.bug.y
	var walk = 1 if s.bug_state>=2 else 0
	var h = y-17+sin(t*5)
	for i in 4:
		var u = x-15+i*9+walk*3*cos(t*20+i)
		line(u+3,h+6,u,y-5,DARK,4)
		rect(u-2,y-4-walk*2*sin(t*20+i),7,4,INK)
	oval(x,h,22,16,DARK)
	oval(x,h-5,20,13,0xb62157)
	oval(x+3,h-8,16,10,0xfc4952 if s.bug_state!=1 else LIGHT)
	oval(x+3,h-12,11,6,0xff7954)
	oval(x,h-14,5,2,LIGHT)
	for i in [0,1]:
		oval(x+6+i*8,h-4-i*2,3,3,INK)
	oval(x-12,h+1,12,10,DARK)
	oval(x-13,h,10,7,0x43335b)
	line(x-17,h-5,x-25,h-18,DARK,5)
	line(x-24,h-15,x-15,h-22,DARK,4)
	line(x-22,h-14,x-16,h-20,0x87619a,1.5)
	rect(x-21,h-1,5,4,0xffae3a)
	rect(x-15,h-1,5,4,0xffae3a)
	if s.bug_state==1:
		for i in [-1,0,1]:line(x+10*i,h-25,x+15*i,h-34,PINK,3)

func bird(x,y,d,fly=false):
	var h = y-13*d-sin(t*5)*2
	var f = 1 if d<1 else -1
	for i in range(2):
		line(x+i*7-5,h,x+i*7-5,y-2,0x933b44,2.5)
	var body = 0xffc13c if d<1 else 0xfff7d9
	for j in [0,1]:
		var c = INK if j==0 else body
		oval(x,h,18*d-j*2,12*d-j*2,c)
		oval(x+9*d*f,h-10*d,13*d-j*2,13*d-j*2,c)
		line(x+2*d*f,h-17*d,x-9*d*f,h-27*d,c,6*d-j*2)
		line(x-13*d*f,h,x-25*d*f,h-7*d,c,6*d-j*2)
	var wing = h-2 if not fly else h+sin(t*17)*9
	oval(x-6*d*f,wing,11*d,7*d,0xf57a66)
	oval(x-7*d*f,wing-2,10*d,4*d,0xffb069)
	oval(x+11*d*f,h-12*d,2.5*d,3.75*d,INK)
	oval(x+7*d*f,h-6*d,3*d,2*d,0xff8c7e)
	poly([x+18*d*f,h-12*d,x+32*d*f,h-8*d,x+18*d*f,h-5*d],0xdd6047)

func sparkle(x,y,d=3):
	rect(x-d,y,d*2+1,U,MILK)
	rect(x,y-d,U,d*2+1,MILK)

func bell(a,status):
	var x = a[0]
	var y = a[1]
	var b = x+sin(status.age*15)*13*exp(-status.age*1.7) if status.state else x
	var on = status.state!=0
	for i in [-1,1]:
		var u = x+i*38
		rect(u-4,y-89,8,128,0x814755)
		rect(u-3,y-89,3,128,0xd48155)
		rect(u-6,y-20,12,8,0x9f4753)
		for j in 4:
			line(x+i*31,y-70+j*14,u,y-58+j*14,0x9dbc44,3.75)
		oval(u,y-89,5,5,0xf1ac49)
	plank(x-51,y-93,102)
	for i in [-1,1]:
		line(x,y-79,x+i*38,y-52,INK,4)
		line(x,y-79,x+i*38,y-52,0xf1a854,2)
		var color = 0x25ceb6 if on else PINK
		var u = x+i*17
		var v = y-102
		oval(u,v,17,10,INK)
		oval(u,v,15,8,color)
		line(x,v+2,u,v,0xa53368,2.5)
		line(u-7,v-4,u+6,v-4,LIGHT,1.25)
		for j in 20:
			rect(u+i*j,v+5+j*0.38+sin(t*6+j*0.22)*2,2,6,color)
	gem(x,y-99,11,INK,0xffbc49,LIGHT)
	line(x,y-80,b,y,INK,3)
	oval(b,y,7,8,INK)
	oval(b,y,5,6,0x26fce6 if on else PINK)
	rect(b-3,y-3,3,3,LIGHT)
	var k = (x+b)*0.5
	oval(k,y-51,22,19,INK)
	oval(k,y-51,20,17,0xe77a3d)
	for i in 47:
		var w = 19+pow(i/46.0,3)*9
		var u = k+(b-k)*i/47.0
		var j = y-57+i
		rect(u-w-3,j,w*2+6,U,INK)
		rect(u-w,j,w*2,U,0xb55242)
		rect(u-w,j,w*1.6,U,0xee8342)
		rect(u-w,j,w*1.16,U,0xffc643)
		rect(u-w+4,j,4,U,0xfff6af)
		if i in [4,5,35,36,43,44,45]:
			rect(u-w,j,w*2,U,0xffe982)
	gem(k,y-36,12,0x8d3f38,LIGHT,0x2ab39a if on else 0xe84272)
	rect(k-2,y-39,3,4,MILK)
	if on:
		for i in 7:
			sparkle(x+sin(i*4+t)*31,y-fmod(i*14+t*16,98))
	if status.state==1:
		for i in 28:
			var v = status.wave +Vector2.from_angle(i*2.4+t*3)*(11+i*0.73)
			rect(v.x,v.y,4 if i%3 else 13,2.5,MILK if i%2 else 0x41ffce)


func lift():
	var x = s.deck.position.x
	var y = s.deck.position.y
	var ny = s.nest.position.y
	for j in 17:
		var u = 859+j*10.5
		var v = 575+sin(PI*j/17)*17
		line(u,v,u+10.5,575+sin(PI*(j+1)/17)*17,0x623c55,3)
		if j%3==2:
			poly([u-4,v,u+7,v+2,u+10,v+17],[0xea537a,0xeb8a45,0x299b95][j%4%3])
	for i in [-1,1]:
		var u = 934+66*i
		var active = (s.L if i<0 else s.R).state==2
		rect(u-1,571,3,y-571,0x634462)
		rect(u,571,U,y-571,0xf2b879)
		for j in range(590,y-14,26):
			rect(u-1,j,3.75,3,0xb06664)
			if active:rect(u-1,j,3.75,3,0x5cffdd)
		oval(u,576,13,13,INK)
		oval(u,576,10,10,0xd36b3c)
		gem(u,576,9,INK,0xffc83f,LIGHT)
		rect(u-4,y-17,8,26,INK)
		gem(u,y-14,10,INK,0xffdb5b,0x47edc6 if active else PINK)

	for i in range(19):
		var a = x+12+i*7
		var h = 8+sin(PI*i/18)*14
		rect(a,y+10,8,h+3,INK)
		rect(a,y+10,6,h,0xb5584d)
		for j in range(2,h,6):
			rect(a,y+10+j,6,3,0xe98847 if j%4 else 0xf8af5a)
	plank(x,y,160)
	gem(x+80,y+19,16,INK,0xffce47,0x52ffde if s.phase!="bound" else PINK)
	plank(1036,ny,256)
	for i in 25:
		var u = 1138+i*5
		var v = ny-3+sin(i*0.13)*13
		line(u-10,v-9,u+12,v+2,INK,5)
		line(u-10,v-9,u+12,v+2,0xc56747,3)
		line(u-4,v-12,u+9,v-7,0xffbf55,3)
	for i in 34:
		var u = 1134+i*3.8
		var v = ny+1+sin(i*0.095)*9
		line(u-7,v+sin(i*8)*5,u+9,v+cos(i*2.4)*5,0x7f434b,4)
		line(u-7,v-1+sin(i*8)*5,u+9,v-1+cos(i*2.4)*5,0xf8ab57 if i%3 else 0xec754d,2.5)
	bird(1218,ny-6,1.25)
	if s.phase=="joining":
		var a = clampf(s.age/1.4,0,1)
		bird(lerpf(890,1172,a),lerpf(690,ny-5,a)-sin(a*PI)*46,0.78,true)
	elif s.saved:bird(1172,ny-5,0.78)
	else:
		# Walk away from an approaching passenger.
		var a = smoothstep(923,951,s.hero.x)
		var v = 1.0-smoothstep(50,140,abs(s.hero.y-y))
		bird(x+123-87*a*v,y-1,0.78)

func devices():
	if not s.latch:
		girder(111,575,193,true)
		oval(134,666,18,18,INK)
		oval(134,666,14,14,LIGHT)
		oval(134,666,10,10,0xb35e44)
		oval(134,666,7,7,INK)
		sparkle(125,657,3+sin(t*4)*2)
	if s.bridge<3:
		plank(1728,1004,216)
		for i in range(9):
			gem(1740+i*24,1015,8,INK,0xffaf56,PINK if s.bridge else 0xad4449)
			if s.bridge:rect(1730+i*24,1004,20,4,0xff2957 if sin(t*17)>0 else LIGHT)
	if s.shortcut:
		plank(1944,1237,308)
		for j in 10:gem(1960+j*30,1246,6,INK,0x52ffc4,MILK)
	for a in ["L","R"]:
		var status = s[a]
		bell(g[a].bell,status)
		var u = g[a].dock[0]
		var z = u if a=="L" else u+88
		var edge = 812 if a=="L" else 1056
		line(edge,1332,z,1484,0x764d56,2)
		line(edge+3,1332,z+3,1484,0xfaad64,1.25)
		gem(edge,1331,6,INK,0xf9b452,LIGHT)
		if status.state==2:plank(u,1480,88)
		else:
			var f = status.hoist*PI*0.5
			var b = z+sin(f)*86*(1 if a=="L" else -1)
			var h = 1480+cos(f)*86
			line(z-4,1480,b-4,h,INK,9)
			line(z-2,1480,b-2,h,0xc37956,5)
		gem(z,1485,11,INK,0xffbf47,0x49ffab if status.state==2 else PINK)
	lift()

func _draw():
	if not sky:return
	var shift = Vector2.ZERO if s.atlas else (s.center-Vector2(1475,850))*0.068
	var offset = (shift/U).round()*U - Vector2(100,100)
	draw_texture_rect(sky,Rect2(offset,Vector2(3150,1900)),false)
	draw_set_transform(offset)
	for m in mills:blades(m)
	for j in 22:
		var a = fposmod(j*431.7+t*(17+j%9),3180.0)
		var b = 401+sin(j*1.91)*160+sin(t*1.4+j)*6
		var flap = sin(t*7+j)*5-2
		line(a,b,a-6,b+flap,0x7f85ab,1.5)
		line(a,b,a+5,b+flap-1,0x7f85ab,1.5)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(field,Rect2(Vector2(-100,-100)+shift*0.52,Vector2(3150,1900)),false)
	for j in range(-2,7):
		var a = j*490+sin(t*0.21+j)*30
		draw_colored_polygon(PackedVector2Array([Vector2(a,0),Vector2(a+146,0),Vector2(a+1035,1700),Vector2(a+732,1700)]),Color(1,0.98,0.74,0.098))
	for b in flowers:
		if s.atlas or abs(b[0]-s.center.x)<550:plant(b)
	draw_texture_rect(stage,Rect2(0,0,3150,1900),false)
	devices()
	beetle()
	bunny()
	for i in 620:
		var x = fposmod(i*1729.01+t*(32+i%17),2970)
		var y = fposmod(i*221.78-t*11+sin(t*1.7+i)*18,1720)
		if not s.atlas and (abs(x-s.center.x)>420 or abs(y-s.center.y)>250):continue
		if i%12==0:
			line(x,y,x+5,y-5,LIGHT)
			oval(x+5,y-5,3,2,MILK)
		elif i%6==0:sparkle(x,y,2)
		else:rect(x,y,1.5+i%3,1.5,LIGHT)

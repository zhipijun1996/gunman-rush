extends SceneTree

const P02 = preload("res://m2/shell.gd")
const P03 = preload("res://m3/shell.gd")
const Ports = preload("res://m2/ports.gd")

var checks := 0

func check(valid:bool, detail:String):
	checks += 1
	if not valid:
		printerr("FAIL ",detail)
		quit(1)
		failed=true

var failed:=false

func _initialize():
	for room in [P02,P03]:
		var solids:Array = Ports.walls(room.SIDES)
		solids.append_array(room.FOOT)
		for p in room.SIDES:
			var normal:=Vector2(p[2],0)
			for y in [p[3]+18,p[5]-18,(p[3]+p[5])/2]:
				var v:=Vector2(p[1],y)
				check(Ports.crossing(v-normal,v+normal,room.SIDES,room.WELLS)==p[0],p[0]+" clear")
				check(Ports.crossing(v+normal,v-normal,room.SIDES,room.WELLS)=="",p[0]+" reverse")
			for y in [p[3]+17,p[5]-17,p[5]+15,p[4]-1]:
				var v:=Vector2(p[1],y)
				check(Ports.crossing(v-normal,v+normal,room.SIDES,room.WELLS)=="",p[0]+" blocked")
			for y in range(ceili(p[5]),p[6],4):
				var point:=Vector2(p[1],y)-normal*23.9
				check(solid(solids,point),p[0]+" under sill "+str(point))
			var above:=Vector2(p[1],p[3]-1)-normal*23.9
			check(solid(solids,above) or Geometry2D.is_point_in_polygon(above,PackedVector2Array(room.VAULT)),p[0]+" lintel")
		for w in room.WELLS:
			for dy in [-12,0,12]:
				var line:=Vector2(w[1],w[2]+dy)
				for dx in [-48.1,-47.9,0,47.9,48.1]:
					check(solid(solids,line+Vector2(dx,0))==(absf(dx)>48),w[0]+" shaft")
			for dx in [-36.1,-35.75,0,35.75,36.1]:
				var v:=Vector2(w[1]+dx,w[2])
				var expected:String=w[0] if absf(dx)<=36 else ""
				check(Ports.crossing(v-Vector2.DOWN,v+Vector2.DOWN,room.SIDES,room.WELLS)==expected,w[0]+" fall")
				check(Ports.crossing(v+Vector2.DOWN,v-Vector2.DOWN,room.SIDES,room.WELLS)=="",w[0]+" rise")
		if room==P02:
			for r in room.RECEIVERS:
				check(r[0]==448 or r[0]==1648,"bank")
				check(r[2]>=32,"bank support")
	if not failed:
		print("PASS geometry ",checks)
		quit()

func solid(boxes:Array,p:Vector2) -> bool:
	for box in boxes:
		if Rect2(box[0],box[1],box[2],box[3]).has_point(p): return true
	return false

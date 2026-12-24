extends "folk_brush.gd"
## The same silhouettes work in the counter light and on the street.
enum Who { MIRA, SIS, PIP, BAKER, PORTER, NORA, LEON, DULAN, ADA, KEEPER, WASHER, MENDER }

func coat_of(who: Who) -> Color:
	match who:
		Who.MIRA: return SCARLET
		Who.PORTER, Who.LEON: return INDIGO
		Who.DULAN: return COPPER
		Who.NORA, Who.PIP, Who.KEEPER, Who.MENDER: return LAGOON
		_: return MULBERRY

func boot(x: int) -> void:
	fill([x-3,-12,x+3,-12,x+3,-6,x+6,-4,x+6,-1,x+3,-.6,x-4,-1,x-4,-4],DUSK,1.5,WOOD)
	fill([x-1,-8,x+2,-8,x+2,-5,x+5,-4,x+5,-2,x,-3],WOOD,0,COPPER)
	line([x-3,-7,x+3,-8],1.8,PEN)
	dot(x+1,-7.7,1,BRASS)
	line([x+2,-4.5,x+4,-3.6],.8,BRASS)

func arm(start: Vector2, palm: Vector2, fabric: Color, bend := 4.0) -> void:
	var wrist := palm.lerp(start,.18)
	var elbow := (start + wrist) * .5 + Vector2(0,bend)
	var light := fabric.lerp(LINEN,.28)
	stroke([start,elbow,wrist],6.7,fabric.lerp(PEN,.45),1.45)
	spot(elbow,3.1,fabric.lerp(PEN,.43))
	stroke([start,elbow,wrist] if bend < 0 else [start,elbow-Vector2(0,1),wrist],4,fabric)
	stroke([start-Vector2(0,2),elbow-Vector2(0,2)],1.1,light)
	var norm := elbow.direction_to(palm).orthogonal() * 3.5
	stroke([wrist-norm,wrist+norm],2.8,WOOD,1)
	stroke([wrist-norm,wrist+norm*.4],1.5,GILT)
	spot(palm,3.1,WOOD,1.15)
	spot(palm+Vector2(.4,-.7),2.4,COPPER)
	spot(palm+Vector2(1.3,-1.5),1.25,CREAM)
	spot(palm+Vector2(-1.6,-2.4),1.3,BRASS)

func villager(root: Vector2, who: Who, side: float, lean: Vector2,
			tilt := 0.0, smile := false, size := 1.0) -> void:
	var c := coat_of(who)
	var beat := age * 2.2 + root.x * .024
	var wide := who in [Who.DULAN,Who.BAKER,Who.LEON]
	var apron := who in [Who.MIRA,Who.NORA,Who.BAKER]
	var tail := sin(beat)
	var hem := 13 if wide else 10
	var x := lean.x
	var y := -26 + lean.y
	place(root.x,root.y,side,size)
	oval(0,-.8,hem+6,1.7,Color("25162f66"))
	boot(-6)
	boot(5)
	if who == Who.MIRA:
		fill([-6,-8,-14,-8,-20,-11,-24,-18,-23,-18,-25,-25-tail,-19,-22,-16,-23,-11,-19,-7,-13],MERLOT,1.7,ROSE)
		fill([-17,-15,-21,-14,-24,-19,-22,-18,-24,-23-tail,-17,-21,-14,-18,-18,-19],CREAM,0,LIGHT)
	elif who in [Who.SIS,Who.PIP,Who.NORA,Who.WASHER]:
		var tip := Vector2(-20,-17+tail*3)
		stroke([Vector2(-7,-12),Vector2(-14,-9),Vector2(-19,-10),tip],
			4 if who == Who.NORA else 2,COPPER,1)
		spot(tip,2.3 if who == Who.NORA else 1.2,CREAM,.6)
	elif who == Who.LEON:
		fill([-22,-9,-23,-29,-19,-35,-7,-34,-6,-10,-14,-8],WOOD,2,COPPER)
		line([-22,-24,-16,-21,-7,-23],2,PEN)
		stud(-16,-22)
		stroke([Vector2(-22,-33),Vector2(-8,-33)],6,CELADON,1.4)
		line([-19,-36,-19,-30,-16,-30,-16,-36],1.3,WOOD)
	fill([-hem,-9,x-9,y+3,x-6,y-2,x+7,y-3,x+9,y+3,hem+1,-10,5,-8,-4,-8],
		c.lerp(PEN,.55),1.8,c)
	fill([-hem+4,-10,x-5,y+3,x+5,y+2,hem-1,-11,5,-10,2,-12,2,-10],c)
	line([x+6,y+2,hem-1,-12],1.1,c.lerp(LINEN,.5))
	if apron:
		var fabric := LINEN if who != Who.NORA else COPPER
		fill([x-3,y+3,x+5,y+1,hem-1,-10,4,-9,-6,-10],
			fabric.lerp(DUSK,.35),.85,fabric)
		line([-5,-11,3,-10,hem-1,-11],1.4,fabric)
	else:
		line([x+4,y+1,-4,-11],2,WOOD,1)
		line([x+3,y+2,-3,-11],.85,BRASS)
	line([-9,-16,2,-15,9,-16],3,WOOD,1)
	stud(3,-15.5,1.7)
	var scarf := GILT if who == Who.MIRA else (CELADON if who == Who.ADA else ROSE)
	fill([x-6,y,x-16,y+1,x-14,y+3,x-18,y+7+tail*2,x-9,y+5,x-3,y+1],scarf.lerp(MERLOT,.7),1.25,scarf)
	fill([x-10,y-2,x+9,y-2,x+8,y+2,x+2,y+5,x-7,y+3],scarf.lerp(MERLOT,.65),1.3,scarf)
	line([x-7,y+2,x+2,y+4,x+6,y+2],1.25,scarf)
	if who == Who.MIRA or who == Who.ADA:
		for j in 4:
			var braid := Vector2(x-10-j+sin(beat-j*.5),y-7+j*3.5)
			spot(braid,3.4-.3*j,MERLOT,.9)
			spot(braid-Vector2(1,1),1.9-.2*j,COPPER)
		stud(x-13+sin(beat-1.5),y+7)
	var pivot := root + Vector2((x+1)*side,y-9)*size
	place(pivot.x,pivot.y,side,size,side*tilt)
	_face(who,c,smile,fposmod(age+root.x*.01,3.45)<.12,tail)
	place(root.x,root.y,side,size)

func _face(who: Who, c: Color, smile: bool, blink: bool, air: float) -> void:
	var mouse := who in [Who.SIS,Who.PIP,Who.WASHER]
	var cat := who in [Who.MIRA,Who.NORA]
	var dark := who in [Who.KEEPER,Who.BAKER]
	var fur := Color("e68b48")
	match who:
		Who.BAKER, Who.KEEPER: fur = Color("706879")
		Who.PORTER, Who.MENDER: fur = Color("97644e")
		Who.DULAN: fur = Color("975144")
		Who.NORA: fur = Color("e5ad73")
		Who.SIS, Who.PIP, Who.WASHER: fur = Color("bb8573")
		Who.ADA: fur = Color("956071")
	var shade := fur.lerp(DUSK,.55)
	if cat:
		fill([4,-9,9,-16,10,-5],fur,1.6,BRASS)
	elif mouse or who == Who.DULAN:
		dot(6,-8,4.6,fur,1.4)
	elif who in [Who.LEON, Who.KEEPER]:
		fill([-12,9,-14,1,-11,-10,-4,-14,5,-13,10,-8,12,1,8,7],PEN,1.8,c)
		if who == Who.LEON:
			line([-4,-10,-9,-16,-8,-21],2.3,BRASS,1.1)
			line([-8,-15,-13,-17,-14,-21],1.6,BRASS,1)
			line([6,-9,10,-15,10,-19],2,BRASS,1)
			line([9,-14,14,-17],2,BRASS,1)
			fill([-5,-6,-17,-11,-14,-5,-7,-2],WOOD,1.3,BRASS)
			fill([7,-6,15,-11,14,-6,10,-3],WOOD,1.2,BRASS)
	fill([-11,4,-9,0,-9,-6,-5,-10,4,-11,9,-7,10,-1,13,3,10,7,5,9,-2,9,-8,7,-7,5],
		shade,2,fur)
	fill([-8,1,-6,-5,2,-7,8,-5,9,1,11,4,3,8,-3,7],fur)
	if who == Who.ADA:
		fill([-8,-3,-10,-10,1,-6,11,-11,10,-4,11,3,4,9,-2,8,-8,5],LINEN,1.3,LIGHT)
	elif dark:
		fill([-7,-5,1,-6,4,0,7,-7,9,-4,8,4,0,6,-7,4],CREAM)
		fill([-8,4,-5,-3,-1,-4,3,-1,4,3,-3,6],DUSK)
	else:
		fill([-6,-.5,-4,-4,0,-4,3,-2,4,3,-3,5],fur.lerp(GILT,.4))
	fill([-9,3,-5,2,0,4,4,3,7,1,12,2,11,6,6,8,1,8,-4,7],
		Color("f6c494"),0,LIGHT)
	if who == Who.MIRA:
		fill([-9,3,-3,3,1,6,-5,6,-10,4,-6,4.5],LIGHT)
	oval(-3,3.4,2.4,1.35,Color("f06b55cf"))
	dot(-4.1,3,.56,LIGHT)
	if smile or blink:
		line([-1,1,1,-.6 if smile else 1,3,1],1.75,PEN)
		line([6.5,.6,8,-1 if smile else .6,9,.7],1.55,PEN)
	else:
		for i in [1,8]:
			oval(i,-.25,1.75 if i == 1 else 1.4,2.5,PEN)
			dot(i+.5,-1.4,.75,LIGHT)
		line([-2,-2,1,-2.6,2,-1.9],.95,PEN)
	if who == Who.ADA:
		fill([3,2,6,1,8,3,5,6],COPPER,1,BRASS)
	else:
		oval(7,2.8,2.15,1.4,PEN)
		dot(7.6,2.1,.55,LINEN)
		if smile:
			fill([3,4.6,7,5,9,4.5,8,6,6,7,4,6],MERLOT,.65)
		else:
			line([3,4.8,5,5.9,7,4.7,8,5.3],.86,WOOD)
	if who in [Who.ADA, Who.BAKER]:
		for i in [1,8]:
			draw_arc(Vector2(i,.4),3.7 if i == 1 else 3,0,TAU,16,PEN,1.25,true)
			line([i-2,-1,i,-2.4],.95,LIGHT)
		line([-7,-1,-3,0],1.6,PEN)
	match who:
		Who.MIRA:
			fill([-11,-4,-12,-9,-9,-13,-4,-14,3,-13,8,-10,9,-6],MERLOT,1.65,ROSE)
			fill([-4,-12,1,-13,6,-10,7,-7,-5,-8],SCARLET,0,ROSE)
			line([-7,-7,4,-8,12,-6],3.4,SCARLET,1)
			line([1,-9,7,-8,11,-6],1,GILT)
			line([-6,-9,-4,-15,-1,-17],1.4,LIGHT)
			stud(-4,-9,2.5)
		Who.SIS, Who.PIP, Who.WASHER:
			var cloth := GILT if who == Who.PIP else LAGOON
			if who == Who.WASHER: cloth = ROSE
			fill([-14,4,-10,-8,-5,-12,2,-13,9,-9,11,-5,4,-6,-5,-4],cloth.lerp(DUSK,.5),1.6,cloth)
			line([-6,-5,3,-8,9,-7],1.4,LIGHT)
			dot(3,-10,1,LINEN)
			fill([-11,-3,-18,-4+air,-14,1,-18,6+air,-10,2],cloth,1.1)
		Who.BAKER:
			fill([-11,-4,-15,-7,-16,-11,-14,-15,-9,-16,-6,-19,0,-19,4,-16,9,-16,11,-12,9,-8,9,-5],Color("bba8a2"),1.55,LIGHT)
			line([-7,-14,-5,-9,-4,-8],1.5,LINEN)
			line([4,-14,4,-9],1.5,LIGHT)
			line([-9,-4,2,-6,10,-6],3.2,LINEN,1)
		Who.PORTER, Who.MENDER, Who.DULAN:
			var cap := c.lerp(LIGHT,.18)
			fill([-10,-5,-9,-10,-6,-13,0,-14,7,-12,9,-7,10,-4],c,1.65,cap)
			line([-9,-4,1,-6,13,-5],3,c,1)
			line([2,-7,11,-6],1,cap)
			stud(-3,-7)
		Who.NORA:
			line([-9,-5,6,-9,10,-8],3,COPPER,1.4)
			for i in [0,8]:
				dot(i,-8,3.35,COPPER,1.45)
				dot(i,-8,2.45,LAGOON)
				line([i-1,-7,i+1,-10],1.6,CELADON)
		Who.ADA:
			line([-8,-8,2,-11,8,-10],2.8,MULBERRY,1.2)
			line([-7,-8,-11,-16,-10,-19],1.5,LIGHT,1)
			fill([-10,-16,-16,-19,-16,-14,-11,-10],CELADON,1,LIGHT)
		Who.KEEPER, Who.LEON:
			line([-9,-6,-3,-10,4,-10,9,-7],1.6,c.lerp(CELADON,.5))
	if mouse or who == Who.DULAN:
		var r := 4.2 if who == Who.DULAN else 6.2
		dot(-9,-5,r,fur,1.45)
		dot(-8.7,-5,r*.7,WOOD)
		dot(-8.6,-4.5,r*.54,Color("ea9276"))
		line([-12,-8,-10,-9,-9,-9],1.4,CREAM)
	elif cat:
		fill([-10,0,-14,-13,-13,-16,-7,-12,-4,-6,-6,-2],shade,1.45,fur)
		fill([-10,-2,-12,-12,-7,-7],Color("e28772"))
		line([-13,-14,-8,-10,-6,-7],1.2,BRASS)
		if who == Who.MIRA: stud(-8,2,2.35)

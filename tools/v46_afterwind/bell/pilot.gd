extends RefCounted
# Only controller input: no access to transforms, clocks or switches for writing.
var path=[]
var step=0
var time=0
var done=false
var travel=0
var aim=Vector2.ZERO
var shot=0
var airborne=false
var jumped=false
var face=1
func build(low):
	path=[["wait",52]]
	if low:
		path.append_array([["walk",657],["land","sluice"],["walk",839],["jump",1024],["walk",1140],["jump",1297],["walk",1510],["jump",1730]])
	else:
		path.append_array([["walk",458],["burst",688,.61],["wait",14],["walk",750],["burst",1052,.94],["hunt",0],["walk",1124],["burst",1414,.99],["walk",1485],["jump",1680]])
	path.append_array([["walk",2025],["walk",2250],["land","bins"],["hunt",1],["walk",2399],["jump",2600],["walk",2709],["jump",2895],["walk",3133],["wait",16],["use"],["wait",48]])
	if low:path.append_array([["burst",3095,.09],["wait",25],["walk",2900],["land","drive"]])
	path.append_array([["walk",2821],["jump",2624],["wait",8],["lift"],["wait",12]])
	if low:path.append_array([["walk",2553],["burst",2270,.83]])
	else:path.append_array([["walk",2583],["clasp"],["walk",2553],["jump",2429],["walk",2402],["jump",2280]])
	path.append_array([["walk",2127],["jump",1960],["walk",1642],["burst",1350,.96],["wait",78]])
	if low:path.append_array([["burst",1487,.21],["wait",20],["walk",1390],["land","choir"]])
	path.append_array([["walk",1233],["jump",1050],["walk",991],["burst",680,.97],["walk",594],["jump",423],["wait",55],["walk",144],["land","belfry"],["wait",118]])
func advance():
	step+=1
	time=0
	airborne=false
	if step>=path.size():done=true
func run(g):
	if done:return
	if not path:build(g.trial=="low")
	var r=g.actor.router
	var p=g.player.position
	r.set_move_axis(0)
	r.set_aim(r.current_device,Vector2.ZERO)
	var op=path[step]
	time+=1
	if time==1:face=signf(op[1]-p.x) if op[0] in ["walk","jump","burst"] else 0
	if time==230:
		print("BLOCKED ",op," ",p," ",g.now," ",step," ",g.tick)
		if g.trial!="":g.get_tree().quit(1)
	match op[0]:
		"use":
			r.request_action(&"interact")
			advance()
		"clasp":
			if g.bridge>=.99:
				advance()
				return
			var dir=(g.LOCK-p).normalized()
			r.set_aim(r.current_device,dir)
			if time%35==11 and not g.has(2):r.primary_release(dir)
		"wait":
			if time>=op[1]:advance()
		"land":
			if g.now==op[1]:advance()
		"lift":
			if g.lift<.01 and g.now=="hoist":advance()
		"hunt":
			if time>25 and (g.dead&(1<<op[1]) or time>28):
				advance()
				return
			for bird in g.birds:
				if bird.id==op[1]:
					var dir=(bird.unit.position-p).normalized()
					r.set_aim(r.current_device,dir)
					if time==6:r.primary_release(dir)
		"walk":
			if (op[1]-p.x)*face<=2:advance()
			else:r.set_move_axis(face)
		"jump","burst":
			if time==1:r.request_action(&"jump")
			if time<=13 and op[0]=="burst":
				var dir=Vector2(-face*op[2],sqrt(1-op[2]*op[2]))
				r.set_aim(r.current_device,dir)
				if time==13:r.primary_release(dir)
			var dx=op[1]-p.x
			if absf(dx)>2.5:r.set_move_axis(signf(dx))
			if not g.player.is_on_floor():airborne=true
			if airborne and g.player.is_on_floor():advance()

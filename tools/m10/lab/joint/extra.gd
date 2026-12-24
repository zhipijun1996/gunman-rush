extends Node2D

# One pollen bell, one collider. A direct hit starts the normal wave as
# well as ringing the dock. The wave's origin must not ring the dock twice.
class Reed extends "res://first/extra.gd":
	var dock
	func mechanism_shot(packet:Dictionary) -> bool:
		var struck := super(packet)
		if packet.source_faction == "player" and packet.collider.get_meta("bell",-1) == buds.size()-1:
			dock.ring(1, "shot", int(packet.shot_id))
		return struck

class Porter extends "res://second/extra.gd":
	func bloom(i:int):
		if i == 0:
			super(i)
			return
		# The reed supplies the shared blossom and opening animation.
		# Keep the pollen motes, including rings during a locked wave.
		var p := bells[i]
		var pulse:float = flash[i]/RING
		if pulse > 0:
			for angle in [0., PI]:
				draw_arc(p, 18+31*(1.-pulse), angle-.83, angle+.83, 22, Color(AQUA,pulse), 3, true)
		for k in 7:
			var t := fposmod(k*.35+clock*.37,1.)
			draw_circle(p+Vector2(10*cos(k*49.+t*3.),14.+26*t),1.6,Color(GILT,1.-t),true,-1,true)

	func observe():
		var reed:Dictionary = lab.get_meta("extra_trace")
		super()
		var data:Dictionary = lab.get_meta("extra_trace")
		data.reed = reed

func setup(room,player,ctrl,policy,novel):
	var reed := Reed.new()
	var dock := Porter.new()
	add_child(reed)
	add_child(dock)
	reed.setup(room,player,ctrl,policy,novel)
	dock.setup(room,player,ctrl,policy,novel)
	reed.z_index = -5
	reed.dock = dock
	var last := reed.buds.size()-1
	var bud := reed.get_child(2*last)
	bud.position = reed.buds[last]+Vector2(0,15)
	dock.bells[1] = bud.position
	bud.get_child(0).shape = dock.faces[1].get_child(0).shape
	dock.faces[1].collision_layer = 0
	reed.dew_reached.connect(func(i:int,cycle:int):
		if i == last and reed.origin != i: dock.ring(1,"dew",cycle))

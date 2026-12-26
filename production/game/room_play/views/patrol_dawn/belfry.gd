extends "enamel.gd"
## A travelling belfry. The bell hangs from its real pin, independent of
## the sprung arch. At failure the pin tears away and both keep their own pose.
var pose: Dictionary
var power := 0.0
var loading := 0.0
var vulnerable := false
var open := 0.0
var facing := 1.0
var fall := 0.0

func _arch() -> void:
	var mast: Transform2D = pose.mast_transform
	var t := float(pose.fight_age)
	# Two open, pierced ribs. Keep the window around the swinging bell clear.
	for side: int in [-1,1]:
		var light := facing*side < 0
		draw_set_transform_matrix(mast*Transform2D(0,Vector2(side,1),0,Vector2.ZERO))
		_plate([0,-116, 16,-108, 32,-94, 39,-78, 37,-40, 48,3, 17,4, 24,-17,
			29,-48, 30,-77, 25,-92, 13,-102, 0,-106],BLUED,INK,2.5)
		_wash([36,-75, 33,-48, 41,-11, 43,0, 33,0, 30,-30, 32,-73],ENAMEL)
		_wash([19,-4, 26,-22, 30,-48, 34,-47, 31,-21, 33,-4],DEPTH)
		_line([37,-72, 36,-45, 40,-27, 47,-1],STRAW if light else COPPER,1.65)
		_line([31,-69, 31,-48, 29,-33],GLAZE,1.3)
		_line([5,-106, 16,-102, 25,-94, 31,-81],BRASS,1.5)
		# Riveted collars grip the taper of the standard.
		_plate([27,-37, 38,-41, 44,-21, 38,-12, 23,-7],DEPTH,INK,1.45)
		_wash([29,-35, 36,-38, 40,-20, 34,-14, 29,-14],ENAMEL)
		_line([28,-33, 37,-36, 41,-24],BRASS,1.2)
		_line([25,-11, 36,-17, 40,-23],COPPER,1.2)
		_rivet(34,-26,2.05)
		_plate([26,-76, 42,-78, 39,-70, 31,-68],TARNISH,SEAM,1.2)
		_line([27,-76, 40,-77],STRAW,1.8)
		_rivet(34,-74,1.55)
		var strike := float(pose.ring_pulse)*power
		if strike>.01:
			_line([4,-106, 19,-100, 33,-85, 34,-57, 32,-24, 38,-4],Color(STRAW,.9*strike),2.0)
			_halo(Vector2(34,-13-62*strike),Vector2(17,31),BRASS,.75*strike)
		# Slender bell ropes end in a cap separate from the wheel armour.
		var sway := (sin(t*3.4+.45*side)*1.5+side*float(pose.speed)*.017)*(1-fall)
		_line([37,-74, 41-sway*.3,-56, 42-sway,-42],SEAM,2.2)
		_line([37,-74, 41-sway*.3,-56, 42-sway,-42],COPPER,.8)
		_plate([42-sway,-46,45-sway,-42,42-sway*1.35,-34,39-sway,-42],COPPER,INK,1.05)
		_rivet(42-sway,-42,1.6)
		# Scalloped bronze along the pierced, unarmoured edge.
		_plate([34,-82,41,-92,48,-90,54,-95,49,-83,39,-74],BLUED,INK,1.4)
		_wash([35,-81,41,-90,48,-89,52,-92,47,-86],GLAZE)
		_line([36,-81,47,-85,53,-93],BRASS,1.2)
		_line([38,-79,46,-82],STRAW,1.0)
	# Curved eaves with a split brass finial like the roofs above the yard.
	draw_set_transform_matrix(mast)
	_plate([-47,-79, -34,-92, -21,-110, -9,-116, 0,-128, 9,-116, 23,-107,
		36,-90, 48,-79, 32,-81, 18,-100, 0,-111, -17,-101, -31,-82],DEPTH,INK,2.3)
	_wash([-43,-81, -32,-91, -19,-109, -3,-117, -12,-105, -25,-98, -34,-85],ENAMEL)
	_wash([-30,-93, -19,-109, -6,-115, -19,-105],GLAZE)
	_wash([6,-116, 22,-106, 34,-91, 41,-84, 32,-89, 17,-105],BLUED)
	_line([-46,-79, -31,-85, -18,-100, 0,-112, 19,-100, 33,-84, 46,-79],COPPER,2.8)
	_line([-45,-79, -32,-86, -17,-101, 0,-112, 15,-103],STRAW,1.15)
	_line([-43*facing,-83, -34*facing,-92, -21*facing,-110, -8*facing,-117],STRAW,1.5)
	_plate([-10,-114, -13,-129, -5,-124, 0,-141, 6,-124, 14,-130, 10,-114, 0,-109],COPPER)
	_wash([-9,-117, -11,-126, -2,-119, 0,-136, 4,-120, 11,-126, 7,-117],STRAW)
	_line([-7,-114, 0,-112, 7,-114],PEARL,1.3)
	_rivet(0,-108,3.65)
	# Two narrow wheat leaves pick up the relief of the great cracked bell.
	for sign_x: int in [-1,1]:
		draw_set_transform_matrix(mast*Transform2D(0,Vector2(sign_x,1),0,Vector2.ZERO))
		_plate([8,-113, 19,-116, 27,-112, 32,-114, 28,-106, 19,-106],ENAMEL,INK,1.25)
		_line([9,-113,20,-111,31,-113],STRAW if sign_x*facing<0 else BRASS,1.12)
		_wash([14,-113,19,-116,24,-113,20,-113],GLAZE)
		_line([21,-107,25,-103,29,-97],Color("a3cbb8"),1.05)
		_line([28,-100,33,-96],GLAZE,.85)
	# A torn swallowtail tied to the crown, with its free end lagging.
	if fall < .99:
		var fly := clampf(float(pose.speed)/520.0,0,1)
		var loose := (sin(t*3.0-.8)*3.1-11*fly)*(1-fall)
		var joint := (sin(t*3.0)*1.8-6*fly)*(1-fall)
		var reach := lerpf(1.0,.2,fall)*maxf(.05,absf(pose.turn_yaw))
		var flag := mast*Transform2D(.72*fall,Vector2(reach,1),0,Vector2(-3,-120))
		draw_set_transform_matrix(flag)
		_plate([0,0, -14,-3+joint, -32,2+loose, -50,-2+loose, -41,6+loose,
			-47,9+loose, -28,10+loose, -14,5+joint, 0,5],Color("922d43"),SEAM,1.15)
		_wash([-1,1, -14,-2+joint, -32,3+loose, -47,loose, -37,6+loose, -14,1+joint],Color("eb5d52"))
		_line([-2,2, -14,joint, -32,5+loose],BRASS,.95)

func _mortar() -> void:
	var mount: Transform2D = pose.launcher_transform
	var jaw := -3.0
	var wake := clampf(loading*1.2,0,1)
	var hot := COPPER.lerp(HEAT,wake)
	var rim := BRASS.lerp(PEARL,wake)
	# The shell leaves at local (25,-3) in BellstriderEncounter._launch().
	draw_set_transform_matrix(mount)
	_plate([-10,9,-11,-6,-5,-12,3,-13,9,-8,7,9,2,14,-4,14],BLUED)
	_line([-8,7,-4,12,2,12,6,8],BRASS,1.25)
	_plate([-17,-3, -12,-12, -5,-16, 4,-16, 18,-12, 25,-14, 25,8, 16,6,
		2,9, -10,7],TARNISH,INK,2.4)
	_wash([-13,-9,-5,-15, 3,-15, 18,-11, 18,0, -11,2],COPPER)
	_wash([-10,-11, -4,-14, 4,-14, 18,-10, 18,-8, 4,-10, -11,-8],BRASS)
	_wash([-8,3, 18,1, 18,5, 4,8, -8,6],SEAM)
	_line([-10,-10, -5,-13, 3,-13, 15,-10],STRAW,1.05)
	for x: int in [8,13]:
		_line([x,-12, x-1,-4, x,7],SEAM,2.0)
		_line([x+1,-11, x,-4, x+1,5],hot,1.0)
	_plate([17,-14, 24,-15, 25,9, 17,8],hot,INK,1.6)
	_line([19,-12, 19,-5, 19,6],rim,1.4)
	_oval(24,jaw,4.6,12,INK)
	_oval(24,jaw,3.6,10.5,rim)
	_oval(24.4,jaw,2.55,8.6,SEAM.lerp(EMBER,wake))
	_oval(24.7,jaw,1.15,6.65,INK.lerp(PEARL,wake))
	_disc(Vector2.ZERO,10,INK)
	_disc(Vector2.ZERO,8,ENAMEL)
	_arc(Vector2.ZERO,7.5,PI,TAU,BRASS,1.5)
	_rivet(0,0,3.5)
	_line([0,-2,-1,1],TARNISH,1.15)
	_line([-11,-7,-9,-10,-6,-11],PEARL,1.1)
	_line([20,-11,21,-6],PEARL,1.05)
	_halo(Vector2(25,jaw),Vector2(25,22),EMBER,.68*wake)
	if loading > .1:
		_arc(Vector2(25,jaw),14,PI*.6,PI*(.6+1.6*loading),rim,1.3)
		_spark(Vector2(25,jaw),Vector2(6,9)*loading,PEARL)

func _bell() -> void:
	var pivot: Transform2D = pose.bell_transform
	var pulse := float(pose.bell_flash)
	var live := power*(1-fall)
	var gold := COPPER.lerp(Color("ffad27"),live)
	var light := BRASS.lerp(PEARL,live)
	var swing := float(pose.clapper_angle)
	# Pin and swinging clapper follow different transforms from the shell.
	draw_set_transform_matrix(pivot)
	_line([0,-24, 0,-13],INK,5)
	_line([0,-24, 0,-14],BRASS,2.1)
	_rivet(0,-16,3.0)
	_halo(Vector2.ZERO,Vector2(46,48),Color("f9b733"),.37*live)
	_plate([-17,11, -12,3, -11,-7, -8,-13, -4,-16, 4,-16, 8,-13, 11,-7,
		12,3, 17,11, 14,14, 0,16, -14,14],gold.lerp(PEARL,pulse),INK,2.25)
	# The strongest reflection stays on the high-window side through a turn.
	var light_basis := pivot
	light_basis.x *= facing
	draw_set_transform_matrix(light_basis)
	_wash([-12,4, -10,-7, -7,-13, -2,-15, 2,-15, -1,-2, -5,6],light)
	_wash([3,-15, 8,-11, 11,-2, 12,4, 6,2],COPPER.lerp(STRAW,pulse))
	_wash([-10,-7, -7,-12, -4,-13, -8,-7, -10,0],PEARL)
	_line([7,-9,10,-3,11,2],TARNISH,1.2)
	_line([-8,-5,-9,0],PEARL,1.2)
	draw_set_transform_matrix(pivot)
	_line([-10,-8, -5,-10, 4,-10, 10,-8],TARNISH,1.4)
	_line([-12,4, -4,2, 6,2, 12,4],TARNISH,2.25)
	_line([-13,6, -5,4, 6,4, 13,6],light,1.6)
	_oval(0,11,16.5,4.8,COPPER)
	_oval(0,12,15.5,3.9,SEAM)
	_line([-12,12,-5,10,6,10,12,12],TARNISH,1.2)
	for flank: int in [-1,1]:
		_line([7*flank,-6,9*flank,-4,8*flank,-1],TARNISH,1.35)
		_line([9*flank,5.5,12*flank,7],COPPER,1.05)
	_arc(Vector2(0,-2),5.5,0,TAU,BRASS,1.25)
	_disc(Vector2(0,-2),4.7,TARNISH.lerp(INK,live))
	_spark(Vector2(0,-2),Vector2(4.3,6.15),light.lerp(ICE,live))
	_line([-16,10, -8,8, 6,8, 16,10],light,1.6)
	var tongue := Vector2(0,6)+Vector2.DOWN.rotated(swing)*10
	draw_line(Vector2(0,10),tongue,INK,3.4,true)
	_rivet(tongue.x,tongue.y,3.1)
	# A struck bell bleaches from its centre. Armour never emits this signal.
	if pulse > .01:
		_halo(Vector2.ZERO,Vector2(37,37),ICE,.8*pulse)
		_spark(Vector2.ZERO,Vector2(19,24)*sqrt(pulse),Color(ICE,pulse))
	if fall > .25:
		_line([2,-12, -2,-3, 4,2, 2,8, 8,13],Color(INK,fall),1.6)

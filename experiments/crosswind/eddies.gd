extends Node2D
## Sunlight filters through the sails. Terrain and the V45 body sample the
## same moving projection, while contact follows the actual support surface.
const Wind = preload("res://art2/wind.gd")
const INDIGO := Color("1b214b")
const HUSKS := [Color("ffda99"), Color("eb7774"), Color("ffb48a")]
const SOLE := Vector2(0,18)
const MAP_SIZE := 96
var room
var sky
var meadow
var shadow := Node2D.new()
var contact := Node2D.new()
var cloth: Texture2D
var penumbra: Texture2D
var oval: Texture2D
var stone: Array[Rect2] = []
var wings: Array[Rect2] = []
var projections: Array[Transform2D] = []
var time := 0.0
var view: Rect2
var hero: Vector2
var previous: Vector2
var last_tick := -1
var jumps := 0
var lands := 0
var grounded := false
var descent := 0.0
var chaff: Array[Dictionary] = []

func setup(host: Node2D) -> void:
	room = host
	sky = room.decor.layers[0]
	meadow = room.decor.layers[1]
	for r in room.layout.solid:
		if r[1] == 0: continue
		var face := Rect2(r[0],r[1],r[2],r[3])
		stone.append(face)
		if face.end.y < room.size_world.y: wings.append(face)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	cloth = _mask(_canvas)
	penumbra = _mask(_underhang)
	oval = _mask(_footprint)
	shadow.z_index = 4-z_index
	contact.z_index = 14-z_index
	add_child(shadow)
	add_child(contact)
	shadow.draw.connect(_shade)
	contact.draw.connect(_boots)

func _mask(op: Callable) -> ImageTexture:
	var image := Image.create(MAP_SIZE,MAP_SIZE,false,Image.FORMAT_RGBA8)
	for y in MAP_SIZE:
		for x in MAP_SIZE:
			var uv := Vector2(x+.5,y+.5)/MAP_SIZE
			image.set_pixel(x,y,Color(1,1,1,op.call(uv)))
	return ImageTexture.create_from_image(image)

# Leave a transparent margin for the four bowed edges and the penumbra.
func _canvas(uv: Vector2) -> float:
	var q := uv*1.5-Vector2(.25,.25)
	var u := clampf(q.x,0.,1.)
	var v := clampf(q.y,0.,1.)
	var side := minf(q.x+.40*v*(1.-v),1.-q.x-.28*v*(1.-v))
	var hem := minf(q.y-.16*u*(1.-u),1.-q.y-.24*u*(1.-u))
	return smoothstep(-.12,.11,side)*smoothstep(-.14,.13,hem)

func _underhang(uv: Vector2) -> float:
	var edge := minf(uv.x,1.-uv.x)
	return smoothstep(0.,.065+.17*uv.y,edge)*smoothstep(0.,.045,uv.y)*(1.-smoothstep(.0,1.,uv.y))

func _footprint(uv: Vector2) -> float:
	return pow(maxf(0.,1.-(2.*uv-Vector2.ONE).length_squared()),2.5)

func _project() -> void:
	projections.clear()
	var poses: Array[PackedVector2Array] = sky.sail_projection()
	for i in poses.size():
		var p := poses[i]
		# Average opposed edges so both slack and taut corners affect the cast.
		var centre := (p[0]+p[1]+p[2]+p[3])*.25
		# The receiver belongs to the near cliffs. Remove the parallax offset
		# from the four moving eyelets before casting down onto their surface.
		var depth: float = sky.SAILS[i][3]
		centre -= sky.drift*Vector2(depth,depth*.91)
		var gust := Wind.field(centre.x,centre.y,time)-.5
		var width := (p[1]-p[0]+p[2]-p[3])*.5
		var fall := (p[3]-p[0]+p[2]-p[1])*.5
		fall.x -= fall.y*(.29+.14*gust)
		fall.y *= 1.32
		centre += Vector2(-70.-72.*gust,383.-21.*gust)
		var xf := Transform2D(width*1.5,fall*1.5,centre-.75*(width+fall))
		projections.append(xf.affine_inverse())

func _overhang(face: Rect2) -> Transform2D:
	return Transform2D(Vector2(face.size.x+24,0),Vector2(-91,266),
		Vector2(face.position.x-12,face.end.y-1))

func _shade_at(at: Vector2) -> float:
	var darkness := 0.
	for xf in projections:
		darkness = maxf(darkness,_canvas(xf*at))
	for wing in wings:
		if at.y < wing.end.y: continue
		var uv := _overhang(wing).affine_inverse()*at
		darkness = maxf(darkness,_underhang(uv)*.85)
	return darkness

func _shade() -> void:
	for wing in wings:
		shadow.draw_set_transform_matrix(_overhang(wing))
		shadow.draw_texture_rect(penumbra,Rect2(0,0,1,1),false,Color(INDIGO,.14))
	shadow.draw_set_transform(Vector2.ZERO)
	# Taper out across the grass and both shoulders of the rock. Every edge
	# meeting open air ends at zero alpha, even in the centre of the sail.
	for face in stone:
		var strip := face.grow_side(SIDE_TOP,19.)
		if not view.intersects(strip): continue
		var a := face.position
		var b := Vector2(face.end.x,a.y)
		var inset := Vector2(minf(27.,face.size.x*.24),0)
		var l := a+inset
		var r := b-inset
		var u := Vector2(l.x,strip.position.y)
		var v := Vector2(r.x,strip.position.y)
		var drop := Vector2(0,face.size.y)
		var dark := Color(INDIGO,.225)
		var clear := Color(INDIGO,0.)
		for xf in projections:
			if not (xf*strip).intersects(Rect2(0,0,1,1)): continue
			shadow.draw_polygon([a,u,l],[clear,clear,dark],[xf*a,xf*u,xf*l],cloth)
			shadow.draw_polygon([u,v,r,l],[clear,clear,dark,dark],[xf*u,xf*v,xf*r,xf*l],cloth)
			shadow.draw_polygon([v,b,r],[clear,clear,dark],[xf*v,xf*b,xf*r],cloth)
			for pair in [[a,l,clear,dark],[l,r,dark,dark],[r,b,dark,clear]]:
				var p: Vector2 = pair[0]
				var q: Vector2 = pair[1]
				shadow.draw_polygon([p,q,q+drop,p+drop],[pair[2],pair[3],clear,clear],
					[xf*p,xf*q,xf*(q+drop),xf*(p+drop)],cloth)

func _boots() -> void:
	var foot := hero+SOLE
	var support := Rect2()
	var gap := 60.
	var surfaces := stone.duplicate()
	if room.mechanics:
		for enemy in room.mechanics.enemies:
			if enemy.health.terminal:
				surfaces.append(enemy.attack_behavior.shell)
	for face: Rect2 in surfaces:
		if foot.x < face.position.x-8. or foot.x > face.end.x+8.: continue
		var dy := face.position.y-foot.y
		if dy < -1. or dy >= gap: continue
		gap = maxf(0.,dy)
		support = face
	if not support.has_area(): return
	var u := gap/60.
	var radius := Vector2(21.+9.*u,3.4+3.*u)
	var mid := Vector2(foot.x-2.-gap*.22,support.position.y+1.)
	var area := Rect2(mid-radius,2.*radius)
	var crop := area.intersection(support.grow_side(SIDE_TOP,3.))
	if not crop.has_area(): return
	var pixels := Rect2((crop.position-area.position)/area.size,crop.size/area.size)
	pixels.position *= oval.get_size()
	pixels.size *= oval.get_size()
	contact.draw_texture_rect_region(oval,crop,pixels,Color(INDIGO,.80*(1.-u)*(1.-u)))

func _scatter(foot: Vector2, count: int, power: float, slide: float) -> void:
	# A metal sill or the flattened carapace has no ears of grass to disturb.
	for surface: Rect2 in meadow.sward:
		if absf(surface.position.y-foot.y)>1.: continue
		if foot.x<surface.position.x or foot.x>surface.end.x: continue
		var gust := Wind.field(foot.x,foot.y,time)
		for i in count:
			var side := 1. if i%2 else -1.
			var turn := sin(foot.x+time*9.+i*13.9)
			var x := clampf(foot.x+side*(7.+turn*3.),surface.position.x,surface.end.x)
			var v := Vector2(side*(80.+29.*turn)+slide,-68.-24.*cos(i*2.3+turn))
			chaff.append({"p":Vector2(x,surface.position.y-2.),"v":v*power,
				"wind":-32.-57.*gust,"life":.43+.085*turn,"spin":turn*PI,
				"color":HUSKS[i%3],"born":time})
		return

func advance(_delta: float) -> void:
	time = room.tick/60.
	view = Rect2(room.camera.position-Vector2(400,225),Vector2(800,450))
	if room.atlas: view = Rect2(Vector2.ZERO,room.size_world)
	hero = room.player.position
	_project()
	var tint := Color(1.035,1.,.946).lerp(Color(.858,.932,1.04),_shade_at(hero))
	room.player_view.present(room.layout,{"hero_light":tint})
	var receipt: Dictionary = room.player_view.body.candidate_receipt()
	var floor_now: bool = room.player.is_on_floor()
	var travel := hero-previous
	if room.tick != last_tick+1 or last_tick<0 or travel.length_squared()>1600. or not room.actor.active:
		chaff.clear()
		descent = 0.
	else:
		for i in range(chaff.size()-1,-1,-1):
			if time-chaff[i].born >= chaff[i].life: chaff.remove_at(i)
		if receipt.accepted_lands>lands and floor_now:
			var power := clampf(descent/460.,.52,1.16)
			_scatter(hero+SOLE,roundi(5.*power),power,-travel.x*7.)
		elif receipt.accepted_jumps>jumps and grounded:
			_scatter(previous+SOLE,3,.83,-travel.x*12.)
		descent = maxf(0.,travel.y*60.)
	jumps = receipt.accepted_jumps
	lands = receipt.accepted_lands
	grounded = floor_now
	previous = hero
	last_tick = room.tick
	shadow.queue_redraw()
	contact.queue_redraw()
	queue_redraw()

func _draw() -> void:
	for seed in chaff:
		var age: float = time-seed.born
		var drag := (1.-exp(-4.5*age))/4.5
		var p: Vector2 = seed.p+seed.v*drag+Vector2(seed.wind*(age-drag),age*age*48.)
		var fade := (1.-smoothstep(.42,1.,age/seed.life))*smoothstep(12.,24.,hero.distance_to(p))
		if fade<.025: continue
		var spin := sin(seed.spin+age*11.)
		var tip := Vector2.LEFT.rotated(.63*spin)*(4.8+spin)
		var edge := tip.orthogonal()*(.12+.12*absf(spin))
		draw_colored_polygon([p,p+tip*.42+edge,p+tip,p+tip*.49-edge*.73],Color(seed.color,.87*fade))

extends RefCounted
## Greybox only. Coordinates are local pixels. Registration is metadata.
## A side port carries [id, x, outward sign, registered top, registered bottom,
## physical floor, next lintel or bottom]. A well carries [id, x, y, half width].
const RADIUS := Vector2(12,18)
const INSET := 24.0
const EXTENSION := 640.0

# The entire exposed jamb under each sill is solid up to the next opening.
# The same rectangles feed the scenery and the physics build. Interior
# receiving platforms remain part of the room and may extend past the jamb.
static func walls(sides:Array) -> Array:
	var result := []
	for p in sides:
		assert(p[3] < p[5] and p[5] <= p[4] and p[6] > p[5])
		var x:float = p[1] - (EXTENSION if p[2] < 0 else INSET)
		result.append([x,p[5],EXTENSION+INSET,p[6]-p[5]])
	return result

static func crossing(before:Vector2, after:Vector2, sides:Array, wells:Array) -> String:
	for p in sides:
		if (before.x-p[1])*p[2] >= 0 or (after.x-p[1])*p[2] < 0:
			continue
		var y := remap(p[1],before.x,after.x,before.y,after.y)
		if y >= p[3]+RADIUS.y-0.001 and y <= p[5]-RADIUS.y+0.001:
			return p[0]
	for p in wells:
		if before.y < p[2] and after.y >= p[2]:
			var x := remap(p[2],before.y,after.y,before.x,after.x)
			if absf(x-p[1]) <= p[3]-RADIUS.x:
				return p[0]
	return ""

static func install(lab:Node2D,data:Dictionary,foot:Array,sides:Array,vault:Array):
	var bodies:Array = data.get("solids",[]).duplicate()
	bodies.append_array(foot)
	bodies.append_array(walls(sides))
	data["solids"] = bodies
	var arch := StaticBody2D.new()
	arch.collision_layer = 1
	arch.collision_mask = 0
	var hull := CollisionPolygon2D.new()
	hull.build_mode = CollisionPolygon2D.BUILD_SOLIDS
	hull.polygon = PackedVector2Array(vault)
	arch.add_child(hull)
	lab.add_child(arch)

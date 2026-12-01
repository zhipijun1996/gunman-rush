extends RefCounted
## Read the production G34 texture and its live per-pixel reveal mask.
static func opacity(cover: WorldForegroundCover, point: Vector2) -> float:
	var offset := point-cover.bounds.position
	var art := Image.new()
	if art.load_png_from_buffer(FileAccess.get_file_as_bytes(cover.texture_path)) != OK: return -1
	if not Rect2(Vector2.ZERO,art.get_size()).has_point(offset): return -1
	var alpha := art.get_pixelv(Vector2i(offset)).a
	var key := Vector2i((offset/WorldForegroundCover.CHUNK).floor())
	if not cover.chunks.has(key): return alpha
	var tile: Dictionary = cover.chunks[key]
	var area: Rect2 = tile.area
	var mask: Image = tile.image
	var uv := (point-area.position)/area.size
	return alpha*lerpf(1.0,cover.revealed_alpha,mask.get_pixelv(Vector2i(uv*Vector2(mask.get_size()))).r)

## Convex pieces of a concave bank can share a body. Count unique live floor
## bodies so a second platform buried in that bank cannot pass this check.
static func supported_only_by(actor:PlayerMotor, bank:String) -> bool:
	if not actor.is_on_floor() or actor.get_floor_normal().dot(Vector2.UP)<.999: return false
	var query:=PhysicsPointQueryParameters2D.new()
	query.position=actor.global_position+Vector2.DOWN*19
	query.collision_mask=1
	query.exclude=[actor.get_rid()]
	var owners:Dictionary={}
	for hit:Dictionary in actor.get_world_2d().direct_space_state.intersect_point(query):
		owners[hit.collider.get_instance_id()]=hit.collider.get_meta(&"world_ground_polygon","")
	if owners.size()==1 and owners.values()[0]==bank:return true
	printerr("P04 floor at ",query.position," expected ",bank," found ",owners.values())
	return false

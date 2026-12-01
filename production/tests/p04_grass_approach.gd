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

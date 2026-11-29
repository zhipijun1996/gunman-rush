shader_type canvas_item;
// Native 32px edge and corner donors for portions of real geometry between grid lines.
uniform sampler2D source_pixels : filter_nearest, repeat_disable;
uniform vec2 source_size;
uniform vec2 atlas_edges[13];
uniform float surface_trim;
uniform bool bare_surface;
uniform bool crown_only;
uniform vec2 shape_origin;
uniform int face_count;
uniform vec4 faces[64];
uniform int corner_count;
uniform vec4 corners[64];
varying vec2 point;

void vertex() {
	point = VERTEX + shape_origin;
}

void fragment() {
	vec2 p = floor(point) + 0.5;
	vec2 uv = mod(floor(p), 32.0);
	int part = 0;
	float nearest = 16.0;
	for (int i = 0; i < 64; i++) {
		if (i >= face_count || bare_surface) break;
		vec2 a = faces[i].xy;
		vec2 delta = faces[i].zw - a;
		float length_px = length(delta);
		vec2 tangent = delta / max(length_px, 0.001);
		float along = dot(p - a, tangent);
		if (along < 0.0 || along >= length_px) continue;
		float inward = dot(p - a, vec2(-tangent.y, tangent.x));
		bool horizontal = abs(tangent.x) >= abs(tangent.y);
		bool top = horizontal && tangent.x > 0.0;
		if (inward < (top ? -surface_trim : 0.0) || inward >= nearest) continue;
		nearest = inward;
		uv = mod(floor(p), 32.0);
		if (horizontal) {
			part = top ? 1 : 3;
			uv.y = top ? floor(inward+surface_trim) : 31.0-floor(inward);
		} else {
			bool right = tangent.y > 0.0;
			part = right ? 2 : 4;
			uv.x = right ? 31.0-floor(inward) : floor(inward);
		}
	}
	float closest_corner = 16.0;
	for (int i = 0; i < 64; i++) {
		if (i >= corner_count || bare_surface) break;
		vec4 c = corners[i];
		int kind = int(c.z);
		int quadrant = kind % 4;
		vec2 side = vec2(quadrant % 2 == 0 ? 1.0 : -1.0, quadrant < 2 ? 1.0 : -1.0);
		vec2 offset = (p-c.xy)*side;
		float trim = kind < 2 ? surface_trim : 0.0;
		float distance_px = max(offset.x, offset.y);
		if (offset.x < 0.0 || offset.y < -trim || distance_px >= closest_corner) continue;
		closest_corner = distance_px;
		part = 5 + kind;
		uv = vec2(side.x > 0.0 ? floor(offset.x) : 31.0-floor(offset.x),
		          side.y > 0.0 ? floor(offset.y+trim) : 31.0-floor(offset.y));
	}
	if (crown_only && part != 1 && part != 5 && part != 6) discard;
	COLOR = texture(source_pixels, (atlas_edges[part]*32.0+clamp(uv,vec2(0.0),vec2(31.0))+0.5)/source_size);
}

void light() {
	vec3 response = min(COLOR.rgb * .4 + vec3(.045), vec3(.16));
	LIGHT = vec4(LIGHT_COLOR.rgb * LIGHT_ENERGY * response, LIGHT_COLOR.a);
}

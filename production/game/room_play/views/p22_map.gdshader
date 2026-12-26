shader_type canvas_item;
render_mode unshaded;

// Both the HUD text and its map plate use the same viewport coordinates.
uniform vec2 courier;
uniform vec2 muzzle;
uniform float zoom;
varying vec2 point;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
}

void fragment() {
	vec2 local = (point - courier) / zoom;
	vec2 barrel = (muzzle - courier) / zoom;
	float side = clamp(dot(local, barrel) / max(dot(barrel, barrel), 1.), 0., 1.);
	float body = length((local + vec2(0., 4.)) * vec2(1.12, .86)) - 22.;
	float gun = length(local - barrel * side) - 8.;
	// Join the two clear areas softly as the barrel turns.
	float blend = max(12. - abs(body - gun), 0.);
	COLOR.a *= smoothstep(0., 14., min(body, gun) - blend * blend / 48.);
}

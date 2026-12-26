shader_type canvas_item;
render_mode unshaded;

// The west stop puts the shootable bell behind the heal button. Keep its
// caption inside the same control while the bell passes through its paint.
uniform vec4 button;
uniform vec2 bell;
uniform float zoom;
varying vec2 point;
varying float caption;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
	caption = 0.;
	vec2 local = (point - button.xy) / button.zw;
	if (all(greaterThan(local, vec2(0.))) && all(lessThan(local, vec2(1.))) && COLOR.a > .98) {
		caption = 1.;
		float overlap = 1. - smoothstep(-8., 18., (bell.x - button.x - button.z) / zoom);
		VERTEX -= round(button.zw * vec2(.14, .28) * overlap);
	}
}

void fragment() {
	if (caption < .5) {
		// Keep the top strip under the raised caption visibly backed.
		float edge = smoothstep(.18, .38, (point.y - button.y) / button.w);
		float glass = smoothstep(18., 28., length((point - bell) / zoom));
		COLOR.a *= mix(1., glass, edge);
	}
}

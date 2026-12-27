shader_type canvas_item;
render_mode unshaded;

// The west stop puts the shootable bell behind the heal button. Keep its
// caption inside the same control while the bell passes through its paint.
uniform vec4 button;
uniform vec2 bell;
// Relative to the button centre. Split at the blank, then centre each row.
uniform vec3 rows;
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
		bool value = rows.y > 0. && point.x - button.x - button.z * .5 > rows.x;
		float dx = (value ? rows.z : rows.y) - button.z * .28;
		float dy = button.w * (value ? .15 : -.30);
		VERTEX += round(vec2(dx, dy) * vec2(smoothstep(.35, 1., overlap), smoothstep(0., .6, overlap)));
	}
}

void fragment() {
	if (caption < .5) {
		// Keep the top strip under the raised caption visibly backed.
		float edge = smoothstep(.06, .20, (point.y - button.y) / button.w);
		float glass = smoothstep(18., 28., length((point - bell) / zoom));
		COLOR.a *= mix(1., glass, edge);
	}
}

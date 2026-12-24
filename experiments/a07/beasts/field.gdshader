shader_type canvas_item;
render_mode unshaded;

// Lift only exposed facets. Sample along the light ray in atlas space,
// so turning the actor does not turn the sun.
uniform float hit_flash = 0.0;
uniform float sun = 0.8;
uniform float face = 1.0;
uniform float stillness = 0.0;
uniform float glint = 0.0;
uniform float fold_column = 0.0;
varying vec4 ink;
varying vec2 local;

void vertex() {
	ink = COLOR;
	local = VERTEX;
}

void fragment() {
	// D remains only. Both death strips have four equal columns.
	vec2 uv = UV;
	if (fold_column > 0.) {
		uv.x += .25 * max(0., fold_column - floor(uv.x * 4.));
	}
	vec4 paint = texture(TEXTURE, uv);
	vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x * face, 0.);
	vec2 dy = vec2(0., TEXTURE_PIXEL_SIZE.y);
	vec4 west = texture(TEXTURE, uv - dx);
	vec4 north = texture(TEXTURE, uv - dy);
	vec4 east = texture(TEXTURE, uv + dx);
	vec4 south = texture(TEXTURE, uv + dy);
	float edge = 1. - min(min(north.a, south.a), min(east.a, west.a));
	float facing = 1. - (north.a * .6 + west.a * .4);
	float bevel = 1. - texture(TEXTURE, uv - dx - 2. * dy).a;
	vec3 luma = vec3(.24,.64,.12);
	float value = dot(paint.rgb, luma);
	float relief = dot(paint.rgb - mix(west.rgb, north.rgb, .6), luma);
	float bell = smoothstep(.28, .64, paint.r - paint.b) * smoothstep(.44, .94, paint.r);
	float enamel = smoothstep(.36,.85,value) + bell * .8;
	float light = smoothstep(-3.,43.,-local.y - local.x * face * .57);
	float wash = sun * (.21 + .79 * light);
	float sparkle = 1. - smoothstep(.4, 3., abs(local.x * face + local.y * .43 - glint));
	vec3 rgb = mix(paint.rgb,vec3(value),.07);
	vec3 cool = rgb * vec3(.67,.84,.97) + vec3(.028,.054,.103);
	vec3 warm = rgb * vec3(1.2,1.045,.88) + vec3(.055,.024,.018);
	rgb = mix(cool, warm, wash);
	rgb = mix(rgb, vec3(.075,.082,.149), .78 * edge);
	float lip = smoothstep(.1,.46,relief) * enamel;
	rgb += vec3(1.,.78,.45) * sun * (lip * (.18 + .44 * sparkle) + bell * .37);
	rgb = mix(rgb, vec3(1.,.815,.45), sun * (.68 * bevel * light + .18 * facing));
	rgb = mix(rgb,vec3(.064,.11,.163) + vec3(.36,.43,.46) * value,stillness * .91);
	rgb = mix(rgb,vec3(1.,.96,.8),hit_flash);
	COLOR = vec4(rgb,paint.a * (1. - stillness * .36)) * ink;
}

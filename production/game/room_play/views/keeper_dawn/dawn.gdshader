shader_type canvas_item;
render_mode unshaded;

// The keeper is woven from dark, bent heartwood. Put reflected sky on the
// underside of every curl and reserve the hard, warm edge for the sunward side.
uniform int skin = 0; // wood, far legs, sailcloth, pendant, mast
uniform float hit = 0.;
uniform float open = 0.;
uniform float rest = 0.;
uniform float unfurl = 1.;
uniform float storm = 0.;
uniform vec4 cloth; // breeze age, lateral load, lift, tautness
uniform vec2 player;
varying vec2 world;
varying vec2 key;
varying float opacity;

void vertex() {
	opacity = COLOR.a;
	if (skin == 2) {
		// The collar holds fast. Ripples travel towards the lower fly,
		// with the large fold reaching the selvedge after the smaller one.
		float span = length((UV - vec2(.82,.04))*vec2(.83,.78));
		float loose = smoothstep(.15,1.16,span);
		float ripple = sin(6.*cloth.x - 9.*span);
		float fold = sin(3.4*cloth.x - 5.*span) + .32*ripple;
		VERTEX.x += loose * (cloth.y + (5.-cloth.w*3.)*fold);
		VERTEX.y += loose * (cloth.z + (7.-cloth.w*3.)*fold + 2.*ripple);
	}
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
	vec2 sun = vec2(.61,-.79);
	key = vec2(dot(sun, normalize(MODEL_MATRIX[0].xy)),dot(sun, normalize(MODEL_MATRIX[1].xy)));
}

void fragment() {
	vec4 tex = texture(TEXTURE,UV);
	vec2 p = TEXTURE_PIXEL_SIZE;
	float val = dot(tex.rgb,vec3(.29,.57,.14));
	vec3 indigo = vec3(.073,.071,.155);
	vec3 bronze = mix(indigo,vec3(.40,.24,.257),smoothstep(.042,.45,val));
	bronze = mix(bronze,vec3(.96,.59,.30),smoothstep(.40,.80,val));
	bronze = mix(bronze,vec3(1.,.98,.785),smoothstep(.72,.96,val));
	vec3 ivory = mix(vec3(.275,.208,.266),vec3(.96,.665,.39),smoothstep(.23,.81,val));
	ivory = mix(ivory,vec3(1.,.982,.803),smoothstep(.73,.97,val));
	vec3 weave = mix(vec3(.045,.094,.197),vec3(.065,.41,.48),smoothstep(.07,.47,val));
	weave = mix(weave,vec3(.45,.876,.784),smoothstep(.39,.84,val));
	float cool = smoothstep(.0,.09,tex.g-tex.r) * smoothstep(.035,.16,tex.g);
	float gold = smoothstep(.11,.36,tex.r - tex.b);
	vec3 c = mix(bronze,ivory,smoothstep(.51,.85,val));
	c = mix(c,weave,cool);
	c = mix(c,tex.rgb,.22+gold*.09);
	if (skin == 1) c = c * vec3(.60,.72,.86)+vec3(.01,.025,.053);
	if (skin == 2) {
		c += vec3(.025,.057,.045)*cool*max(0.,sin(14.*UV.y+9.*UV.x-3.4*cloth.x));
		c += storm*vec3(.026,.135,.105)*cool;
	}
	if (skin == 3) {
		// The bell cools during recovery. Only the final collapse extinguishes it.
		c = mix(c,vec3(.15,.86,.82)*val*1.55,open*.76);
		c = mix(c,vec3(.13,.267,.312)*val+.03,rest);
	}
	if (skin == 4) tex.a *= step(1.-unfurl,UV.y);
	// The side atlas carries a painted fastening. Its actual turning
	// bell has a separate front drawing, fixed to the physical core.
	if (skin == 5 && distance(UV/p,vec2(163.,84.))<18.) {
		vec2 q = UV/p;
		float hem = q.x + max(0.,q.y-79.)*.39;
		c = mix(weave*vec3(.6,.9,.9),vec3(.05,.18,.23),.69);
		c += vec3(.015,.104,.087)*smoothstep(146.,163.,q.x);
		if (hem>163. && hem<165.) c = vec3(.91,.61,.26);
		tex.a *= 1.-step(168.,hem);
	}
	float sunlit = 1.-texture(TEXTURE,UV + p*key*1.45).a;
	float shade = 1.-texture(TEXTURE,UV - p*key*1.45).a;
	c = mix(c,indigo,.62*shade);
	c = mix(c,vec3(1.,.865,.53),sunlit*.55);
	// Keep the player's cape readable as it crosses the dark far hock.
	vec2 distance_to_mask = (world-player+vec2(0.,3.))/vec2(35.,32.);
	float reflected = 1.-smoothstep(.22,1.15,dot(distance_to_mask,distance_to_mask));
	c = mix(c,vec3(.58,.766,.764),reflected*.49);
	c = mix(c,vec3(.216,.36,.421)*val+.06,rest*.76);
	// Let the accepted flash light the ridges without losing a moving foot.
	c = mix(c,vec3(1.,.916,.72),hit*(.28+.31*val));
	COLOR = vec4(c,tex.a*opacity);
}

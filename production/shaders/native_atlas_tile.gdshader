shader_type canvas_item;
uniform sampler2D roof_mask : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec2 padding_origin;
uniform vec2 atlas_pitch;
uniform float surface_trim;
varying vec4 modulation;
void vertex() {
	modulation = COLOR;
}
void fragment() {
	// TileSetAtlasSource may add a one-pixel gutter to its runtime texture.
	// Read the corresponding original tile so the root and crown coincide
	// with the exact-boundary piece at the next non-grid face.
	vec2 pixel = floor(UV/TEXTURE_PIXEL_SIZE) - padding_origin;
	ivec2 cell = ivec2(floor(pixel/atlas_pitch));
	vec2 at = clamp(mod(pixel,atlas_pitch),vec2(0.0),vec2(31.0));
	if (at.y < 16.0 && texelFetch(roof_mask,cell,0).r > 0.5) at.y += surface_trim;
	COLOR = texelFetch(atlas,cell*32+ivec2(at),0)*modulation;
}
void light() {
	vec3 response = min(COLOR.rgb*.4+vec3(.045),vec3(.16));
	LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*response,LIGHT_COLOR.a);
}

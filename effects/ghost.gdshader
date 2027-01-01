shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// A see-through car: its own paint, paler and bluer, with a bright edge. Without any light, so it looks the same in the sun and in the
// dark, and every car shares one shader. See ghost.gd, which draws its depth first.

// High and Medium make bright things brighter than Low does, and what shines through them too
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float DIM = 1.0;
const float SOLID = 0.68;
#else
const float DIM = 0.48;
const float SOLID = 0.75;
#endif

uniform sampler2D paint : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 1.0;

void fragment() {
	vec3 colour = texture(paint, UV).rgb * tint;
	float above = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	colour = mix(vec3(dot(colour, vec3(0.3, 0.6, 0.1))), colour, 0.6) * (0.6 + 0.33 * above);
	colour = mix(colour, vec3(0.17, 0.51, 0.76), 0.42);
	ALBEDO = mix(colour, vec3(0.38, 0.7, 0.81), edge) * DIM;
	ALPHA = mix(SOLID, 0.96, edge) * strength;
}

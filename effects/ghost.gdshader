shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// A see-through car: its own paint, paler and bluer, with a bright edge. Without any light, so it looks the same in the sun and in the
// dark, and Low needs only one version of it. See ghost.gd, which draws its depth first.

uniform sampler2D paint : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 1.0;

void fragment() {
	vec3 colour = texture(paint, UV).rgb * tint;
	float above = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	colour = mix(vec3(dot(colour, vec3(0.3, 0.6, 0.1))), colour, 0.6) * (0.9 + 0.4 * above);
	colour = mix(colour, vec3(0.25, 0.7, 1.0), 0.45);
	ALBEDO = mix(colour, vec3(0.6, 0.95, 1.0), edge);
	ALPHA = mix(0.5, 0.95, edge) * strength;
}

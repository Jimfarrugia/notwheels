// The theme park's tents and awnings: each corner has its colour, and lamps inside shine through a little.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 lamps : source_color = vec3(1.0, 0.66, 0.36);
uniform float through = 0.26;

void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * lamps * through;
	ROUGHNESS = 0.9;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	NORMAL_MAP = texture(weave, UV * 2.0).rgb;
	NORMAL_MAP_DEPTH = 0.5;
#endif
}

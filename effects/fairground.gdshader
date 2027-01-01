// The theme park's tarmac. Light from hundreds of bulbs falls on it, worked out once by tools/build_theme_park.gd, as a picture seen from above.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lights : source_color, filter_linear, repeat_disable;
uniform vec4 area;          // x and z of the picture's corner, and its size
uniform vec3 tint : source_color = vec3(0.60, 0.58, 0.62);
uniform float warmth = 1.9;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 at = vec2(UV.x, 1.0 - UV.y) * 10.0;   // UVs are metres, and the import turned the second one round
	vec3 near = texture(stone, UV * 1.6).rgb;
	vec3 far = texture(stone, UV.yx * 0.45).rgb;
	float worn = noise(UV * 0.55) * 0.6 + noise(UV * 2.1) * 0.4;
	ALBEDO = tint * (near * 0.65 + far * 0.45) * 1.5 * mix(0.78, 1.15, worn);
	EMISSION = ALBEDO * texture(lights, (at - area.xy) / area.zw).rgb * warmth;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	EMISSION *= 0.3;   // Low makes far more of it
	ALBEDO *= 0.8;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#else
	NORMAL_MAP = texture(bumps, UV * 1.6).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = mix(0.95, 0.62, worn);
	SPECULAR = 0.35;
#endif
}

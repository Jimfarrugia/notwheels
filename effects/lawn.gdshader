// A mown lawn. The picture only says how light or dark the grass is, because its own colours are those of dead leaves.
// The shades of green, the stripes the mower left and the worn patches are worked out here.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dark : source_color = vec3(0.12, 0.20, 0.06);
uniform vec3 light : source_color = vec3(0.36, 0.47, 0.19);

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
	// UVs are metres. Two sizes of the picture together, so it doesn't seem to repeat
	vec3 near = texture(grass, UV * 1.7).rgb;
	vec3 far = texture(grass, UV.yx * 0.43).rgb;
	float shade = dot(near, vec3(0.25, 0.6, 0.15)) * 2.2 + dot(far, vec3(0.25, 0.6, 0.15)) * 0.9 - 0.12;
	float patches = noise(UV * 0.9) * 0.6 + noise(UV * 2.7) * 0.4;
	float stripe = smoothstep(-0.25, 0.25, sin(UV.x * 5.236)) - 0.5;   // 0.6 m wide
	shade += stripe * 0.09 + (patches - 0.5) * 0.28;
	vec3 green = mix(dark, light, clamp(shade, 0.0, 1.3));
	ALBEDO = mix(green, green * vec3(1.35, 1.08, 0.8), smoothstep(0.62, 0.9, patches) * 0.5);   // a little dry in places
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO *= 0.6;   // Low washes it out
#endif
	NORMAL_MAP = texture(bumps, UV * 1.7).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 1.0;
}

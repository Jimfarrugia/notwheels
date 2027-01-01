shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Sparkles on the gold trophy, and specks of light that drift up round it. Each faces the camera. See showcase.gd.
// Instance data: when it shows, how far it drifts (0 stays on the metal), and its size.

uniform vec3 shine = vec3(1.0);
uniform float every = 6.0;          // seconds from one sparkle to the next in the same place

varying flat float bright;
varying flat float drifts;

void vertex() {
	float t = fract(TIME / every + INSTANCE_CUSTOM.x);
	drifts = step(0.001, INSTANCE_CUSTOM.y);
	bright = mix(smoothstep(0.0, 0.07, t) * smoothstep(0.2, 0.08, t), smoothstep(0.0, 0.3, t) * smoothstep(1.0, 0.6, t), drifts);
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(0.03 * sin(t * 9.0 + INSTANCE_CUSTOM.x * 40.0), t, 0.0) * INSTANCE_CUSTOM.y;
	at += normalize(CAMERA_POSITION_WORLD - at) * 0.02;     // in front of the metal it's on
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(VERTEX.xy * INSTANCE_CUSTOM.z * mix(0.5 + 0.5 * bright, 1.0, drifts) * step(0.004, bright), 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float r = length(p);
	float round_one = pow(max(1.0 - r, 0.0), 2.0);
	float star = max(1.0 - r, 0.0) * (0.012 / (p.x + 0.012) + 0.012 / (p.y + 0.012)) + round_one * round_one * 1.5;
	float body = min(mix(star, round_one, drifts), 1.5) * bright;
	ALBEDO = shine * body;
	ALPHA = min(body * 0.5, 1.0);
}

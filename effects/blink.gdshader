shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Every little lamp of the server room in one go. UV.x says which lamp it is, and UV.y what kind:
// busy green, steady blue, slow amber, or the PC's fans, which drift from purple to blue. Worked out once a corner, so it costs next to nothing

uniform float bright = 3.0;
varying flat vec3 light;

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	float own = UV.x * 97.0;
	int kind = int(UV.y * 4.0);
	float t = TIME + own;
	if (kind == 0) {
		float beat = floor(t * (2.0 + 9.0 * chance(own)));
		light = vec3(0.08, 1.0, 0.25) * (chance(own + 3.0) < 0.3 ? 1.0 : mix(0.12, 1.0, step(0.45, chance(mod(beat, 977.0) + own))));
	} else if (kind == 1) {
		light = vec3(0.08, 0.38, 1.0);
	} else if (kind == 2) {
		light = vec3(1.0, 0.42, 0.04) * mix(0.15, 1.0, step(0.5, fract(t * 0.7)));
	} else {
		light = mix(vec3(0.55, 0.08, 1.0), vec3(0.06, 0.35, 1.0), 0.5 + 0.5 * sin(TIME * 0.6));
	}
	light *= bright;
}

void fragment() {
	ALBEDO = light;
}

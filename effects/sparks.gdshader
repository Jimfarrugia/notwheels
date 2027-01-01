// Sparks that fly off torn steel in bursts, and the flash they come from. One small mesh that never changes: tools/build_theme_park.gd gives
// each spark four random numbers, and where it is follows from the clock.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform float ground = -1.4;   // how far down it is
uniform vec3 way = vec3(0.0, 1.0, 0.0);   // where most of them go
const float EVERY = 1.1;       // seconds from one spark to the next in the same place
const float PULL = 9.0;

varying float bright;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Is it sparking now? In fits, as a loose cable does
float burst(float t) {
	float n = floor(t * 2.2);
	return step(0.42, hash(mod(n, 512.0))) * (0.55 + 0.45 * hash(mod(floor(t * 17.0), 1024.0)));
}

vec3 fly(vec3 v, float t) {
	vec3 p = v * t - vec3(0.0, PULL * 0.5 * t * t, 0.0);
	float under = ground - p.y;
	return under > 0.0 ? vec3(p.x, ground + min(under * 0.3, 0.25), p.z) : p;   // it bounces a little
}

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz;
	if (UV2.x > 0.5) {   // the flash
		vec3 ahead = normalize(eye);
		vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), ahead));
		VERTEX = (right * UV.x + cross(ahead, right) * UV.y) * 1.05 + ahead * 0.1;
		bright = burst(TIME);
	} else {
		float clock = TIME / EVERY + COLOR.r;
		float age = fract(clock);
		float n = floor(clock);
		float a = 6.283 * hash(COLOR.g * 91.0 + mod(n, 64.0));
		float up = hash(COLOR.b * 57.0 + mod(n, 64.0) * 1.7) * 2.0 - 1.0;
		vec3 out_ = vec3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up));
		vec3 v = normalize(out_ + way * 0.8) * mix(1.5, 6.5, COLOR.a * COLOR.a);
		float t = age * EVERY;
		float lives = mix(0.35, 0.95, COLOR.b);
		vec3 head = fly(v, t);
		vec3 tail = fly(v, max(0.0, t - 0.06));
		vec3 side = normalize(cross(head - tail + vec3(0.0, 0.0001, 0.0), eye - head));
		float wide = 0.006 + 0.0011 * length(eye - head);   // never thinner than a dot on the screen
		VERTEX = mix(tail, head, UV.y * 0.5 + 0.5) + side * UV.x * wide;
		bright = step(t, lives) * (1.0 - t / lives) * step(0.01, burst(TIME - t));
	}
}

void fragment() {
	if (UV2.x > 0.5) {
		float d = length(UV);
		ALBEDO = vec3(1.0, 0.62, 0.28) * bright * (2.2 * exp(-d * d * 7.0) * (1.0 - smoothstep(0.7, 1.0, d)) + 14.0 * exp(-d * d * 160.0));
	} else {
		ALBEDO = mix(vec3(1.0, 0.35, 0.06), vec3(1.0, 0.66, 0.28), bright) * bright * 9.0;
	}
}

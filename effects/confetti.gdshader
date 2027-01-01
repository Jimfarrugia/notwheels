shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A slip of coloured paper for each instance. It's blown out with the car, soon stops in the air, and tumbles down. See Confetti in speed_effect.gd.
// Instance data: when it was blown, half its length and a random number. The third column of its transform is how fast it was moving.

uniform float clock = 0.0;      // from the script, so the paper holds still in a pause
uniform float lasts = 1.2;      // seconds, for the longest-lived
uniform vec4 platform = vec4(0.0);   // where the turntable of a car on show is, and how far it reaches. 0 on the track

const float SLOWS = 4.0;        // how quickly the air stops it
const float FALLS = 0.5;        // how fast it sinks then
// High and Medium make bright things paler than Low does
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float DIM = 1.0;
#else
const float DIM = 0.55;
#endif
const vec3 PAPERS[6] = {vec3(0.95, 0.05, 0.08), vec3(1.0, 0.72, 0.02), vec3(0.06, 0.28, 0.95), vec3(0.05, 0.72, 0.25), vec3(0.95, 0.12, 0.62), vec3(0.95, 0.95, 0.92)};

varying flat vec3 paper;
varying flat float there;

void vertex() {
	float seed = INSTANCE_CUSTOM.z;
	float seconds = mod(clock - INSTANCE_CUSTOM.x, 8.0);
	float age = seconds / (lasts * mix(0.6, 1.0, seed));
	vec3 at = MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz * (1.0 - exp(-SLOWS * seconds)) / SLOWS;
	at.y -= FALLS * seconds;
	at.xz += 0.03 * seconds * vec2(sin(seconds * 9.0 + seed * 40.0), cos(seconds * 7.0 + seed * 70.0));
	there = age < 1.0 ? smoothstep(0.25, 0.6, distance(CAMERA_POSITION_WORLD, at)) * (1.0 - smoothstep(0.85, 1.0, age)) : 0.0;    // not in the driver's face
	// Any two directions, turning over and over
	float a = seed * 90.0 + seconds * mix(9.0, 17.0, fract(seed * 13.0));
	float b = seed * 50.0 + seconds * mix(5.0, 11.0, fract(seed * 29.0));
	vec3 along = vec3(cos(b), 0.0, sin(b));
	vec3 across = cos(a) * vec3(-along.z, 0.0, along.x) + vec3(0.0, sin(a), 0.0);
	float size = INSTANCE_CUSTOM.y * step(0.004, there) * smoothstep(0.0, 0.06, seconds);
	vec3 facing = cross(along, across);
	paper = PAPERS[int(fract(seed * 31.0) * 5.99)] * (0.55 + 0.6 * abs(facing.y)) * DIM;      // lit from above, so it glitters as it turns
	if (platform.w > 0.0) {     // on show, where nothing may reach past the edge
		there *= 1.0 - smoothstep(platform.w - 0.15, platform.w, length(at.xz - platform.xz));
	}
	VERTEX = at + (along * VERTEX.x * 2.0 + across * VERTEX.y * 1.3) * size;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	ALBEDO = paper * there;
	ALPHA = there;
}

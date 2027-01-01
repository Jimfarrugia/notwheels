shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A soap bubble for each instance. It shoots off with the car, soon stops in the air, drifts up and pops. See Bubbles in speed_effect.gd, and suds.gd.
// Instance data: when it was blown, its radius and a random number. The third column of its transform is how fast it was moving.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;      // from the script, so bubbles hold still in a pause
uniform float lasts = 1.1;      // seconds, for the longest-lived
uniform float rises = 0.45;     // how fast. 0 for those that sit in the laundry's suds
uniform float wraps = 8.0;      // after how many seconds the clock comes round again
uniform vec4 platform = vec4(0.0);   // where the turntable of a car on show is, and how far it reaches. 0 on the track

const float SLOWS = 7.0;        // how quickly the air stops it

varying flat float age;         // 0 is new, 1 has popped
varying flat float seed;
varying flat float clear;

void vertex() {
	seed = INSTANCE_CUSTOM.z;
	float seconds = mod(clock - INSTANCE_CUSTOM.x, wraps);
	age = seconds / (lasts * mix(0.55, 1.0, seed));
	vec3 at = MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz * (1.0 - exp(-SLOWS * seconds)) / SLOWS;
	at += rises * seconds * vec3(sin(seconds * 9.0 + seed * 40.0) / 15.0, 1.0, cos(seconds * 7.0 + seed * 70.0) / 15.0);
	clear = smoothstep(0.25, 0.7, distance(CAMERA_POSITION_WORLD, at));     // not in the driver's face
	float radius = age < 1.0 ? INSTANCE_CUSTOM.y * (0.35 + 0.65 * smoothstep(0.0, 0.12, seconds)) * (1.0 + 0.35 * smoothstep(0.94, 1.0, age)) : 0.0;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(VERTEX.xy * 2.0 * radius, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(p);
	float soft = max(fwidth(r), 0.02);
	float disc = 1.0 - smoothstep(1.0 - soft, 1.0, r);
	float rim = pow(clamp(r, 0.0, 1.0), 5.0);
	float swirl = texture(noise, p * 0.12 + seed * 5.0 + clock * 0.125).r;
	vec3 film = 0.55 + 0.45 * cos(6.283 * (swirl * 1.6 + r * 0.7 + vec3(0.0, 0.33, 0.67)));    // the colours of a soap film
	float window = 1.0 - smoothstep(0.16, 0.24, length((p - vec2(-0.38, 0.42)) * vec2(1.0, 1.3)));
	float glint = 1.0 - smoothstep(0.06, 0.13, length(p - vec2(0.42, -0.45)));
	float there = disc * clear * (1.0 - smoothstep(0.94, 1.0, age));
	if (platform.w > 0.0) {     // on show, where nothing may reach past the edge
		vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		there *= 1.0 - smoothstep(platform.w - 0.15, platform.w, length(here.xz - platform.xz));
	}
	ALBEDO = (mix(vec3(0.75, 0.92, 1.0), film, 0.45) * (0.06 + 0.8 * rim) + vec3(1.5) * window + vec3(0.7) * glint) * there;
	ALPHA = clamp(0.08 + 0.5 * rim + 0.8 * window + 0.4 * glint, 0.0, 1.0) * there;
}

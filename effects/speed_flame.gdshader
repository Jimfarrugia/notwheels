shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A tongue of flame for each instance, standing along its y axis and always facing the camera. See speed_effect.gd.
// Instance data: when it was lit, how strong it is, and a random number.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;      // from the script, so flames hold still in a pause
uniform float lasts = 0.4;      // seconds
uniform float again = 0.0;      // seconds until it's lit again, or 0 for once only
uniform float drift = 0.0;      // how far it travels along its y axis while it burns
uniform float strength = 0.0;   // of flames that keep coming back. Others burn out in their own time
uniform float cover = 0.55;     // how much it hides what's behind. Blue needs more, or an orange track turns it pink
uniform bool jet = false;       // blows straight back from wherever it's seen, so from behind it's only a round glow
uniform vec2 shape = vec2(1.0); // how wide and tall it is, next to the size it was lit at
uniform vec2 shift = vec2(0.0); // how far it leans to the right of the picture, and how high up it starts
uniform float calm = 0.0;       // 1 is a smooth band without tongues, for flames that stand in a row
uniform vec4 platform = vec4(0.0);   // where the turntable of a car on show is, and how far it reaches. 0 on the track
uniform vec3 core = vec3(1.0);  // light, not paint: these can go above 1
uniform vec3 edge = vec3(1.0);

varying flat float age;
varying flat float seed;
varying flat float power;

void vertex() {
	seed = INSTANCE_CUSTOM.z;
	age = again > 0.0 ? mod(clock + seed * again, again) / lasts : mod(clock - INSTANCE_CUSTOM.x, 8.0) / lasts;
	power = age < 1.0 ? INSTANCE_CUSTOM.y * (again > 0.0 ? strength : 1.0) : 0.0;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + up * drift * age;
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	power *= smoothstep(0.35, 0.9, length(to_eye));     // not in the driver's face
	// Seen from behind, a flame blown straight back has no length, so let it lick upwards instead
	if (!jet) {
		up = normalize(mix(up, INV_VIEW_MATRIX[1].xyz, smoothstep(0.7, 0.95, abs(dot(up, normalize(to_eye))))));
	}
	vec3 across = normalize(cross(up, to_eye) + vec3(1e-5));
	vec3 tall = normalize(cross(to_eye, across));
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * mix(1.0, 0.55, age) * step(0.004, power);
	at += up * size.y * shift.y;
	size *= shape;
	if (jet) {
		size.y = max(size.y * length(cross(up, normalize(to_eye))), size.x);    // only as long as it's seen from the side
	}
	VERTEX = at + (across * (VERTEX.x + shift.x * (VERTEX.y + 1.0)) * size.x + tall * (VERTEX.y + 0.42) * size.y);
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);    // y is 0 at the foot, 1 at the tip
	float lick = texture(noise, vec2(UV.x * 0.35 + seed, UV.y * 0.3 + seed * 7.0 + clock * 1.1)).r - 0.5;
	float fine = texture(noise, vec2(UV.x * 0.9 - seed, UV.y * 0.7 + clock * 2.3)).r - 0.5;
	lick *= 1.0 - calm;
	fine *= 1.0 - calm;
	p.x += lick * 1.5 * p.y;
	float wide = 0.85 * sqrt(clamp(p.y * 7.0, 0.0, 1.0)) * (1.0 - p.y * 0.95);
	wide = mix(wide, 0.9, calm);
	float solid = wide - abs(p.x) + (lick + fine) * 0.7 * p.y;
	float body = smoothstep(0.0, 0.45, solid) * smoothstep(0.0, 0.14, p.y) * smoothstep(1.0, 0.8, p.y) * (1.0 - age * age) * power;
	if (platform.w > 0.0) {     // on show, where nothing may reach past the edge
		vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		body *= 1.0 - smoothstep(platform.w - 0.15, platform.w, length(here.xz - platform.xz));
	}
	float hot = smoothstep(0.25, 0.75, solid * (1.25 - p.y));
	ALBEDO = mix(edge, core, hot) * body;
	ALPHA = min(body * cover, 1.0);
}

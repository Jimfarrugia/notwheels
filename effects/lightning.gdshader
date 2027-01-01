shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A crooked spark for each instance, jumping to another spot round the car many times a second. See speed_effect.gd.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;
uniform float strength = 0.0;
uniform vec3 reach = vec3(0.24, 0.24, 0.44);    // how far from the middle of the car they strike
uniform vec4 platform = vec4(0.0);   // where the turntable of a car on show is, and how far it reaches. 0 on the track

varying flat vec4 dice;
varying flat float power;

vec4 roll_dice(vec2 s) {
	vec4 q = fract(vec4(s.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

void vertex() {
	float id = float(INSTANCE_ID);
	dice = roll_dice(vec2(id * 13.7 + 1.0, mod(floor(clock * 14.0 + id * 0.37), 512.0) + 3.0));
	power = step(1.0 - 0.75 * strength, dice.x) * strength;
	float side = dice.y < 0.5 ? -1.0 : 1.0;
	// Mostly low down round the wheels, and now and then over the body
	vec3 spot = vec3(side * mix(0.75, 1.0, dice.z), mix(0.08, 0.95, dice.w * dice.w), (fract(dice.y * 2.0) * 2.0 - 1.0)) * reach;
	vec3 at = (MODEL_MATRIX * vec4(spot, 1.0)).xyz;
	float turn = dice.z * 6.2832;
	vec2 v = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (VERTEX.xy * mix(0.55, 1.2, dice.w) * step(0.01, power));
	VERTEX = at + INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	float x = UV.x;
	float ends = smoothstep(0.0, 0.12, x) * smoothstep(1.0, 0.7, x);
	float bend = texture(noise, vec2(x * 0.32 + dice.x, dice.y)).r - 0.5 + 0.35 * (texture(noise, vec2(x * 1.3 + dice.z, dice.w)).r - 0.5);
	float fork = bend + max(0.0, x - 0.4) * (dice.z - 0.5) * 1.6;
	float off = abs(UV.y - 0.5 - bend * 0.9);
	float off2 = abs(UV.y - 0.5 - fork * 0.9);
	float line = 0.012 / (off + 0.008) + 0.006 / (off2 + 0.010) * step(0.4, x);
	float glow = max(0.0, line - 0.06) * ends * smoothstep(0.5, 0.35, abs(UV.y - 0.5)) * power;
	if (platform.w > 0.0) {     // on show, where nothing may reach past the edge
		vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		ends *= 1.0 - smoothstep(platform.w - 0.15, platform.w, length(here.xz - platform.xz));
		glow *= ends;
	}
	ALBEDO = vec3(0.35, 0.62, 1.6) * glow * 2.2 + vec3(1.0, 1.1, 1.3) * smoothstep(0.7, 1.4, line) * ends * power * 3.0;
}

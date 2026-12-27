shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// One billboard of fire or smoke. Hot puffs glow, cool and break up as they age.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float heat = 0.0;
uniform float density = 1.0;
uniform vec3 shade : source_color = vec3(0.1);
uniform vec3 sunlit : source_color = vec3(0.4);
uniform vec3 to_sun = vec3(-0.9, 0.42, -0.06);

varying flat float age;
varying flat vec2 seed;
varying flat vec2 turn;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	seed = fract(vec2(float(INSTANCE_ID) * 0.377, float(INSTANCE_ID) * 0.719));
	turn = vec2(cos(INSTANCE_CUSTOM.x), sin(INSTANCE_CUSTOM.x));
	VERTEX.xy = mat2(turn, vec2(-turn.y, turn.x)) * VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float big = texture(noise, UV * 0.45 + seed + vec2(0.0, age * 0.15)).r - 0.5;
	float fine = texture(noise, UV * 1.5 - seed + vec2(0.0, age * 0.4)).r - 0.5;
	float lump = big * 1.3 + fine * 0.7;
	float solid = 1.0 - length(p) + lump * 0.9;
	float alpha = smoothstep(0.05, 0.6, solid - age * age * 0.8) * (1.0 - smoothstep(0.55, 1.0, age)) * density;

	// Fade where the puff meets the floor or furniture, instead of slicing through it.
	float far = texture(depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	far = far * 2.0 - 1.0;   // OpenGL's depth runs from -1 to 1
#endif
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, far, 1.0);
	alpha *= clamp((VERTEX.z - behind.z / behind.w) / 0.35, 0.0, 1.0);

	vec3 bump = normalize(vec3(p + lump * 0.8, 0.7));
	bump.xy = mat2(turn, vec2(-turn.y, turn.x)) * bump.xy;
	float light = clamp(dot(bump, normalize((VIEW_MATRIX * vec4(to_sun, 0.0)).xyz)) * 0.5 + 0.5, 0.0, 1.0);
	vec3 smoke = mix(shade, sunlit, light * light);

	float t = clamp(heat * (1.15 - age * 1.5) + lump * 0.7 * heat, 0.0, 1.0);
	vec3 fire = vec3(9.0, 3.4, 0.7) * vec3(t * t, t * t * t, t * t * t * t * t);
	ALBEDO = (smoke * (1.0 - t) + fire) * alpha;
	ALPHA = alpha;
}

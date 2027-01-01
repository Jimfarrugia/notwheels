// The theme park's bulbs, all in a few meshes: see Part.bulb() in blender/theme_park.py. Each has its colour, how far along its row it is,
// and whether it burns steadily (0), runs along the row (1) or blinks slowly (2).
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform float strength = 4.0;

void vertex() {
	float chase = 1.0 - UV.y;   // the import turns it round
	float on = 1.0;
	if (chase > 1.5) {
		on = smoothstep(0.1, 0.5, sin(TIME * 2.6));
	} else if (chase > 0.5) {
		on = 0.35 + 0.65 * smoothstep(-0.2, 0.4, sin((UV.x - TIME * 0.9) * 6.283));
	}
	COLOR.rgb *= on;
}

void fragment() {
	float middle = dot(NORMAL, VIEW);   // whiter in the middle, like a filament behind glass
	vec3 c = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.45, 0.4, 0.15))) * vec3(1.0, 0.92, 0.75), 0.55 * smoothstep(0.5, 1.0, middle));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = c * strength * 0.62;
#else
	ALBEDO = c * strength;
#endif
}

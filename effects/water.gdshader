// The pool, all of it: the surface is solid, and shows the tiled floor and walls that would be seen through it.
// That way it needs no transparency, takes shadows, and looks the same in the renderer Low uses.
shader_type spatial;

uniform sampler2D tiles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 low = vec3(17.0, -14.0, -41.0);   // the corners of the water, in the world
uniform vec3 high = vec3(56.0, -0.35, -16.0);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slope(vec2 p) {
	vec2 a = texture(ripples, p * 0.045 + TIME * vec2(0.011, 0.007)).xy - 0.5;
	vec2 b = texture(ripples, p.yx * 0.075 - TIME * vec2(0.009, 0.013)).xy - 0.5;
	return a + b;
}

void fragment() {
	vec2 tilt = slope(at.xz);
	vec3 up = normalize(vec3(-tilt.x * 0.30, 1.0, -tilt.y * 0.30));
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 ray = refract(normalize(at - eye), up, 0.75);
	// Where that ray meets the inside of the pool
	vec3 reach = (mix(low, high, step(vec3(0.0), ray)) - at) / (ray + vec3(1e-5));
	float far = max(min(min(reach.x, reach.z), (low.y - at.y) / min(ray.y, -1e-3)), 0.0);
	vec3 end = at + ray * far;
	bool side = far < (low.y - at.y) / min(ray.y, -1e-3) - 1e-3;
	vec2 uv = !side ? end.xz : reach.x < reach.z ? end.zy : end.xy;
	vec3 tile = texture(tiles, uv * 0.11).rgb;
	float grey = dot(tile, vec3(0.333));
	vec3 bottom = mix(vec3(0.30, 0.66, 0.78), vec3(0.62, 0.90, 0.95), smoothstep(0.05, 0.42, grey));
	// Bright lines where ripples gather the sunlight on the floor
	vec2 g = slope(end.xz * 1.6 + 7.0);
	float gather = smoothstep(0.10, 0.0, abs(g.x + g.y)) * 0.35 * (side ? 0.4 : 1.0);
	bottom *= (side ? 0.8 : 0.92) + gather;
	vec3 deep = vec3(0.02, 0.24, 0.36);
	vec3 seen = mix(deep, bottom, exp(-far * vec3(0.085, 0.030, 0.022)));
	ALBEDO = seen;
	ROUGHNESS = 0.04;
	SPECULAR = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-tilt.x * 0.16, 1.0, -tilt.y * 0.16)), 0.0)).xyz);
}

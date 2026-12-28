// Yellow felt with the curved white seam of a tennis ball, worked out from where on the ball each point is.
shader_type spatial;

varying vec3 on;

void vertex() {
	on = normalize(VERTEX);
}

void fragment() {
	float seam = abs(on.z - 1.05 * (on.x * on.x - on.y * on.y));
	float line = 1.0 - smoothstep(0.075, 0.115, seam);
	float fluff = fract(sin(dot(floor(on * 38.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
	ALBEDO = mix(vec3(0.36, 0.47, 0.04) * (0.82 + 0.25 * fluff), vec3(0.55), line);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	RIM = 0.4;
}

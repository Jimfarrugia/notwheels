// Blades of grass beside the track, each a single triangle or two. Lit like the lawn they stand on, not by the way they face.
shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

uniform vec3 root : source_color = vec3(0.13, 0.21, 0.06);
uniform vec3 tip : source_color = vec3(0.42, 0.53, 0.22);

varying float up;
varying float shade;

void vertex() {
	up = UV.y;
	shade = INSTANCE_CUSTOM.x;
	NORMAL = normalize((vec4(0.0, 1.0, 0.0, 0.0) * MODEL_MATRIX).xyz);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = mix(root, tip, up * 0.85) * (0.75 + 0.45 * shade);
	ROUGHNESS = 1.0;
}
